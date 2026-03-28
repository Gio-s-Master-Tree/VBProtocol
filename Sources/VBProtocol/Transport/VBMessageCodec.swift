// VBMessageCodec.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBMessageCodec

/// Encodes and decodes ``VBMessage`` instances to and from JSON `Data`.
///
/// The codec uses a `"type"` discriminator field with snake_case values to
/// identify message variants on the wire. Date encoding uses ISO 8601 format
/// for cross-platform interoperability.
///
/// ## Usage
///
/// ```swift
/// let codec = VBMessageCodec()
/// let data = try codec.encode(.listVMs)
/// let message = try codec.decode(data)
/// ```
///
/// `VBMessageCodec` is `Sendable` and safe to use from any isolation context.
public struct VBMessageCodec: Sendable {

    /// The JSON encoder used for serialization.
    private let encoder: JSONEncoder

    /// The JSON decoder used for deserialization.
    private let decoder: JSONDecoder

    /// Creates a new message codec with standard VirtualBench encoding settings.
    public init() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.dataEncodingStrategy = .base64
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.dataDecodingStrategy = .base64
        self.decoder = decoder
    }

    /// Encodes a ``VBMessage`` to JSON `Data`.
    ///
    /// - Parameter message: The message to encode.
    /// - Returns: UTF-8 encoded JSON data.
    /// - Throws: ``VBError/codecError(reason:)`` if encoding fails.
    public func encode(_ message: VBMessage) throws -> Data {
        do {
            return try encoder.encode(message)
        } catch {
            throw VBError.codecError(reason: "Failed to encode message: \(error.localizedDescription)")
        }
    }

    /// Decodes a ``VBMessage`` from JSON `Data`.
    ///
    /// - Parameter data: UTF-8 encoded JSON data.
    /// - Returns: The decoded message.
    /// - Throws: ``VBError/codecError(reason:)`` if decoding fails.
    public func decode(_ data: Data) throws -> VBMessage {
        do {
            return try decoder.decode(VBMessage.self, from: data)
        } catch {
            throw VBError.codecError(reason: "Failed to decode message: \(error.localizedDescription)")
        }
    }

    /// Encodes a ``VBMessage`` to a UTF-8 JSON string.
    ///
    /// - Parameter message: The message to encode.
    /// - Returns: A JSON string representation.
    /// - Throws: ``VBError/codecError(reason:)`` if encoding fails.
    public func encodeToString(_ message: VBMessage) throws -> String {
        let data = try encode(message)
        guard let string = String(data: data, encoding: .utf8) else {
            throw VBError.codecError(reason: "Failed to convert encoded data to UTF-8 string")
        }
        return string
    }

    /// Decodes a ``VBMessage`` from a UTF-8 JSON string.
    ///
    /// - Parameter string: A JSON string.
    /// - Returns: The decoded message.
    /// - Throws: ``VBError/codecError(reason:)`` if decoding fails.
    public func decodeFromString(_ string: String) throws -> VBMessage {
        guard let data = string.data(using: .utf8) else {
            throw VBError.codecError(reason: "Failed to convert string to UTF-8 data")
        }
        return try decode(data)
    }
}
