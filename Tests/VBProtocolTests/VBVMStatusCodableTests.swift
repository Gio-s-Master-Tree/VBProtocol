// VBVMStatusCodableTests.swift
// VBProtocolTests
//
// Copyright © 2026 VirtualBench. All rights reserved.

import XCTest
@testable import VBProtocol

/// Tests ``VBVMStatus`` Codable conformance, including all nested types.
final class VBVMStatusCodableTests: XCTestCase {

    private let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.dataEncodingStrategy = .base64
        enc.outputFormatting = [.sortedKeys]
        return enc
    }()

    private let decoder: JSONDecoder = {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        dec.dataDecodingStrategy = .base64
        return dec
    }()

    // MARK: - Helpers

    private func assertRoundTrip<T: Codable & Equatable>(
        _ value: T,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let data = try encoder.encode(value)
        let decoded = try decoder.decode(T.self, from: data)
        XCTAssertEqual(decoded, value, file: file, line: line)
    }

    // MARK: - VBGuestOS

    func testGuestOSCodable() throws {
        for os in VBGuestOS.allCases {
            try assertRoundTrip(os)
        }
    }

    func testGuestOSRawValues() {
        XCTAssertEqual(VBGuestOS.linux.rawValue, "linux")
        XCTAssertEqual(VBGuestOS.macOS.rawValue, "macOS")
        XCTAssertEqual(VBGuestOS.windows.rawValue, "windows")
    }

    // MARK: - VBVMState

    func testVMStateCodable() throws {
        for state in VBVMState.allCases {
            try assertRoundTrip(state)
        }
    }

    func testVMStateRawValues() {
        XCTAssertEqual(VBVMState.stopped.rawValue, "stopped")
        XCTAssertEqual(VBVMState.starting.rawValue, "starting")
        XCTAssertEqual(VBVMState.running.rawValue, "running")
        XCTAssertEqual(VBVMState.paused.rawValue, "paused")
        XCTAssertEqual(VBVMState.error.rawValue, "error")
    }

    // MARK: - VBDisplayResolution

    func testDisplayResolutionCodable() throws {
        let resolution = VBDisplayResolution(width: 2560, height: 1440)
        try assertRoundTrip(resolution)
    }

    // MARK: - VBVMStatus Minimal

    func testMinimalVMStatusRoundTrip() throws {
        let status = VBVMStatus(
            id: UUID(uuidString: "12345678-1234-1234-1234-123456789ABC")!,
            name: "Ubuntu Server",
            guestOS: .linux,
            state: .stopped,
            cpuCount: 2,
            memoryGB: 4,
            diskSizeGB: 32,
            createdAt: ISO8601DateFormatter().date(from: "2026-06-01T12:00:00Z")!
        )
        try assertRoundTrip(status)
    }

    // MARK: - VBVMStatus Full

    func testFullVMStatusRoundTrip() throws {
        let thumbnailBytes = Data([0xFF, 0xD8, 0xFF, 0xE0]) // Fake JPEG header
        let status = VBVMStatus(
            id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
            name: "macOS Sequoia",
            guestOS: .macOS,
            state: .running,
            cpuCount: 8,
            memoryGB: 16,
            diskSizeGB: 256,
            displayResolution: VBDisplayResolution(width: 3024, height: 1964),
            thumbnailData: thumbnailBytes,
            createdAt: ISO8601DateFormatter().date(from: "2026-01-01T00:00:00Z")!,
            lastStartedAt: ISO8601DateFormatter().date(from: "2026-03-28T08:30:00Z")!
        )
        try assertRoundTrip(status)
    }

    // MARK: - VBVMStatus JSON Structure

    func testVMStatusJSONContainsExpectedKeys() throws {
        let status = VBVMStatus(
            id: UUID(uuidString: "12345678-1234-1234-1234-123456789ABC")!,
            name: "Test VM",
            guestOS: .linux,
            state: .running,
            cpuCount: 4,
            memoryGB: 8,
            diskSizeGB: 64,
            createdAt: ISO8601DateFormatter().date(from: "2026-01-01T00:00:00Z")!
        )

        let data = try encoder.encode(status)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertNotNil(json["id"])
        XCTAssertEqual(json["name"] as? String, "Test VM")
        XCTAssertEqual(json["guestOS"] as? String, "linux")
        XCTAssertEqual(json["state"] as? String, "running")
        XCTAssertEqual(json["cpuCount"] as? Int, 4)
        XCTAssertEqual(json["memoryGB"] as? Int, 8)
        XCTAssertEqual(json["diskSizeGB"] as? Int, 64)
        XCTAssertNotNil(json["createdAt"])
    }

    // MARK: - VBVMStateChange

    func testVMStateChangeRoundTrip() throws {
        let change = VBVMStateChange(
            vmID: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
            previousState: .running,
            currentState: .paused,
            reason: "User-initiated pause",
            timestamp: ISO8601DateFormatter().date(from: "2026-03-15T09:00:00Z")!
        )
        try assertRoundTrip(change)
    }

    func testVMStateChangeWithoutReasonRoundTrip() throws {
        let change = VBVMStateChange(
            vmID: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
            previousState: .stopped,
            currentState: .starting,
            timestamp: ISO8601DateFormatter().date(from: "2026-03-15T09:00:00Z")!
        )
        try assertRoundTrip(change)
    }

    // MARK: - Identifiable Conformance

    func testVMStatusIdentifiable() {
        let id = UUID()
        let status = VBVMStatus(
            id: id,
            name: "Test",
            guestOS: .linux,
            state: .stopped,
            cpuCount: 1,
            memoryGB: 2,
            diskSizeGB: 10,
            createdAt: Date()
        )
        XCTAssertEqual(status.id, id)
    }
}
