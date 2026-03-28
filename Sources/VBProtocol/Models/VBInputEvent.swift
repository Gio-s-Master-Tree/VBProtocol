// VBInputEvent.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBMouseButton

/// Identifies which mouse button is involved in a click event.
public enum VBMouseButton: String, Codable, Sendable, CaseIterable {
    /// Primary (left) button.
    case left
    /// Secondary (right / control-click) button.
    case right
    /// Middle (scroll wheel click) button.
    case middle
}

// MARK: - VBModifiers

/// A bitmask of keyboard modifier keys held during an input event.
public struct VBModifiers: OptionSet, Codable, Sendable, Equatable, Hashable {
    /// The raw bitmask value.
    public let rawValue: UInt

    /// Creates a modifiers value from a raw bitmask.
    /// - Parameter rawValue: The bitmask.
    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    /// The Shift key.
    public static let shift   = VBModifiers(rawValue: 1 << 0)
    /// The Control key.
    public static let control = VBModifiers(rawValue: 1 << 1)
    /// The Option (Alt) key.
    public static let option  = VBModifiers(rawValue: 1 << 2)
    /// The Command key.
    public static let command = VBModifiers(rawValue: 1 << 3)
}

// MARK: - VBTouchPhase

/// Phase of a multi-touch sequence on iOS.
public enum VBTouchPhase: String, Codable, Sendable, CaseIterable {
    /// A finger touched the screen.
    case began
    /// A finger moved on the screen.
    case moved
    /// A finger lifted from the screen.
    case ended
    /// The touch was cancelled by the system.
    case cancelled
}

// MARK: - VBTouchPoint

/// A single touch contact point with position and force data.
public struct VBTouchPoint: Codable, Sendable, Equatable {
    /// A stable identifier for this finger across the touch sequence.
    public let id: Int
    /// Horizontal position (0.0–1.0, normalized to display width).
    public let x: Double
    /// Vertical position (0.0–1.0, normalized to display height).
    public let y: Double
    /// Force of the touch (0.0–1.0). Zero if the device does not report force.
    public let force: Double

    /// Creates a new touch point.
    /// - Parameters:
    ///   - id: Stable finger identifier.
    ///   - x: Normalized horizontal position.
    ///   - y: Normalized vertical position.
    ///   - force: Normalized force value.
    public init(id: Int, x: Double, y: Double, force: Double = 0.0) {
        self.id = id
        self.x = x
        self.y = y
        self.force = force
    }
}

// MARK: - VBTouchEvent

/// A multi-touch event containing one or more contact points.
public struct VBTouchEvent: Codable, Sendable, Equatable {
    /// The phase of this touch event.
    public let phase: VBTouchPhase
    /// All active touch points in this event.
    public let touches: [VBTouchPoint]

    /// Creates a new touch event.
    /// - Parameters:
    ///   - phase: The touch phase.
    ///   - touches: Active touch points.
    public init(phase: VBTouchPhase, touches: [VBTouchPoint]) {
        self.phase = phase
        self.touches = touches
    }
}

// MARK: - VBInputEvent

/// Represents a user input event to be forwarded to a virtual machine.
///
/// Input events cover mouse, keyboard, and iOS multi-touch interactions.
/// All coordinate values are normalized to the range 0.0–1.0 relative to
/// the VM display dimensions.
public enum VBInputEvent: Codable, Sendable, Equatable {
    /// Mouse cursor moved to the given position.
    case mouseMove(x: Double, y: Double)
    /// A mouse button was pressed.
    case mouseDown(button: VBMouseButton, x: Double, y: Double)
    /// A mouse button was released.
    case mouseUp(button: VBMouseButton, x: Double, y: Double)
    /// Mouse scroll wheel input.
    case mouseScroll(deltaX: Double, deltaY: Double)
    /// A key was pressed.
    case keyDown(keyCode: UInt16, characters: String?, modifiers: VBModifiers)
    /// A key was released.
    case keyUp(keyCode: UInt16, characters: String?, modifiers: VBModifiers)
    /// An iOS multi-touch event.
    case touch(VBTouchEvent)

