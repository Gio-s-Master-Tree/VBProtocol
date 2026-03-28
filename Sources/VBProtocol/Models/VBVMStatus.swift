// VBVMStatus.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBGuestOS

/// The guest operating system type running inside a virtual machine.
public enum VBGuestOS: String, Codable, Sendable, CaseIterable {
    /// Linux-based guest operating system.
    case linux
    /// macOS guest operating system.
    case macOS
    /// Windows guest operating system.
    case windows
}

// MARK: - VBVMState

/// Represents the current lifecycle state of a virtual machine.
public enum VBVMState: String, Codable, Sendable, CaseIterable {
    /// The VM is powered off.
    case stopped
    /// The VM is in the process of booting.
    case starting
    /// The VM is running and available.
    case running
    /// The VM is paused (frozen in memory).
    case paused
    /// The VM has encountered an unrecoverable error.
    case error
}

// MARK: - VBDisplayResolution

/// A display resolution descriptor for a virtual machine.
public struct VBDisplayResolution: Codable, Sendable, Equatable, Hashable {
    /// Horizontal pixel count.
    public let width: Int
    /// Vertical pixel count.
    public let height: Int

    /// Creates a new display resolution.
    /// - Parameters:
    ///   - width: Horizontal pixel count.
    ///   - height: Vertical pixel count.
    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

// MARK: - VBVMStateChange

/// Describes a VM lifecycle state transition pushed from the server.
public struct VBVMStateChange: Codable, Sendable, Equatable {
    /// The unique identifier of the virtual machine.
    public let vmID: UUID
    /// The previous state of the VM.
    public let previousState: VBVMState
    /// The new (current) state of the VM.
    public let currentState: VBVMState
    /// An optional human-readable reason for the transition.
    public let reason: String?
    /// The timestamp of the state change.
    public let timestamp: Date

    /// Creates a new state change descriptor.
    /// - Parameters:
    ///   - vmID: The unique identifier of the virtual machine.
    ///   - previousState: The previous state.
    ///   - currentState: The new state.
    ///   - reason: An optional reason string.
    ///   - timestamp: When the transition occurred.
    public init(
        vmID: UUID,
        previousState: VBVMState,
        currentState: VBVMState,
        reason: String? = nil,
        timestamp: Date = Date()
    ) {
        self.vmID = vmID
        self.previousState = previousState
        self.currentState = currentState
        self.reason = reason
        self.timestamp = timestamp
    }
}

// MARK: - VBVMStatus

/// A snapshot of a virtual machine's current status, including hardware
/// configuration and lifecycle state.
///
/// `VBVMStatus` is the primary model used in VM list responses and state
/// notifications throughout the VirtualBench protocol.
public struct VBVMStatus: Codable, Identifiable, Sendable, Equatable {
    /// The unique identifier for this VM.
    public let id: UUID
    /// A human-readable name for the VM.
    public var name: String
    /// The guest operating system.
    public var guestOS: VBGuestOS
    /// The current lifecycle state.
    public var state: VBVMState
    /// The number of virtual CPU cores allocated.
    public var cpuCount: Int
    /// Memory allocated in gigabytes.
    public var memoryGB: Int
    /// Disk size in gigabytes.
    public var diskSizeGB: Int
    /// The current display resolution, if available.
    public var displayResolution: VBDisplayResolution?
    /// Optional JPEG thumbnail data for UI previews.
    public var thumbnailData: Data?
    /// The date and time the VM was created.
    public var createdAt: Date
    /// The date and time the VM was last started, if ever.
    public var lastStartedAt: Date?

    /// Creates a new VM status snapshot.
    /// - Parameters:
    ///   - id: Unique identifier.
    ///   - name: Human-readable name.
    ///   - guestOS: Guest operating system.
    ///   - state: Current lifecycle state.
    ///   - cpuCount: Number of virtual CPUs.
    ///   - memoryGB: Allocated memory in GB.
    ///   - diskSizeGB: Disk size in GB.
    ///   - displayResolution: Optional display resolution.
    ///   - thumbnailData: Optional JPEG thumbnail data.
    ///   - createdAt: Creation timestamp.
    ///   - lastStartedAt: Last start timestamp.
    public init(
        id: UUID = UUID(),
        name: String,
        guestOS: VBGuestOS,
        state: VBVMState,
        cpuCount: Int,
        memoryGB: Int,
        diskSizeGB: Int,
        displayResolution: VBDisplayResolution? = nil,
        thumbnailData: Data? = nil,
        createdAt: Date = Date(),
        lastStartedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.guestOS = guestOS
        self.state = state
        self.cpuCount = cpuCount
        self.memoryGB = memoryGB
        self.diskSizeGB = diskSizeGB
        self.displayResolution = displayResolution
        self.thumbnailData = thumbnailData
        self.createdAt = createdAt
        self.lastStartedAt = lastStartedAt
    }
}
