// VBVMConfiguration.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBNetworkMode

/// Network mode for a virtual machine's network adapter.
public enum VBNetworkMode: String, Codable, Sendable, CaseIterable {
    /// NAT — the VM shares the host's IP address.
    case nat
    /// Bridged — the VM receives its own IP on the local network.
    case bridged
    /// No network connectivity.
    case none
}

// MARK: - VBSharedDirectory

/// A host directory shared with the guest virtual machine.
public struct VBSharedDirectory: Codable, Sendable, Equatable {
    /// A human-readable label for this share.
    public let name: String
    /// The host-side path to the shared directory.
    public let hostPath: String
    /// Whether the guest has write access.
    public let readOnly: Bool

    /// Creates a new shared directory descriptor.
    /// - Parameters:
    ///   - name: A human-readable label.
    ///   - hostPath: The host-side path.
    ///   - readOnly: Whether the share is read-only from the guest perspective.
    public init(name: String, hostPath: String, readOnly: Bool = true) {
        self.name = name
        self.hostPath = hostPath
        self.readOnly = readOnly
    }
}

// MARK: - VBVMConfiguration

/// Defines the hardware and software configuration for creating a new virtual machine.
///
/// Values are validated against platform limits:
/// - ``cpuCount``: 1–16 cores
/// - ``memoryMB``: 2048–65536 MB
/// - ``diskSizeMB``: must be positive
/// - ``displayWidth`` / ``displayHeight``: must be positive when specified
public struct VBVMConfiguration: Codable, Sendable, Equatable {
    /// A human-readable name for the VM.
    public var name: String
    /// The guest operating system to install.
    public var guestOS: VBGuestOS
    /// Number of virtual CPU cores (1–16).
    public var cpuCount: Int
    /// Memory allocation in megabytes (2048–65536).
    public var memoryMB: Int
    /// Disk size in megabytes. Must be positive.
    public var diskSizeMB: Int
    /// Display width in pixels. `nil` for headless VMs.
    public var displayWidth: Int?
    /// Display height in pixels. `nil` for headless VMs.
    public var displayHeight: Int?
    /// The network mode for the VM adapter.
    public var networkMode: VBNetworkMode
    /// Directories shared between the host and guest.
    public var sharedDirectories: [VBSharedDirectory]

    /// Creates a new VM configuration.
    /// - Parameters:
    ///   - name: Human-readable name.
    ///   - guestOS: Guest OS type.
    ///   - cpuCount: Virtual CPUs (1–16).
    ///   - memoryMB: Memory in MB (2048–65536).
    ///   - diskSizeMB: Disk size in MB.
    ///   - displayWidth: Optional display width in pixels.
    ///   - displayHeight: Optional display height in pixels.
    ///   - networkMode: Network adapter mode.
    ///   - sharedDirectories: Shared host directories.
    public init(
        name: String,
        guestOS: VBGuestOS,
        cpuCount: Int = 4,
        memoryMB: Int = 4096,
        diskSizeMB: Int = 65536,
        displayWidth: Int? = 1920,
        displayHeight: Int? = 1080,
        networkMode: VBNetworkMode = .nat,
        sharedDirectories: [VBSharedDirectory] = []
    ) {
        self.name = name
        self.guestOS = guestOS
        self.cpuCount = cpuCount
        self.memoryMB = memoryMB
        self.diskSizeMB = diskSizeMB
        self.displayWidth = displayWidth
        self.displayHeight = displayHeight
        self.networkMode = networkMode
        self.sharedDirectories = sharedDirectories
    }

    /// Validates the configuration against platform constraints.
    /// - Throws: ``VBError/invalidConfiguration(reason:)`` if any value is out of range.
    public func validate() throws {
        guard (1...16).contains(cpuCount) else {
            throw VBError.invalidConfiguration(reason: "cpuCount must be between 1 and 16, got \(cpuCount)")
        }
        guard (2048...65536).contains(memoryMB) else {
            throw VBError.invalidConfiguration(reason: "memoryMB must be between 2048 and 65536, got \(memoryMB)")
        }
        guard diskSizeMB > 0 else {
            throw VBError.invalidConfiguration(reason: "diskSizeMB must be positive, got \(diskSizeMB)")
        }
        if let w = displayWidth, w <= 0 {
            throw VBError.invalidConfiguration(reason: "displayWidth must be positive, got \(w)")
        }
        if let h = displayHeight, h <= 0 {
            throw VBError.invalidConfiguration(reason: "displayHeight must be positive, got \(h)")
        }
    }
}
