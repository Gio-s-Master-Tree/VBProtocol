// VBProtocol.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

/// VBProtocol — Shared networking and protocol library for the VirtualBench iOS ecosystem.
///
/// This module provides the complete set of models, codecs, and transport
/// components needed by VirtualBench clients and servers to communicate
/// over WebSocket (local) and HTTPS (cloud) channels.
///
/// ## Models
///
/// - ``VBMessage`` — Top-level protocol message envelope.
/// - ``VBVMStatus`` — VM status snapshot.
/// - ``VBVMConfiguration`` — VM creation configuration.
/// - ``VBDisplayFrame`` — Binary display frame.
/// - ``VBInputEvent`` — User input event.
/// - ``VBPerformanceMetrics`` — VM telemetry data.
/// - ``VBError`` — Protocol error type.
///
/// ## Transport
///
/// - ``VBConnection`` — Actor-based WebSocket manager.
/// - ``VBServiceDiscovery`` — Bonjour/mDNS browser.
/// - ``VBCloudConnector`` — Cloud REST API client.
/// - ``VBMessageCodec`` — JSON message codec.
/// - ``VBFrameCodec`` — Binary frame codec.
///
/// ## Getting Started
///
/// ```swift
/// import VBProtocol
///
/// // Local connection via Bonjour
/// let discovery = VBServiceDiscovery()
/// discovery.startBrowsing()
///
/// // Cloud connection
/// let cloud = VBCloudConnector(baseURL: apiURL)
/// try await cloud.authenticate(token: jwt)
/// let vms = try await cloud.listVMs()
/// ```
public enum VBProtocolVersion {
    /// The current protocol version.
    public static let current = 1

    /// The minimum protocol version supported by this library.
    public static let minimum = 1
}
