// VBMessageCodableTests.swift
// VBProtocolTests
//
// Copyright © 2026 VirtualBench. All rights reserved.

import XCTest
@testable import VBProtocol

/// Tests round-trip encoding and decoding of every ``VBMessage`` case.
final class VBMessageCodableTests: XCTestCase {

    private let codec = VBMessageCodec()

    // MARK: - Helpers

    /// Encodes a message to JSON and decodes it back, asserting equality.
    private func assertRoundTrip(
        _ message: VBMessage,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let data = try codec.encode(message)
        let decoded = try codec.decode(data)
        XCTAssertEqual(decoded, message, file: file, line: line)
    }

    /// Asserts that the encoded JSON contains a specific type discriminator value.
    private func assertTypeField(
        _ message: VBMessage,
        expected: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let data = try codec.encode(message)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(json?["type"] as? String, expected, file: file, line: line)
    }

    // MARK: - Authentication Messages

    func testHelloRoundTrip() throws {
        let hello = VBHello(
            clientName: "VirtualBench iOS",
            clientVersion: "1.0.0",
            clientPlatform: .iOS,
            protocolVersion: 1
        )
        try assertRoundTrip(.hello(hello))
        try assertTypeField(.hello(hello), expected: "hello")
    }

    func testAuthChallengeRoundTrip() throws {
        let challenge = VBAuthChallenge(
            nonce: Data([0x01, 0x02, 0x03, 0x04]),
            serverName: "My Mac Studio",
            supportedMethods: [.pin, .qrCode]
        )
        try assertRoundTrip(.authChallenge(challenge))
        try assertTypeField(.authChallenge(challenge), expected: "auth_challenge")
    }

    func testAuthResponseRoundTrip() throws {
        let response = VBAuthResponse(
            method: .pin,
            signature: Data([0xAA, 0xBB, 0xCC]),
            clientPublicKey: Data([0xDD, 0xEE, 0xFF])
        )
        try assertRoundTrip(.authResponse(response))
        try assertTypeField(.authResponse(response), expected: "auth_response")
    }

    func testAuthenticatedRoundTrip() throws {
        let session = VBSession(
            sessionID: UUID(uuidString: "12345678-1234-1234-1234-123456789ABC")!,
            expiresAt: ISO8601DateFormatter().date(from: "2026-12-31T23:59:59Z")!,
            permissions: [.viewVMs, .controlVMs, .createVMs]
        )
        try assertRoundTrip(.authenticated(session))
        try assertTypeField(.authenticated(session), expected: "authenticated")
    }

    // MARK: - VM Management Messages

    func testListVMsRoundTrip() throws {
        try assertRoundTrip(.listVMs)
        try assertTypeField(.listVMs, expected: "list_vms")
    }

    func testVMListRoundTrip() throws {
        let statuses = [
            VBVMStatus(
                id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
                name: "Ubuntu 24.04",
                guestOS: .linux,
                state: .running,
                cpuCount: 4,
                memoryGB: 8,
                diskSizeGB: 64,
                createdAt: ISO8601DateFormatter().date(from: "2026-01-15T10:00:00Z")!
            ),
            VBVMStatus(
                id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!,
                name: "Windows 11",
                guestOS: .windows,
                state: .stopped,
                cpuCount: 8,
                memoryGB: 16,
                diskSizeGB: 128,
                createdAt: ISO8601DateFormatter().date(from: "2026-02-20T14:30:00Z")!
            )
        ]
        try assertRoundTrip(.vmList(statuses))
        try assertTypeField(.vmList(statuses), expected: "vm_list")
    }

