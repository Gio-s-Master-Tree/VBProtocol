// VBDisplayFrame.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBDisplayFrame

/// A single display frame from a virtual machine's video output.
///
/// Frames carry compressed video data (H.264 or HEVC NAL units) along with
/// timing metadata used by the display pipeline. Key frames are self-contained
/// and can be decoded independently; inter-frames depend on the preceding key frame.
///
/// `VBDisplayFrame` is transmitted as binary data over the WebSocket connection
/// rather than JSON, using the ``VBFrameCodec`` for serialization.
public struct VBDisplayFrame: Sendable, Equatable {
    /// The unique identifier of the VM producing this frame.
    public let vmID: UUID
    /// Monotonic timestamp in nanoseconds, relative to stream start.
    public let timestamp: UInt64
    /// Compressed frame data (H.264/HEVC NAL units).
    public let frameData: Data
    /// Whether this frame is a key frame (IDR/I-frame).
    public let isKeyFrame: Bool
    /// The width of the frame in pixels.
    public let width: Int
    /// The height of the frame in pixels.
    public let height: Int

    /// Creates a new display frame.
    /// - Parameters:
    ///   - vmID: VM identifier.
    ///   - timestamp: Monotonic timestamp in nanoseconds.
    ///   - frameData: Compressed video data.
    ///   - isKeyFrame: Whether this is a key frame.
    ///   - width: Frame width in pixels.
    ///   - height: Frame height in pixels.
    public init(
        vmID: UUID,
        timestamp: UInt64,
        frameData: Data,
        isKeyFrame: Bool,
        width: Int,
        height: Int
    ) {
        self.vmID = vmID
        self.timestamp = timestamp
        self.frameData = frameData
        self.isKeyFrame = isKeyFrame
        self.width = width
        self.height = height
    }
}