    // MARK: - Codable

    private enum CodingKeys: String, CodingKey {
        case type
        case x, y, deltaX, deltaY
        case button
        case keyCode, characters, modifiers
        case touchEvent
    }

    private enum EventType: String, Codable {
        case mouseMove = "mouse_move"
        case mouseDown = "mouse_down"
        case mouseUp = "mouse_up"
        case mouseScroll = "mouse_scroll"
        case keyDown = "key_down"
        case keyUp = "key_up"
        case touch
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let eventType = try container.decode(EventType.self, forKey: .type)

        switch eventType {
        case .mouseMove:
            let x = try container.decode(Double.self, forKey: .x)
            let y = try container.decode(Double.self, forKey: .y)
            self = .mouseMove(x: x, y: y)

        case .mouseDown:
            let button = try container.decode(VBMouseButton.self, forKey: .button)
            let x = try container.decode(Double.self, forKey: .x)
            let y = try container.decode(Double.self, forKey: .y)
            self = .mouseDown(button: button, x: x, y: y)

        case .mouseUp:
            let button = try container.decode(VBMouseButton.self, forKey: .button)
            let x = try container.decode(Double.self, forKey: .x)
            let y = try container.decode(Double.self, forKey: .y)
            self = .mouseUp(button: button, x: x, y: y)

        case .mouseScroll:
            let dx = try container.decode(Double.self, forKey: .deltaX)
            let dy = try container.decode(Double.self, forKey: .deltaY)
            self = .mouseScroll(deltaX: dx, deltaY: dy)

        case .keyDown:
            let keyCode = try container.decode(UInt16.self, forKey: .keyCode)
            let characters = try container.decodeIfPresent(String.self, forKey: .characters)
            let modifiers = try container.decode(VBModifiers.self, forKey: .modifiers)
            self = .keyDown(keyCode: keyCode, characters: characters, modifiers: modifiers)

        case .keyUp:
            let keyCode = try container.decode(UInt16.self, forKey: .keyCode)
            let characters = try container.decodeIfPresent(String.self, forKey: .characters)
            let modifiers = try container.decode(VBModifiers.self, forKey: .modifiers)
            self = .keyUp(keyCode: keyCode, characters: characters, modifiers: modifiers)

        case .touch:
            let touchEvent = try container.decode(VBTouchEvent.self, forKey: .touchEvent)
            self = .touch(touchEvent)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .mouseMove(let x, let y):
            try container.encode(EventType.mouseMove, forKey: .type)
            try container.encode(x, forKey: .x)
            try container.encode(y, forKey: .y)

        case .mouseDown(let button, let x, let y):
            try container.encode(EventType.mouseDown, forKey: .type)
            try container.encode(button, forKey: .button)
            try container.encode(x, forKey: .x)
            try container.encode(y, forKey: .y)

        case .mouseUp(let button, let x, let y):
            try container.encode(EventType.mouseUp, forKey: .type)
            try container.encode(button, forKey: .button)
            try container.encode(x, forKey: .x)
            try container.encode(y, forKey: .y)

        case .mouseScroll(let deltaX, let deltaY):
            try container.encode(EventType.mouseScroll, forKey: .type)
            try container.encode(deltaX, forKey: .deltaX)
            try container.encode(deltaY, forKey: .deltaY)

        case .keyDown(let keyCode, let characters, let modifiers):
            try container.encode(EventType.keyDown, forKey: .type)
            try container.encode(keyCode, forKey: .keyCode)
            try container.encodeIfPresent(characters, forKey: .characters)
            try container.encode(modifiers, forKey: .modifiers)

        case .keyUp(let keyCode, let characters, let modifiers):
            try container.encode(EventType.keyUp, forKey: .type)
            try container.encode(keyCode, forKey: .keyCode)
            try container.encodeIfPresent(characters, forKey: .characters)
            try container.encode(modifiers, forKey: .modifiers)

        case .touch(let touchEvent):
            try container.encode(EventType.touch, forKey: .type)
            try container.encode(touchEvent, forKey: .touchEvent)
        }
    }
}
