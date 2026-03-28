// VBInputEventCodableTests.swift
// VBProtocolTests
//
// Copyright © 2026 VirtualBench. All rights reserved.

import XCTest
@testable import VBProtocol

/// Tests ``VBInputEvent`` Codable conformance for all event types.
final class VBInputEventCodableTests: XCTestCase {

    private let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys]
        return enc
    }()

    private let decoder = JSONDecoder()

    // MARK: - Helpers

    private func assertRoundTrip(
        _ event: VBInputEvent,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let data = try encoder.encode(event)
        let decoded = try decoder.decode(VBInputEvent.self, from: data)
        XCTAssertEqual(decoded, event, file: file, line: line)
    }

    private func assertTypeDiscriminator(
        _ event: VBInputEvent,
        expected: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let data = try encoder.encode(event)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(json["type"] as? String, expected, file: file, line: line)
    }

    // MARK: - Mouse Events

    func testMouseMoveRoundTrip() throws {
        let event = VBInputEvent.mouseMove(x: 0.5, y: 0.75)
        try assertRoundTrip(event)
        try assertTypeDiscriminator(event, expected: "mouse_move")
    }

    func testMouseDownRoundTrip() throws {
        let event = VBInputEvent.mouseDown(button: .left, x: 0.1, y: 0.2)
        try assertRoundTrip(event)
        try assertTypeDiscriminator(event, expected: "mouse_down")
    }

    func testMouseDownRightButtonRoundTrip() throws {
        let event = VBInputEvent.mouseDown(button: .right, x: 0.9, y: 0.8)
        try assertRoundTrip(event)
    }

    func testMouseDownMiddleButtonRoundTrip() throws {
        let event = VBInputEvent.mouseDown(button: .middle, x: 0.5, y: 0.5)
        try assertRoundTrip(event)
    }

    func testMouseUpRoundTrip() throws {
        let event = VBInputEvent.mouseUp(button: .right, x: 0.3, y: 0.4)
        try assertRoundTrip(event)
        try assertTypeDiscriminator(event, expected: "mouse_up")
    }

    func testMouseScrollRoundTrip() throws {
        let event = VBInputEvent.mouseScroll(deltaX: 1.5, deltaY: -3.0)
        try assertRoundTrip(event)
        try assertTypeDiscriminator(event, expected: "mouse_scroll")
    }

    // MARK: - Keyboard Events

    func testKeyDownRoundTrip() throws {
        let event = VBInputEvent.keyDown(
            keyCode: 0x00,
            characters: "a",
            modifiers: []
        )
        try assertRoundTrip(event)
        try assertTypeDiscriminator(event, expected: "key_down")
    }

    func testKeyDownWithModifiersRoundTrip() throws {
        let event = VBInputEvent.keyDown(
            keyCode: 0x08,
            characters: "c",
            modifiers: [.command]
        )
        try assertRoundTrip(event)
    }

    func testKeyDownWithMultipleModifiersRoundTrip() throws {
        let event = VBInputEvent.keyDown(
            keyCode: 0x00,
            characters: "A",
            modifiers: [.shift, .command, .option]
        )
        try assertRoundTrip(event)
    }

    func testKeyDownWithNilCharactersRoundTrip() throws {
        let event = VBInputEvent.keyDown(
            keyCode: 0x7E, // Up arrow
            characters: nil,
            modifiers: []
        )
        try assertRoundTrip(event)
    }

    func testKeyUpRoundTrip() throws {
        let event = VBInputEvent.keyUp(
            keyCode: 0x00,
            characters: "a",
            modifiers: [.shift]
        )
        try assertRoundTrip(event)
        try assertTypeDiscriminator(event, expected: "key_up")
    }

    // MARK: - Touch Events

    func testTouchBeganRoundTrip() throws {
        let event = VBInputEvent.touch(
            VBTouchEvent(
                phase: .began,
                touches: [
                    VBTouchPoint(id: 0, x: 0.5, y: 0.5, force: 1.0)
                ]
            )
        )
        try assertRoundTrip(event)
        try assertTypeDiscriminator(event, expected: "touch")
    }

    func testTouchMovedMultiTouchRoundTrip() throws {
        let event = VBInputEvent.touch(
            VBTouchEvent(
                phase: .moved,
                touches: [
                    VBTouchPoint(id: 0, x: 0.3, y: 0.3, force: 0.5),
                    VBTouchPoint(id: 1, x: 0.7, y: 0.7, force: 0.8),
                    VBTouchPoint(id: 2, x: 0.5, y: 0.1, force: 0.3)
                ]
            )
        )
        try assertRoundTrip(event)
    }

    func testTouchEndedRoundTrip() throws {
        let event = VBInputEvent.touch(
            VBTouchEvent(
                phase: .ended,
                touches: [
                    VBTouchPoint(id: 0, x: 0.5, y: 0.5, force: 0.0)
                ]
            )
        )
        try assertRoundTrip(event)
    }

    func testTouchCancelledRoundTrip() throws {
        let event = VBInputEvent.touch(
            VBTouchEvent(
                phase: .cancelled,
                touches: [
                    VBTouchPoint(id: 0, x: 0.5, y: 0.5, force: 0.0)
                ]
            )
        )
        try assertRoundTrip(event)
    }

    // MARK: - VBModifiers

    func testModifiersOptionSet() {
        let mods: VBModifiers = [.shift, .command]
        XCTAssertTrue(mods.contains(.shift))
        XCTAssertTrue(mods.contains(.command))
        XCTAssertFalse(mods.contains(.control))
        XCTAssertFalse(mods.contains(.option))
    }

    func testModifiersRawValue() {
        XCTAssertEqual(VBModifiers.shift.rawValue, 1)
        XCTAssertEqual(VBModifiers.control.rawValue, 2)
        XCTAssertEqual(VBModifiers.option.rawValue, 4)
        XCTAssertEqual(VBModifiers.command.rawValue, 8)
    }

    func testEmptyModifiersRoundTrip() throws {
        let event = VBInputEvent.keyDown(
            keyCode: 0x31,
            characters: " ",
            modifiers: VBModifiers(rawValue: 0)
        )
        try assertRoundTrip(event)
    }

    // MARK: - VBMouseButton

    func testAllMouseButtonsCodable() throws {
        for button in VBMouseButton.allCases {
            let data = try encoder.encode(button)
            let decoded = try decoder.decode(VBMouseButton.self, from: data)
            XCTAssertEqual(decoded, button)
        }
    }

    // MARK: - VBTouchPhase

    func testAllTouchPhasesCodable() throws {
        for phase in VBTouchPhase.allCases {
            let data = try encoder.encode(phase)
            let decoded = try decoder.decode(VBTouchPhase.self, from: data)
            XCTAssertEqual(decoded, phase)
        }
    }
}
