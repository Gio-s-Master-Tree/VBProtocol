// VBServiceDiscovery.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation
import Network

// MARK: - VBDiscoveredServer

/// A VirtualBench server discovered via Bonjour/mDNS on the local network.
public struct VBDiscoveredServer: Sendable, Identifiable, Equatable, Hashable {
    /// A stable identifier derived from the server's endpoint.
    public let id: String
    /// The advertised display name of the server.
    public let name: String
    /// The resolved hostname or IP address.
    public let host: String
    /// The port the server is listening on.
    public let port: UInt16
    /// The protocol version advertised by the server.
    public let version: String?
    /// The number of VMs currently managed by the server.
    public let vmCount: Int?

    /// Creates a new discovered server descriptor.
    /// - Parameters:
    ///   - id: Stable identifier.
    ///   - name: Display name.
    ///   - host: Hostname or IP.
    ///   - port: Listening port.
    ///   - version: Protocol version from TXT record.
    ///   - vmCount: VM count from TXT record.
    public init(
        id: String,
        name: String,
        host: String,
        port: UInt16,
        version: String? = nil,
        vmCount: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.host = host
        self.port = port
        self.version = version
        self.vmCount = vmCount
    }
}

// MARK: - VBServiceDiscovery

/// Discovers VirtualBench servers on the local network using Bonjour/mDNS.
///
/// `VBServiceDiscovery` uses `NWBrowser` from the Network framework to browse
/// for `_virtualbench._tcp` services. Discovered servers are published through
/// an ``AsyncStream`` that emits the complete list each time it changes.
///
/// ## Usage
///
/// ```swift
/// let discovery = VBServiceDiscovery()
/// discovery.startBrowsing()
///
/// for await servers in discovery.discoveredServers {
///     print("Found \(servers.count) server(s)")
/// }
/// ```
public final class VBServiceDiscovery: @unchecked Sendable {

    /// The Bonjour service type to browse for.
    public static let serviceType = "_virtualbench._tcp"

    // MARK: - State

    /// The NWBrowser instance.
    private var browser: NWBrowser?

    /// The current set of discovered servers, protected by a lock.
    private let lock = NSLock()
    private var _servers: [VBDiscoveredServer] = []

    /// Continuation for the discovered servers stream.
    private var continuation: AsyncStream<[VBDiscoveredServer]>.Continuation?

    /// The backing async stream.
    private var _discoveredServers: AsyncStream<[VBDiscoveredServer]>?

    // MARK: - Public API

    /// An asynchronous stream that emits the current list of discovered servers
    /// each time the set changes.
    public var discoveredServers: AsyncStream<[VBDiscoveredServer]> {
        if let existing = _discoveredServers {
            return existing
        }
        let stream = AsyncStream<[VBDiscoveredServer]> { [weak self] continuation in
            self?.continuation = continuation
        }
        _discoveredServers = stream
        return stream
    }

    /// Creates a new service discovery instance.
    public init() {}

    /// Begins browsing for VirtualBench servers on the local network.
    ///
    /// Results are published through ``discoveredServers``. Calling this method
    /// while already browsing has no effect.
    public func startBrowsing() {
        guard browser == nil else { return }

        let descriptor = NWBrowser.Descriptor.bonjour(
            type: Self.serviceType,
            domain: nil
        )
        let parameters = NWParameters()
        parameters.includePeerToPeer = true

        let newBrowser = NWBrowser(for: descriptor, using: parameters)

        newBrowser.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed:
                self?.stopBrowsing()
            case .cancelled:
                break
            default:
                break
            }
        }

        newBrowser.browseResultsChangedHandler = { [weak self] results, _ in
            self?.handleBrowseResults(results)
        }

        newBrowser.start(queue: .main)
        browser = newBrowser
    }

    /// Stops browsing for servers and finishes the discovery stream.
    public func stopBrowsing() {
        browser?.cancel()
        browser = nil
        continuation?.finish()
        _discoveredServers = nil
    }

    // MARK: - Internal

    /// Processes updated browse results from NWBrowser.
    private func handleBrowseResults(_ results: Set<NWBrowser.Result>) {
        var servers: [VBDiscoveredServer] = []

        for result in results {
            guard case .service(let name, let type, let domain, _) = result.endpoint else {
                continue
            }

            let id = "\(name).\(type).\(domain)"
            var version: String?
            var vmCount: Int?

            // Extract TXT record metadata
            if case .bonjour(let txtRecord) = result.metadata {
                version = txtRecord["version"]
                if let countString = txtRecord["vmCount"] {
                    vmCount = Int(countString)
                }
            }

            let server = VBDiscoveredServer(
                id: id,
                name: name,
                host: name, // Resolved by the connection layer
                port: 0,    // Resolved by the connection layer
                version: version,
                vmCount: vmCount
            )
            servers.append(server)
        }

        lock.lock()
        _servers = servers
        lock.unlock()

        continuation?.yield(servers)
    }

    deinit {
        browser?.cancel()
        continuation?.finish()
    }
}


