// VBPerformanceMetrics.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBPerformanceMetrics

/// Real-time performance telemetry for a running virtual machine.
///
/// Metrics are sampled on the server and pushed to connected clients in response
/// to ``VBMessage/requestMetrics(vmID:)`` or as periodic updates.
public struct VBPerformanceMetrics: Codable, Sendable, Equatable {
    /// The unique identifier of the VM being measured.
    public let vmID: UUID
    /// The timestamp at which the sample was taken.
    public let timestamp: Date
    /// CPU utilization (0.0 = idle, 1.0 = fully saturated).
    public let cpuUsage: Double
    /// Currently used memory in megabytes.
    public let memoryUsedMB: Int
    /// Total allocated memory in megabytes.
    public let memoryTotalMB: Int
    /// Currently used disk space in megabytes.
    public let diskUsedMB: Int
    /// Total allocated disk space in megabytes.
    public let diskTotalMB: Int
    /// Cumulative network bytes received since VM start.
    public let networkBytesIn: UInt64
    /// Cumulative network bytes sent since VM start.
    public let networkBytesOut: UInt64
    /// Current display rendering frame rate.
    public let displayFPS: Int

    /// Creates a new performance metrics snapshot.
    /// - Parameters:
    ///   - vmID: VM identifier.
    ///   - timestamp: When the sample was captured.
    ///   - cpuUsage: CPU utilization (0.0–1.0).
    ///   - memoryUsedMB: Used memory in MB.
    ///   - memoryTotalMB: Total memory in MB.
    ///   - diskUsedMB: Used disk in MB.
    ///   - diskTotalMB: Total disk in MB.
    ///   - networkBytesIn: Bytes received.
    ///   - networkBytesOut: Bytes sent.
    ///   - displayFPS: Current frame rate.
    public init(
        vmID: UUID,
        timestamp: Date = Date(),
        cpuUsage: Double,
        memoryUsedMB: Int,
        memoryTotalMB: Int,
        diskUsedMB: Int,
        diskTotalMB: Int,
        networkBytesIn: UInt64,
        networkBytesOut: UInt64,
        displayFPS: Int
    ) {
        self.vmID = vmID
        self.timestamp = timestamp
        self.cpuUsage = cpuUsage
        self.memoryUsedMB = memoryUsedMB
        self.memoryTotalMB = memoryTotalMB
        self.diskUsedMB = diskUsedMB
        self.diskTotalMB = diskTotalMB
        self.networkBytesIn = networkBytesIn
        self.networkBytesOut = networkBytesOut
        self.displayFPS = displayFPS
    }
}
