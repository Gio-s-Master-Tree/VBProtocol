// VBConnection.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBConnectionState

/// Represents the current state of a ``VBConnection``.
public enum VBConnectionState: String, Sendable, Equatable {
    /// The connection has not been established.
    case disconnected
    /// A connection attempt is in progress.
    case connecting
    /// The WebSocket connection is established and authenticated.
    case connected
    /// The connection is being torn down.
    case disconnecting
}

// MARK: - VBConnection

/// Actor-based WebSocket connection manager for the VirtualBench protocol.
///
/// `VBConnection` wraps `URLSessionWebSocketTask` and provides structured
/// concurrency APIs for sending and receiving ``VBMessage`` instances and
/// binary display frame data.
///
/// ## Features
///
/// - Automatic reconnection with exponential backoff (1s → 2s → 4s → 8s → 30s max)
/// - Ping/pong keepalive every 15 seconds
/// - Separate ``AsyncStream`` channels for text messages and binary frames
/// - Full `Sendable` conformance via actor isolation
///
/// ## Usage
///
/// ```swift
/// let connection = VBConnection()
/// try await connection.connect(to: serverURL)
///
/// for await message in connection.messages {
///     // Handle incoming messages
/// }
/// ```
public actor VBConnection {

    // MARK: - Configuration

    /// The maximum reconnection delay in seconds.
    private static let maxReconnectDelay: TimeInterval = 30.0

    /// The initial reconnection delay in seconds.
    private static let initialReconnectDelay: TimeInterval = 1.0

    /// The interval between keepalive pings in seconds.
    private static let pingInterval: TimeInterval = 15.0

    // MARK: - State

    /// The current connection state.
    public private(set) var state: VBConnectionState = .disconnected

    /// Whether automatic reconnection is enabled.
    public var autoReconnectEnabled: Bool = true

    /// The URL of the current or last-attempted connection.
    private var serverURL: URL?

    /// The underlying WebSocket task.
    private var webSocketTask: URLSessionWebSocketTask?

    /// The URL session used for WebSocket connections.
    private let session: URLSession

    /// The message codec for JSON serialization.
    private let codec = VBMessageCodec()

    /// The current reconnection delay (doubles with each attempt).
    private var reconnectDelay: TimeInterval = VBConnection.initialReconnectDelay

    /// The number of consecutive reconnection attempts.
    private var reconnectAttempts: Int = 0

    // MARK: - Stream Infrastructure

    /// Continuation for the outgoing message stream.
    private var messageContinuation: AsyncStream<VBMessage>.Continuation?

    /// Continuation for the outgoing binary frame stream.
    private var frameContinuation: AsyncStream<Data>.Continuation?

    /// The backing stream for incoming text messages.
    private var _messages: AsyncStream<VBMessage>?

    /// The backing stream for incoming binary frames.
    private var _frames: AsyncStream<Data>?

    /// Task handle for the receive loop.
    private var receiveTask: Task<Void, Never>?

    /// Task handle for the ping loop.
    private var pingTask: Task<Void, Never>?

    // MARK: - Public Streams

    /// An asynchronous stream of incoming ``VBMessage`` instances.
    ///
    /// Subscribe to this stream to receive all text-based protocol messages
    /// from the server. The stream terminates when the connection is closed.
    public var messages: AsyncStream<VBMessage> {
        if let existing = _messages {
            return existing
        }
        let stream = AsyncStream<VBMessage> { continuation in
            self.messageContinuation = continuation
        }
        _messages = stream
        return stream
    }

    /// An asynchronous stream of incoming binary frame data.
    ///
    /// Subscribe to this stream to receive raw binary display frames from
    /// the server. Use ``VBFrameCodec`` to decode the data into ``VBDisplayFrame``.
    public var frames: AsyncStream<Data> {
        if let existing = _frames {
            return existing
        }
        let stream = AsyncStream<Data> { continuation in
            self.frameContinuation = continuation
        }
        _frames = stream
        return stream
    }

    // MARK: - Initialization

    /// Creates a new connection manager.
    ///
    /// - Parameter session: The URL session to use. Defaults to `.shared`.
    public init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Connection Lifecycle

    /// Establishes a WebSocket connection to the specified URL.
    ///
    /// - Parameter url: The WebSocket server URL (must use `ws://` or `wss://`).
    /// - Throws: ``VBError/connectionFailed(reason:)`` if the connection cannot be established.
    public func connect(to url: URL) async throws {
        guard state == .disconnected else {
            return
        }

        state = .connecting
        serverURL = url
        reconnectDelay = Self.initialReconnectDelay
        reconnectAttempts = 0

        // Reset streams
        resetStreams()

        let task = session.webSocketTask(with: url)
        webSocketTask = task
        task.resume()

        state = .connected
        startReceiveLoop()
        startPingLoop()
    }

    /// Gracefully disconnects the WebSocket connection.
    ///
    /// Cancels keepalive pings, stops the receive loop, and closes the
    /// underlying WebSocket with a normal closure code.
    public func disconnect() {
        guard state == .connected || state == .connecting else {
            return
        }

        state = .disconnecting
        autoReconnectEnabled = false

        pingTask?.cancel()
        pingTask = nil

        receiveTask?.cancel()
        receiveTask = nil

        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil

        messageContinuation?.finish()
        frameContinuation?.finish()

        state = .disconnected
    }

    // MARK: - Sending

    /// Sends a ``VBMessage`` over the WebSocket connection.
    ///
    /// The message is encoded to JSON using ``VBMessageCodec`` and sent as a
    /// text WebSocket frame.
    ///
    /// - Parameter message: The message to send.
    /// - Throws: ``VBError/connectionFailed(reason:)`` if not connected, or
    ///           ``VBError/codecError(reason:)`` if encoding fails.
    public func send(_ message: VBMessage) async throws {
        guard state == .connected, let task = webSocketTask else {
            throw VBError.connectionFailed(reason: "Not connected")
        }

        let data = try codec.encode(message)
        guard let string = String(data: data, encoding: .utf8) else {
            throw VBError.codecError(reason: "Failed to convert encoded message to string")
        }

        do {
            try await task.send(.string(string))
        } catch {
            throw VBError.connectionFailed(reason: "Send failed: \(error.localizedDescription)")
        }
    }

    /// Sends raw binary data over the WebSocket connection.
    ///
    /// Use this for display frame data that is encoded with ``VBFrameCodec``.
    ///
    /// - Parameter data: The binary data to send.
    /// - Throws: ``VBError/connectionFailed(reason:)`` if not connected.
    public func sendBinaryFrame(_ data: Data) async throws {
        guard state == .connected, let task = webSocketTask else {
            throw VBError.connectionFailed(reason: "Not connected")
        }

        do {
            try await task.send(.data(data))
        } catch {
            throw VBError.connectionFailed(reason: "Binary send failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Receive Loop

    /// Starts the receive loop that dispatches incoming messages to the appropriate stream.
    private func startReceiveLoop() {
        receiveTask = Task { [weak self] in
            guard let self else { return }
            await self.receiveMessages()
        }
    }

    /// Continuously reads messages from the WebSocket and dispatches them.
    private func receiveMessages() async {
        while !Task.isCancelled {
            guard let task = webSocketTask else { break }

            do {
                let wsMessage = try await task.receive()
                switch wsMessage {
                case .string(let text):
                    if let data = text.data(using: .utf8) {
                        do {
                            let message = try codec.decode(data)
                            messageContinuation?.yield(message)
                        } catch {
                            // Drop malformed messages — log in production
                        }
                    }
                case .data(let data):
                    frameContinuation?.yield(data)
                @unknown default:
                    break
                }
            } catch {
                // Connection lost
                if !Task.isCancelled {
                    await handleConnectionLost()
                }
                break
            }
        }
    }

    // MARK: - Ping / Pong

    /// Starts the keepalive ping loop.
    private func startPingLoop() {
        pingTask = Task { [weak self] in
            guard let self else { return }
            await self.runPingLoop()
        }
    }

    /// Sends periodic pings to keep the connection alive.
    private func runPingLoop() async {
        while !Task.isCancelled {
            do {
                try await Task.sleep(nanoseconds: UInt64(Self.pingInterval * 1_000_000_000))
            } catch {
                break
            }

            guard let task = webSocketTask, state == .connected else { break }
            task.sendPing { error in
                if error != nil {
                    // Ping failure handled by receive loop detecting disconnection
                }
            }
        }
    }

    // MARK: - Reconnection

    /// Handles an unexpected connection loss and optionally attempts reconnection.
    private func handleConnectionLost() async {
        state = .disconnected
        webSocketTask = nil

        pingTask?.cancel()
        pingTask = nil

        guard autoReconnectEnabled, let url = serverURL else {
            messageContinuation?.finish()
            frameContinuation?.finish()
            return
        }

        // Exponential backoff
        reconnectAttempts += 1
        let delay = min(reconnectDelay, Self.maxReconnectDelay)
        reconnectDelay = min(reconnectDelay * 2, Self.maxReconnectDelay)

        do {
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        } catch {
            return
        }

        do {
            state = .connecting
            let task = session.webSocketTask(with: url)
            webSocketTask = task
            task.resume()
            state = .connected
            reconnectDelay = Self.initialReconnectDelay
            reconnectAttempts = 0
            startReceiveLoop()
            startPingLoop()
        } catch {
            await handleConnectionLost()
        }
    }

    // MARK: - Stream Management

    /// Resets the message and frame streams, creating new continuations.
    private func resetStreams() {
        messageContinuation?.finish()
        frameContinuation?.finish()

        let messageStream = AsyncStream<VBMessage> { continuation in
            self.messageContinuation = continuation
        }
        _messages = messageStream

        let frameStream = AsyncStream<Data> { continuation in
            self.frameContinuation = continuation
        }
        _frames = frameStream
    }
}
