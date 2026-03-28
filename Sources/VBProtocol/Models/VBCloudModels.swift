// VBCloudModels.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBInstanceType

/// Describes a cloud compute instance type available for provisioning.
public struct VBInstanceType: Codable, Sendable, Identifiable, Equatable {
    /// A unique identifier for this instance type.
    public let id: String
    /// A human-readable name (e.g. "vb.large").
    public let name: String
    /// Number of CPU cores.
    public let cpuCores: Int
    /// Memory in gigabytes.
    public let memoryGB: Int
    /// Storage in terabytes.
    public let storageTB: Double
    /// Hourly price in USD.
    public let pricePerHour: Decimal

    /// Creates a new instance type descriptor.
    /// - Parameters:
    ///   - id: Unique identifier.
    ///   - name: Display name.
    ///   - cpuCores: CPU core count.
    ///   - memoryGB: Memory in GB.
    ///   - storageTB: Storage in TB.
    ///   - pricePerHour: Hourly price in USD.
    public init(
        id: String,
        name: String,
        cpuCores: Int,
        memoryGB: Int,
        storageTB: Double,
        pricePerHour: Decimal
    ) {
        self.id = id
        self.name = name
        self.cpuCores = cpuCores
        self.memoryGB = memoryGB
        self.storageTB = storageTB
        self.pricePerHour = pricePerHour
    }
}

// MARK: - VBCloudRegion

/// A geographic region where VirtualBench cloud instances can be provisioned.
public struct VBCloudRegion: Codable, Sendable, Identifiable, Equatable {
    /// A unique identifier for this region (e.g. "us-east-1").
    public let id: String
    /// A human-readable region name (e.g. "US East (Virginia)").
    public let name: String
    /// A short location descriptor (e.g. "Virginia, USA").
    public let location: String
    /// Whether this region is currently available for new provisioning.
    public let available: Bool
    /// The instance types available in this region.
    public let instanceTypes: [VBInstanceType]

    /// Creates a new cloud region descriptor.
    /// - Parameters:
    ///   - id: Region identifier.
    ///   - name: Display name.
    ///   - location: Short location descriptor.
    ///   - available: Availability flag.
    ///   - instanceTypes: Available instance types.
    public init(
        id: String,
        name: String,
        location: String,
        available: Bool,
        instanceTypes: [VBInstanceType]
    ) {
        self.id = id
        self.name = name
        self.location = location
        self.available = available
        self.instanceTypes = instanceTypes
    }
}

// MARK: - VBCloudProvisionRequest

/// A request to provision a new virtual machine in the cloud.
public struct VBCloudProvisionRequest: Codable, Sendable, Equatable {
    /// The desired guest operating system.
    public let guestOS: VBGuestOS
    /// The cloud instance type to use.
    public let instanceType: String
    /// The target cloud region.
    public let region: String
    /// The VM configuration to apply once provisioned.
    public let vmConfig: VBVMConfiguration

    /// Creates a new cloud provision request.
    /// - Parameters:
    ///   - guestOS: Guest OS type.
    ///   - instanceType: Instance type identifier.
    ///   - region: Region identifier.
    ///   - vmConfig: VM configuration.
    public init(
        guestOS: VBGuestOS,
        instanceType: String,
        region: String,
        vmConfig: VBVMConfiguration
    ) {
        self.guestOS = guestOS
        self.instanceType = instanceType
        self.region = region
        self.vmConfig = vmConfig
    }
}

// MARK: - VBProvisionState

/// The current state of a cloud provisioning operation.
public enum VBProvisionState: String, Codable, Sendable, CaseIterable {
    /// The request is queued for processing.
    case queued
    /// The VM is being provisioned.
    case provisioning
    /// The VM is provisioned and ready to use.
    case ready
    /// Provisioning has failed.
    case failed
}

// MARK: - VBProvisionStatus

/// Status update for a cloud provisioning operation.
public struct VBProvisionStatus: Codable, Sendable, Equatable {
    /// The current state of provisioning.
    public let state: VBProvisionState
    /// A human-readable message about the provisioning progress.
    public let message: String
    /// The ID of the provisioned VM, available when state is ``VBProvisionState/ready``.
    public let vmID: UUID?

    /// Creates a new provision status.
    /// - Parameters:
    ///   - state: Current provisioning state.
    ///   - message: Status message.
    ///   - vmID: Optional VM identifier (available when ready).
    public init(state: VBProvisionState, message: String, vmID: UUID? = nil) {
        self.state = state
        self.message = message
        self.vmID = vmID
    }
}
