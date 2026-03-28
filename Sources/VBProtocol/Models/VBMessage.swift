// VBMessage.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBMessage

/// The top-level protocol message type for all VirtualBench communication.
///
/// Every message transmitted over the WebSocket connection is encoded as a
/// `VBMessage`. The JSON representation uses a `"type"` discriminator field
/// with snake_case values to identify the message variant.
///
/// ## Wire Format
///
/// ```json
/// {
///   "type": "hello",
///   "payload": { "clientName": "VirtualBench iOS", ... }
/// }
/// ```
///
/// Messages without a payload (e.g. ``listVMs``) omit the `"payload"` key.
public enum VBMessage: Codable, Sendable, Equatable {

    // MARK: Authentication

    /// Client handshake message with identification and capabilities.
    case hello(VBHello)
    /// Server authentication challenge with nonce.
    case authChallenge(VBAuthChallenge)
    /// Client authentication response with HMAC signature.
    case authResponse(VBAuthResponse)
    /// Server confirmation of successful authentication.
    case authenticated(VBSession)

    // MARK: VM Management

    /// Request to list all available virtual machines.
    case listVMs
    /// Response containing an array of VM statuses.
    case vmList([VBVMStatus])
    /// Request to start a virtual machine.
    case startVM(id: UUID)
    /// Request to stop a virtual machine.
    case stopVM(id: UUID)
    /// Request to pause a virtual machine.
    case pauseVM(id: UUID)
    /// Request to resume a paused virtual machine.
    case resumeVM(id: UUID)
    /// Request to delete a virtual machine.
    case deleteVM(id: UUID)
    /// Request to create a new virtual machine.
    case createVM(VBVMConfiguration)
    /// Push notification of a VM state change.
    case vmStateChanged(VBVMStateChange)

    // MARK: Display

    /// Request to start a display stream for a VM.
    case requestDisplay(vmID: UUID, quality: VBDisplayQuality)
    /// Notification that a display stream has started.
    case displayStarted(vmID: UUID, width: Int, height: Int)
    /// Notification that a display stream has stopped.
    case displayStopped(vmID: UUID)

    // MARK: Input

    /// A user input event to forward to a VM.
    case inputEvent(VBInputEvent)

    // MARK: Metrics

    /// Request performance metrics for a VM.
    case requestMetrics(vmID: UUID)
    /// Performance metrics response.
    case metrics(VBPerformanceMetrics)

    // MARK: Cloud

    /// Request to provision a VM in the cloud.
    case provisionVM(VBCloudProvisionRequest)
    /// Cloud provisioning status update.
    case provisionStatus(VBProvisionStatus)
    /// List of available cloud regions.
    case cloudRegions([VBCloudRegion])

    // MARK: Error

    /// An error from the server.
    case error(VBError)

    // MARK: - Wire Type

    /// The snake_case type discriminator values used in JSON serialization.
    internal enum WireType: String, Codable {
        case hello
        case authChallenge = "auth_challenge"
        case authResponse = "auth_response"
        case authenticated
        case listVMs = "list_vms"
        case vmList = "vm_list"
        case startVM = "start_vm"
        case stopVM = "stop_vm"
        case pauseVM = "pause_vm"
        case resumeVM = "resume_vm"
        case deleteVM = "delete_vm"
        case createVM = "create_vm"
        case vmStateChanged = "vm_state_changed"
        case requestDisplay = "request_display"
        case displayStarted = "display_started"
        case displayStopped = "display_stopped"
        case inputEvent = "input_event"
        case requestMetrics = "request_metrics"
        case metrics
        case provisionVM = "provision_vm"
        case provisionStatus = "provision_status"
        case cloudRegions = "cloud_regions"
        case error
    }

    // MARK: - Coding Keys

    private enum CodingKeys: String, CodingKey {
        case type
        case payload
    }

    // MARK: - Payload Helpers

    /// Helper structures for messages with inline associated values (not a single payload type).
    private struct VMIDPayload: Codable, Equatable {
        let id: UUID
    }

    private struct RequestDisplayPayload: Codable, Equatable {
        let vmID: UUID
        let quality: VBDisplayQuality
    }

    private struct DisplayStartedPayload: Codable, Equatable {
        let vmID: UUID
        let width: Int
        let height: Int
    }

    private struct DisplayStoppedPayload: Codable, Equatable {
        let vmID: UUID
    }

    private struct RequestMetricsPayload: Codable, Equatable {
        let vmID: UUID
    }

    // MARK: - Decodable

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let wireType = try container.decode(WireType.self, forKey: .type)

