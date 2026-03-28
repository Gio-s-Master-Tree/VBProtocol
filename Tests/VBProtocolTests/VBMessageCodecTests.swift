// VBMessageCodecTests.swift
// VBProtocolTests
//
// Copyright © 2026 VirtualBench. All rights reserved.

import XCTest
@testable import VBProtocol

/// Tests ``VBMessageCodec`` encode/decode operations, including string helpers and error handling.
final class VBMessageCodecTests: XCTestCase {

    private let codec = VBMessageCodec()

    // MARK: - Basic Encode / Decode

    func testEncodeProducesValidJSON() throws {
        let message = VBMessage.listVMs
        let data = try codec.encode(message)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["type"] as? String, "list_vms")
    }

    func testDecodeFromEncodedData() throws {
        let original = VBMessage.listVMs
        let data = try codec.encode(original)
        let decoded = try codec.decode(data)
        XCTAssertEqual(decoded, original)
    }

    // MARK: - String Encode / Decode

    func testEncodeToString() throws {
        let message = VBMessage.listVMs
        let string = try codec.encodeToString(message)
        XCTAssertTrue(string.contains("\"type\""))
        XCTAssertTrue(string.contains("list_vms"))
    }

    func testDecodeFromString() throws {
        let json = """
        {"type":"list_vms"}
        """
        let message = try codec.decodeFromString(json)
        XCTAssertEqual(message, .listVMs)
    }

    func testStringRoundTrip() throws {
        let hello = VBHello(
            clientName: "Test",
            clientVersion: "1.0",
            clientPlatform: .iOS,
            protocolVersion: 1
        )
        let original = VBMessage.hello(hello)
        let string = try codec.encodeToString(original)
        let decoded = try codec.decodeFromString(string)
        XCTAssertEqual(decoded, original)
    }

    // MARK: - Type Discriminator

    func testTypeDiscriminatorUsesSnakeCase() throws {
        let testCases: [(VBMessage, String)] = [
            (.listVMs, "list_vms"),
            (.hello(VBHello(clientName: "T", clientVersion: "1", clientPlatform: .iOS)), "hello"),
            (.startVM(id: UUID()), "start_vm"),
            (.stopVM(id: UUID()), "stop_vm"),
            (.pauseVM(id: UUID()), "pause_vm"),
            (.resumeVM(id: UUID()), "resume_vm"),
            (.deleteVM(id: UUID()), "delete_vm"),
            (.requestMetrics(vmID: UUID()), "request_metrics"),
            (.requestDisplay(vmID: UUID(), quality: .high), "request_display"),
            (.displayStarted(vmID: UUID(), width: 1920, height: 1080), "display_started"),
            (.displayStopped(vmID: UUID()), "display_stopped"),
            (.inputEvent(.mouseMove(x: 0, y: 0)), "input_event"),
            (.error(.connectionTimeout), "error"),
        ]

        for (message, expectedType) in testCases {
            let data = try codec.encode(message)
            let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            XCTAssertEqual(
                json["type"] as? String, expectedType,
                "Expected type '\(expectedType)' for \(message)"
            )
        }
    }

    // MARK: - Error Handling

    func testDecodeInvalidJSONThrowsCodecError() {
        let garbage = Data([0x00, 0x01, 0x02])
        XCTAssertThrowsError(try codec.decode(garbage)) { error in
            guard let vbError = error as? VBError else {
                XCTFail("Expected VBError, got \(type(of: error))")
                return
            }
            if case .codecError = vbError {
                // Expected
            } else {
                XCTFail("Expected codecError, got \(vbError)")
            }
        }
    }

    func testDecodeFromInvalidStringThrowsCodecError() {
        let invalidJSON = "{ not valid json }"
        XCTAssertThrowsError(try codec.decodeFromString(invalidJSON)) { error in
            guard let vbError = error as? VBError else {
                XCTFail("Expected VBError, got \(type(of: error))")
                return
            }
            if case .codecError = vbError {
                // Expected
            } else {
                XCTFail("Expected codecError, got \(vbError)")
            }
        }
    }

    func testDecodeUnknownTypeThrowsCodecError() {
        let json = """
        {"type":"unknown_message_type","payload":{}}
        """
        guard let data = json.data(using: .utf8) else {
            XCTFail("Failed to create data from JSON string")
            return
        }
        XCTAssertThrowsError(try codec.decode(data)) { error in
            guard error is VBError else {
                XCTFail("Expected VBError, got \(type(of: error))")
                return
            }
        }
    }

    // MARK: - Complex Message Round Trip

    func testComplexVMListRoundTrip() throws {
        let statuses = [
            VBVMStatus(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                name: "Ubuntu 24.04",
                guestOS: .linux,
                state: .running,
                cpuCount: 4,
                memoryGB: 8,
                diskSizeGB: 64,
                displayResolution: VBDisplayResolution(width: 1920, height: 1080),
                createdAt: ISO8601DateFormatter().date(from: "2026-01-01T00:00:00Z")!,
                lastStartedAt: ISO8601DateFormatter().date(from: "2026-03-28T08:00:00Z")!
            ),
            VBVMStatus(
                id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
                name: "Windows 11 Pro",
                guestOS: .windows,
                state: .stopped,
                cpuCount: 8,
                memoryGB: 16,
                diskSizeGB: 256,
                createdAt: ISO8601DateFormatter().date(from: "2026-02-15T12:00:00Z")!
            )
        ]

        let original = VBMessage.vmList(statuses)
        let data = try codec.encode(original)
        let decoded = try codec.decode(data)
        XCTAssertEqual(decoded, original)
    }

    func testComplexCloudRegionsRoundTrip() throws {
        let regions = [
            VBCloudRegion(
                id: "us-east-1",
                name: "US East",
                location: "Virginia",
                available: true,
                instanceTypes: [
                    VBInstanceType(
                        id: "vb.small",
                        name: "Small",
                        cpuCores: 2,
                        memoryGB: 4,
                        storageTB: 0.25,
                        pricePerHour: Decimal(string: "0.50")!
                    ),
                    VBInstanceType(
                        id: "vb.large",
                        name: "Large",
                        cpuCores: 8,
                        memoryGB: 16,
                        storageTB: 1.0,
                        pricePerHour: Decimal(string: "2.00")!
                    )
                ]
            ),
            VBCloudRegion(
                id: "eu-west-1",
                name: "EU West",
                location: "Ireland",
                available: false,
                instanceTypes: []
            )
        ]

        let original = VBMessage.cloudRegions(regions)
        let data = try codec.encode(original)
        let decoded = try codec.decode(data)
        XCTAssertEqual(decoded, original)
    }

    // MARK: - Frame Codec

    func testFrameCodecRoundTrip() throws {
        let frameCodec = VBFrameCodec()
        let frame = VBDisplayFrame(
            vmID: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
            timestamp: 1_000_000_000,
            frameData: Data(repeating: 0xAB, count: 1024),
            isKeyFrame: true,
            width: 1920,
            height: 1080
        )

        let encoded = try frameCodec.encode(frame)
        let decoded = try frameCodec.decode(encoded)

        XCTAssertEqual(decoded.vmID, frame.vmID)
        XCTAssertEqual(decoded.timestamp, frame.timestamp)
        XCTAssertEqual(decoded.frameData, frame.frameData)
        XCTAssertEqual(decoded.isKeyFrame, frame.isKeyFrame)
        XCTAssertEqual(decoded.width, frame.width)
        XCTAssertEqual(decoded.height, frame.height)
    }

    func testFrameCodecNonKeyFrame() throws {
        let frameCodec = VBFrameCodec()
        let frame = VBDisplayFrame(
            vmID: UUID(),
            timestamp: 500_000_000,
            frameData: Data(repeating: 0xCD, count: 512),
            isKeyFrame: false,
            width: 1280,
            height: 720
        )

        let encoded = try frameCodec.encode(frame)
        let decoded = try frameCodec.decode(encoded)

        XCTAssertFalse(decoded.isKeyFrame)
        XCTAssertEqual(decoded.frameData.count, 512)
    }

    func testFrameCodecTruncatedDataThrows() {
        let frameCodec = VBFrameCodec()
        let shortData = Data(repeating: 0x00, count: 10)

        XCTAssertThrowsError(try frameCodec.decode(shortData)) { error in
            guard let vbError = error as? VBError,
                  case .codecError = vbError else {
                XCTFail("Expected VBError.codecError, got \(error)")
                return
            }
        }
    }

    func testFrameCodecEmptyPayload() throws {
        let frameCodec = VBFrameCodec()
        let frame = VBDisplayFrame(
            vmID: UUID(),
            timestamp: 0,
            frameData: Data(),
            isKeyFrame: true,
            width: 640,
            height: 480
        )

        let encoded = try frameCodec.encode(frame)
        XCTAssertEqual(encoded.count, VBFrameCodec.headerSize)

        let decoded = try frameCodec.decode(encoded)
        XCTAssertTrue(decoded.frameData.isEmpty)
    }

    // MARK: - VBError LocalizedError

    func testErrorLocalizedDescriptions() {
        let errors: [(VBError, String)] = [
            (.connectionTimeout, "Connection timed out."),
            (.sessionExpired, "Session has expired. Please re-authenticate."),
        ]

        for (error, expected) in errors {
            XCTAssertEqual(error.errorDescription, expected)
        }
    }

    // MARK: - VBVMConfiguration Validation

    func testConfigurationValidationSuccess() throws {
        let config = VBVMConfiguration(
            name: "Valid VM",
            guestOS: .linux,
            cpuCount: 4,
            memoryMB: 4096,
            diskSizeMB: 65536
        )
        XCTAssertNoThrow(try config.validate())
    }

    func testConfigurationInvalidCPUCount() {
        let config = VBVMConfiguration(
            name: "Bad CPU",
            guestOS: .linux,
            cpuCount: 32,
            memoryMB: 4096,
            diskSizeMB: 65536
        )
        XCTAssertThrowsError(try config.validate()) { error in
            guard let vbError = error as? VBError,
                  case .invalidConfiguration = vbError else {
                XCTFail("Expected VBError.invalidConfiguration")
                return
            }
        }
    }

    func testConfigurationInvalidMemory() {
        let config = VBVMConfiguration(
            name: "Bad Memory",
            guestOS: .linux,
            cpuCount: 4,
            memoryMB: 512,
            diskSizeMB: 65536
        )
        XCTAssertThrowsError(try config.validate()) { error in
            guard let vbError = error as? VBError,
                  case .invalidConfiguration = vbError else {
                XCTFail("Expected VBError.invalidConfiguration")
                return
            }
        }
    }

    func testConfigurationInvalidDiskSize() {
        let config = VBVMConfiguration(
            name: "Bad Disk",
            guestOS: .linux,
            cpuCount: 4,
            memoryMB: 4096,
            diskSizeMB: 0
        )
        XCTAssertThrowsError(try config.validate()) { error in
            guard let vbError = error as? VBError,
                  case .invalidConfiguration = vbError else {
                XCTFail("Expected VBError.invalidConfiguration")
                return
            }
        }
    }
}