    func testStartVMRoundTrip() throws {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.startVM(id: id))
        try assertTypeField(.startVM(id: id), expected: "start_vm")
    }

    func testStopVMRoundTrip() throws {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.stopVM(id: id))
        try assertTypeField(.stopVM(id: id), expected: "stop_vm")
    }

    func testPauseVMRoundTrip() throws {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.pauseVM(id: id))
        try assertTypeField(.pauseVM(id: id), expected: "pause_vm")
    }

    func testResumeVMRoundTrip() throws {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.resumeVM(id: id))
        try assertTypeField(.resumeVM(id: id), expected: "resume_vm")
    }

    func testDeleteVMRoundTrip() throws {
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.deleteVM(id: id))
        try assertTypeField(.deleteVM(id: id), expected: "delete_vm")
    }

    func testCreateVMRoundTrip() throws {
        let config = VBVMConfiguration(
            name: "Test VM",
            guestOS: .linux,
            cpuCount: 4,
            memoryMB: 8192,
            diskSizeMB: 65536,
            displayWidth: 1920,
            displayHeight: 1080,
            networkMode: .nat,
            sharedDirectories: [
                VBSharedDirectory(name: "Downloads", hostPath: "/Users/test/Downloads", readOnly: false)
            ]
        )
        try assertRoundTrip(.createVM(config))
        try assertTypeField(.createVM(config), expected: "create_vm")
    }

    func testVMStateChangedRoundTrip() throws {
        let change = VBVMStateChange(
            vmID: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
            previousState: .stopped,
            currentState: .starting,
            reason: "User initiated start",
            timestamp: ISO8601DateFormatter().date(from: "2026-03-15T08:00:00Z")!
        )
        try assertRoundTrip(.vmStateChanged(change))
        try assertTypeField(.vmStateChanged(change), expected: "vm_state_changed")
    }

    // MARK: - Display Messages

    func testRequestDisplayRoundTrip() throws {
        let vmID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.requestDisplay(vmID: vmID, quality: .high))
        try assertTypeField(.requestDisplay(vmID: vmID, quality: .high), expected: "request_display")
    }

    func testDisplayStartedRoundTrip() throws {
        let vmID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.displayStarted(vmID: vmID, width: 1920, height: 1080))
        try assertTypeField(.displayStarted(vmID: vmID, width: 1920, height: 1080), expected: "display_started")
    }

    func testDisplayStoppedRoundTrip() throws {
        let vmID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.displayStopped(vmID: vmID))
        try assertTypeField(.displayStopped(vmID: vmID), expected: "display_stopped")
    }

    // MARK: - Input Messages

    func testInputEventMouseMoveRoundTrip() throws {
        let event = VBInputEvent.mouseMove(x: 0.5, y: 0.75)
        try assertRoundTrip(.inputEvent(event))
        try assertTypeField(.inputEvent(event), expected: "input_event")
    }

    func testInputEventMouseDownRoundTrip() throws {
        let event = VBInputEvent.mouseDown(button: .left, x: 0.1, y: 0.2)
        try assertRoundTrip(.inputEvent(event))
    }

    func testInputEventMouseUpRoundTrip() throws {
        let event = VBInputEvent.mouseUp(button: .right, x: 0.3, y: 0.4)
        try assertRoundTrip(.inputEvent(event))
    }

    func testInputEventMouseScrollRoundTrip() throws {
        let event = VBInputEvent.mouseScroll(deltaX: 0.0, deltaY: -3.5)
        try assertRoundTrip(.inputEvent(event))
    }

    func testInputEventKeyDownRoundTrip() throws {
        let event = VBInputEvent.keyDown(
            keyCode: 0x00,
            characters: "a",
            modifiers: [.shift, .command]
        )
        try assertRoundTrip(.inputEvent(event))
    }

    func testInputEventKeyUpRoundTrip() throws {
        let event = VBInputEvent.keyUp(
            keyCode: 0x00,
            characters: "a",
            modifiers: VBModifiers(rawValue: 0)
        )
        try assertRoundTrip(.inputEvent(event))
    }

    func testInputEventTouchRoundTrip() throws {
        let touch = VBTouchEvent(
            phase: .began,
            touches: [
                VBTouchPoint(id: 1, x: 0.5, y: 0.5, force: 0.8),
                VBTouchPoint(id: 2, x: 0.3, y: 0.7, force: 0.6)
            ]
        )
        try assertRoundTrip(.inputEvent(.touch(touch)))
    }

    // MARK: - Metrics Messages

    func testRequestMetricsRoundTrip() throws {
        let vmID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        try assertRoundTrip(.requestMetrics(vmID: vmID))
        try assertTypeField(.requestMetrics(vmID: vmID), expected: "request_metrics")
    }

    func testMetricsRoundTrip() throws {
        let metrics = VBPerformanceMetrics(
            vmID: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
            timestamp: ISO8601DateFormatter().date(from: "2026-03-15T08:00:00Z")!,
            cpuUsage: 0.45,
            memoryUsedMB: 4096,
            memoryTotalMB: 8192,
            diskUsedMB: 32000,
            diskTotalMB: 65536,
            networkBytesIn: 1_000_000,
            networkBytesOut: 500_000,
            displayFPS: 60
        )
        try assertRoundTrip(.metrics(metrics))
        try assertTypeField(.metrics(metrics), expected: "metrics")
    }

    // MARK: - Cloud Messages

    func testProvisionVMRoundTrip() throws {
        let request = VBCloudProvisionRequest(
            guestOS: .linux,
            instanceType: "vb.large",
            region: "us-east-1",
            vmConfig: VBVMConfiguration(
                name: "Cloud Ubuntu",
                guestOS: .linux,
                cpuCount: 8,
                memoryMB: 16384,
                diskSizeMB: 131072
            )
        )
        try assertRoundTrip(.provisionVM(request))
        try assertTypeField(.provisionVM(request), expected: "provision_vm")
    }

    func testProvisionStatusRoundTrip() throws {
        let status = VBProvisionStatus(
            state: .provisioning,
            message: "Allocating resources...",
            vmID: nil
        )
        try assertRoundTrip(.provisionStatus(status))
        try assertTypeField(.provisionStatus(status), expected: "provision_status")
    }

    func testCloudRegionsRoundTrip() throws {
        let regions = [
            VBCloudRegion(
                id: "us-east-1",
                name: "US East (Virginia)",
                location: "Virginia, USA",
                available: true,
                instanceTypes: [
                    VBInstanceType(
                        id: "vb.large",
                        name: "VB Large",
                        cpuCores: 8,
                        memoryGB: 16,
                        storageTB: 0.5,
                        pricePerHour: Decimal(string: "1.25")!
                    )
                ]
            )
        ]
        try assertRoundTrip(.cloudRegions(regions))
        try assertTypeField(.cloudRegions(regions), expected: "cloud_regions")
    }

    // MARK: - Error Messages

    func testErrorRoundTrip() throws {
        let errors: [VBError] = [
            .connectionFailed(reason: "Network unreachable"),
            .connectionLost(reason: "Server closed connection"),
            .connectionTimeout,
            .authenticationFailed(reason: "Invalid PIN"),
            .sessionExpired,
            .permissionDenied(permission: "createVMs"),
            .vmNotFound(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!),
            .vmOperationFailed(
                id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
                operation: "start",
                reason: "Insufficient resources"
            ),
            .invalidConfiguration(reason: "cpuCount must be between 1 and 16"),
            .displayError(reason: "Codec initialization failed"),
            .codecError(reason: "Malformed JSON"),
            .cloudError(reason: "Region unavailable"),
            .serverError(code: 500, message: "Internal server error"),
            .unknown(message: "Something unexpected happened")
        ]

        for error in errors {
            try assertRoundTrip(.error(error))
        }

        try assertTypeField(.error(.connectionTimeout), expected: "error")
    }
}
