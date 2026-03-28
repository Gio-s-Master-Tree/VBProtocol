// VBDisplayQuality.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBDisplayQuality

/// Represents the requested quality level for a VM display stream.
///
/// Use ``adaptive`` to allow the system to dynamically choose the best quality
/// based on current network conditions and device capabilities.
public enum VBDisplayQuality: String, Codable, Sendable, CaseIterable {

    /// Low quality — reduced resolution and bitrate for constrained connections.
    case low

    /// Medium quality — balanced resolution and bitrate.
    case medium

    /// High quality — full resolution and maximum bitrate.
    case high

    /// Adaptive quality — dynamically adjusts based on network conditions.
    case adaptive
}
