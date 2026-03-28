// VBError.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBError

/// Comprehensive error type for the VirtualBench protocol layer.
///
/// `VBError` covers connection failures, authentication errors, VM management issues,
/// display pipeline problems, codec failures, and cloud provisioning errors. Every case
/// carries a human-readable description and conforms to `LocalizedError` for seamless
/// integration with Apple platform error-handling patterns.
public enum VBError: Error, Codable, Sendable, Equatable {

    // MARK: Connection

    /// The connection to the server could not be established.
    case connectionFailed(reason: String)

    /// The WebSocket connection was closed unexpectedly.
    case connectionLost(reason: String)

    /// A connection attempt timed out after the allowed duration.
    case connectionTimeout

    // MARK: Authentication

    /// The authentication credentials were rejected by the server.
    case authenticationFailed(reason: String)

    /// The current session has expired and must be re-authenticated.
    case sessionExpired

    /// The client lacks the required permission for the requested operation.
    case permissionDenied(permission: String)

    // MARK: VM Management

    /// The requested virtual machine was not found.
    case vmNotFound(id: UUID)

    /// A VM lifecycle operation failed.
    case vmOperationFailed(id: UUID, operation: String, reason: String)

    /// The provided VM configuration is invalid.
    case invalidConfiguration(reason: String)

    // MARK: Display

    /// The display stream could not be started or encountered an error.
    case displayError(reason: String)

    // MARK: Codec

    /// An encoding or decoding error occurred in the message pipeline.
    case codecError(reason: String)

    // MARK: Cloud

    /// A cloud provisioning or management operation failed.
    case cloudError(reason: String)

    // MARK: Server

    /// The server reported an internal error.
    case serverError(code: Int, message: String)

    // MARK: Generic

    /// An unknown or unclassified error.
    case unknown(message: String)
}

// MARK: - LocalizedError

extension VBError: LocalizedError {

    public var errorDescription: String? {
        switch self {
        case .connectionFailed(let reason):
            return "Connection failed: \(reason)"
        case .connectionLost(let reason):
            return "Connection lost: \(reason)"
        case .connectionTimeout:
            return "Connection timed out."
        case .authenticationFailed(let reason):
            return "Authentication failed: \(reason)"
        case .sessionExpired:
            return "Session has expired. Please re-authenticate."
        case .permissionDenied(let permission):
            return "Permission denied: \(permission)"
        case .vmNotFound(let id):
            return "Virtual machine not found: \(id)"
        case .vmOperationFailed(_, let operation, let reason):
            return "VM operation '\(operation)' failed: \(reason)"
        case .invalidConfiguration(let reason):
            return "Invalid configuration: \(reason)"
        case .displayError(let reason):
            return "Display error: \(reason)"
        case .codecError(let reason):
            return "Codec error: \(reason)"
        case .cloudError(let reason):
            return "Cloud error: \(reason)"
        case .serverError(let code, let message):
            return "Server error (\(code)): \(message)"
        case .unknown(let message):
            return "Unknown error: \(message)"
        }
    }
}