        switch wireType {
        case .hello:
            self = .hello(try container.decode(VBHello.self, forKey: .payload))
        case .authChallenge:
            self = .authChallenge(try container.decode(VBAuthChallenge.self, forKey: .payload))
        case .authResponse:
            self = .authResponse(try container.decode(VBAuthResponse.self, forKey: .payload))
        case .authenticated:
            self = .authenticated(try container.decode(VBSession.self, forKey: .payload))
        case .listVMs:
            self = .listVMs
        case .vmList:
            self = .vmList(try container.decode([VBVMStatus].self, forKey: .payload))
        case .startVM:
            let p = try container.decode(VMIDPayload.self, forKey: .payload)
            self = .startVM(id: p.id)
        case .stopVM:
            let p = try container.decode(VMIDPayload.self, forKey: .payload)
            self = .stopVM(id: p.id)
        case .pauseVM:
            let p = try container.decode(VMIDPayload.self, forKey: .payload)
            self = .pauseVM(id: p.id)
        case .resumeVM:
            let p = try container.decode(VMIDPayload.self, forKey: .payload)
            self = .resumeVM(id: p.id)
        case .deleteVM:
            let p = try container.decode(VMIDPayload.self, forKey: .payload)
            self = .deleteVM(id: p.id)
        case .createVM:
            self = .createVM(try container.decode(VBVMConfiguration.self, forKey: .payload))
        case .vmStateChanged:
            self = .vmStateChanged(try container.decode(VBVMStateChange.self, forKey: .payload))
        case .requestDisplay:
            let p = try container.decode(RequestDisplayPayload.self, forKey: .payload)
            self = .requestDisplay(vmID: p.vmID, quality: p.quality)
        case .displayStarted:
            let p = try container.decode(DisplayStartedPayload.self, forKey: .payload)
            self = .displayStarted(vmID: p.vmID, width: p.width, height: p.height)
        case .displayStopped:
            let p = try container.decode(DisplayStoppedPayload.self, forKey: .payload)
            self = .displayStopped(vmID: p.vmID)
        case .inputEvent:
            self = .inputEvent(try container.decode(VBInputEvent.self, forKey: .payload))
        case .requestMetrics:
            let p = try container.decode(RequestMetricsPayload.self, forKey: .payload)
            self = .requestMetrics(vmID: p.vmID)
        case .metrics:
            self = .metrics(try container.decode(VBPerformanceMetrics.self, forKey: .payload))
        case .provisionVM:
            self = .provisionVM(try container.decode(VBCloudProvisionRequest.self, forKey: .payload))
        case .provisionStatus:
            self = .provisionStatus(try container.decode(VBProvisionStatus.self, forKey: .payload))
        case .cloudRegions:
            self = .cloudRegions(try container.decode([VBCloudRegion].self, forKey: .payload))
        case .error:
            self = .error(try container.decode(VBError.self, forKey: .payload))
        }
    }

    // MARK: - Encodable

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .hello(let payload):
            try container.encode(WireType.hello, forKey: .type)
            try container.encode(payload, forKey: .payload)

        case .authChallenge(let payload):
            try container.encode(WireType.authChallenge, forKey: .type)
            try container.encode(payload, forKey: .payload)

        case .authResponse(let payload):
            try container.encode(WireType.authResponse, forKey: .type)
            try container.encode(payload, forKey: .payload)

        case .authenticated(let payload):
            try container.encode(WireType.authenticated, forKey: .type)
            try container.encode(payload, forKey: .payload)

        case .listVMs:
            try container.encode(WireType.listVMs, forKey: .type)

        case .vmList(let statuses):
            try container.encode(WireType.vmList, forKey: .type)
            try container.encode(statuses, forKey: .payload)

        case .startVM(let id):
            try container.encode(WireType.startVM, forKey: .type)
            try container.encode(VMIDPayload(id: id), forKey: .payload)

        case .stopVM(let id):
            try container.encode(WireType.stopVM, forKey: .type)
            try container.encode(VMIDPayload(id: id), forKey: .payload)

        case .pauseVM(let id):
            try container.encode(WireType.pauseVM, forKey: .type)
            try container.encode(VMIDPayload(id: id), forKey: .payload)

        case .resumeVM(let id):
            try container.encode(WireType.resumeVM, forKey: .type)
            try container.encode(VMIDPayload(id: id), forKey: .payload)

        case .deleteVM(let id):
            try container.encode(WireType.deleteVM, forKey: .type)
            try container.encode(VMIDPayload(id: id), forKey: .payload)

        case .createVM(let config):
            try container.encode(WireType.createVM, forKey: .type)
            try container.encode(config, forKey: .payload)

        case .vmStateChanged(let change):
            try container.encode(WireType.vmStateChanged, forKey: .type)
            try container.encode(change, forKey: .payload)

        case .requestDisplay(let vmID, let quality):
            try container.encode(WireType.requestDisplay, forKey: .type)
            try container.encode(RequestDisplayPayload(vmID: vmID, quality: quality), forKey: .payload)

        case .displayStarted(let vmID, let width, let height):
            try container.encode(WireType.displayStarted, forKey: .type)
            try container.encode(DisplayStartedPayload(vmID: vmID, width: width, height: height), forKey: .payload)

        case .displayStopped(let vmID):
            try container.encode(WireType.displayStopped, forKey: .type)
            try container.encode(DisplayStoppedPayload(vmID: vmID), forKey: .payload)

        case .inputEvent(let event):
            try container.encode(WireType.inputEvent, forKey: .type)
            try container.encode(event, forKey: .payload)

        case .requestMetrics(let vmID):
            try container.encode(WireType.requestMetrics, forKey: .type)
            try container.encode(RequestMetricsPayload(vmID: vmID), forKey: .payload)

        case .metrics(let metrics):
            try container.encode(WireType.metrics, forKey: .type)
            try container.encode(metrics, forKey: .payload)

        case .provisionVM(let request):
            try container.encode(WireType.provisionVM, forKey: .type)
            try container.encode(request, forKey: .payload)

        case .provisionStatus(let status):
            try container.encode(WireType.provisionStatus, forKey: .type)
            try container.encode(status, forKey: .payload)

        case .cloudRegions(let regions):
            try container.encode(WireType.cloudRegions, forKey: .type)
            try container.encode(regions, forKey: .payload)

        case .error(let error):
            try container.encode(WireType.error, forKey: .type)
            try container.encode(error, forKey: .payload)
        }
    }
}
