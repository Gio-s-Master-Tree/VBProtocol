// VBFrameCodec.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBFrameCodec

/// Binary codec for ``VBDisplayFrame`` serialization over WebSocket binary messages.
///
/// Display frames are transmitted as raw binary rather than JSON for performance.
/// The wire format is a fixed-size header followed by the compressed frame payload.
///
/// ## Wire Format (Big-Endian)
///
/// | Offset | Size   | Field         |
/// |--------|--------|---------------|
/// | 0      | 16     | VM UUID       |
/// | 16     | 8      | Timestamp     |
/// | 24     | 4      | Width         |
/// | 28     | 4      | Height        |
/// | 32     | 1      | Flags (bit 0 = isKeyFrame) |
/// | 33     | 4      | Payload size  |
/// | 37     | N      | Frame data    |
///
/// Total header size: 37 bytes.
public struct VBFrameCodec: Sendable {

    /// The fixed header size in bytes.
    public static let headerSize = 37

    /// Creates a new frame codec.
    public init() {}

    /// Encodes a ``VBDisplayFrame`` to binary `Data`.
    ///
    /// - Parameter frame: The display frame to encode.
    /// - Returns: Binary data suitable for WebSocket binary message transmission.
    /// - Throws: ``VBError/codecError(reason:)`` if encoding fails.
    public func encode(_ frame: VBDisplayFrame) throws -> Data {
        var data = Data(capacity: Self.headerSize + frame.frameData.count)

        // UUID (16 bytes, big-endian)
        let uuid = frame.vmID.uuid
        withUnsafeBytes(of: uuid) { data.append(contentsOf: $0) }

        // Timestamp (8 bytes, big-endian)
        var timestamp = frame.timestamp.bigEndian
        withUnsafeBytes(of: &timestamp) { data.append(contentsOf: $0) }

        // Width (4 bytes, big-endian)
        var width = UInt32(frame.width).bigEndian
        withUnsafeBytes(of: &width) { data.append(contentsOf: $0) }

        // Height (4 bytes, big-endian)
        var height = UInt32(frame.height).bigEndian
        withUnsafeBytes(of: &height) { data.append(contentsOf: $0) }

        // Flags (1 byte)
        let flags: UInt8 = frame.isKeyFrame ? 1 : 0
        data.append(flags)

        // Payload size (4 bytes, big-endian)
        var payloadSize = UInt32(frame.frameData.count).bigEndian
        withUnsafeBytes(of: &payloadSize) { data.append(contentsOf: $0) }

        // Frame data
        data.append(frame.frameData)

        return data
    }

    /// Decodes a ``VBDisplayFrame`` from binary `Data`.
    ///
    /// - Parameter data: Binary data received from a WebSocket binary message.
    /// - Returns: The decoded display frame.
    /// - Throws: ``VBError/codecError(reason:)`` if the data is malformed or truncated.
    public func decode(_ data: Data) throws -> VBDisplayFrame {
        guard data.count >= Self.headerSize else {
            throw VBError.codecError(
                reason: "Frame data too short: expected at least \(Self.headerSize) bytes, got \(data.count)"
            )
        }

        var offset = 0

        // UUID (16 bytes)
        let uuidBytes: uuid_t = data.withUnsafeBytes { buffer in
            buffer.load(fromByteOffset: offset, as: uuid_t.self)
        }
        let vmID = UUID(uuid: uuidBytes)
        offset += 16

        // Timestamp (8 bytes, big-endian)
        let rawTimestamp: UInt64 = data.withUnsafeBytes { buffer in
            buffer.load(fromByteOffset: offset, as: UInt64.self)
        }
        let timestamp = UInt64(bigEndian: rawTimestamp)
        offset += 8

        // Width (4 bytes, big-endian)
        let rawWidth: UInt32 = data.withUnsafeBytes { buffer in
            buffer.load(fromByteOffset: offset, as: UInt32.self)
        }
        let width = Int(UInt32(bigEndian: rawWidth))
        offset += 4

        // Height (4 bytes, big-endian)
        let rawHeight: UInt32 = data.withUnsafeBytes { buffer in
            buffer.load(fromByteOffset: offset, as: UInt32.self)
        }
        let height = Int(UInt32(bigEndian: rawHeight))
        offset += 4

        // Flags (1 byte)
        let flags = data[data.startIndex + offset]
        let isKeyFrame = (flags & 0x01) != 0
        offset += 1

        // Payload size (4 bytes, big-endian)
        let rawPayloadSize: UInt32 = data.withUnsafeBytes { buffer in
            buffer.load(fromByteOffset: offset, as: UInt32.self)
        }
        let payloadSize = Int(UInt32(bigEndian: rawPayloadSize))
        offset += 4

        guard data.count >= offset + payloadSize else {
            throw VBError.codecError(
                reason: "Frame data truncated: expected \(offset + payloadSize) bytes, got \(data.count)"
            )
        }

        let frameData = data.subdata(in: (data.startIndex + offset)..<(data.startIndex + offset + payloadSize))

        return VBDisplayFrame(
            vmID: vmID,
            timestamp: timestamp,
            frameData: frameData,
            isKeyFrame: isKeyFrame,
            width: width,
            height: height
        )
    }
}
