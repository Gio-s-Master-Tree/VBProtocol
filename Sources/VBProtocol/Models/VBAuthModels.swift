// VBAuthModels.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBClientPlatform

/// The platform from which the client is connecting.
public enum VBClientPlatform: String, Codable, Sendable, CaseIterable {
    /// An iOS (iPhone / iPad) client.
    case iOS
    /// A macOS desktop client.
    case macOS
}

// MARK: - VBAuthMethod

/// Supported authentication methods for the handshake.
public enum VBAuthMethod: String, Codable, Sendable, CaseIterable {
    /// PIN-based authentication.
    case pin
    /// QR-code-based authentication.
    case qrCode
}

// MARK: - VBPermission

/// Granular permissions granted within an authenticated session.
public enum VBPermission: String, Codable, Sendable, CaseIterable {
    /// Permission to view VM status and metadata.
    case viewVMs
    /// Permission to start, stop, pause, and resume VMs.
    case controlVMs
    /// Permission to create new VMs.
    case createVMs
    /// Permission to delete VMs.
    case deleteVMs
    /// Full administrative access.
    case admin
}

// MARK: - VBHello

/// Initial handshake message sent by the client to identify itself.
public struct VBHello: Codable, Sendable, Equatable {
    /// The display name of the connecting client application.
    public let clientName: String
    /// The semantic version of the client application.
    public let clientVersion: String
    /// The platform the client is running on.
    public let clientPlatform: VBClientPlatform
    /// The protocol version supported by this client.
    public let protocolVersion: Int

    /// Creates a new hello message.
    /// - Parameters:
    ///   - clientName: Client application name.
    ///   - clientVersion: Client version string.
    ///   - clientPlatform: Platform identifier.
    ///   - protocolVersion: Protocol version (default 1).
    public init(
        clientName: String,
        clientVersion: String,
        clientPlatform: VBClientPlatform,
        protocolVersion: Int = 1
    ) {
        self.clientName = clientName
        self.clientVersion = clientVersion
        self.clientPlatform = clientPlatform
        self.protocolVersion = protocolVersion
    }
}

// MARK: - VBAuthChallenge

/// Authentication challenge sent by the server containing a random nonce.
public struct VBAuthChallenge: Codable, Sendable, Equatable {
    /// A random nonce the client must sign.
    public let nonce: Data
    /// The display name of the server.
    public let serverName: String
    /// The authentication methods supported by this server.
    public let supportedMethods: [VBAuthMethod]

    /// Creates a new authentication challenge.
    /// - Parameters:
    ///   - nonce: Random nonce bytes.
    ///   - serverName: Server display name.
    ///   - supportedMethods: Supported auth methods.
    public init(
        nonce: Data,
        serverName: String,
        supportedMethods: [VBAuthMethod]
    ) {
        self.nonce = nonce
        self.serverName = serverName
        self.supportedMethods = supportedMethods
    }
}

// MARK: - VBAuthResponse

/// Client response to an authentication challenge, containing an HMAC signature.
public struct VBAuthResponse: Codable, Sendable, Equatable {
    /// The authentication method used.
    public let method: VBAuthMethod
    /// The HMAC signature computed over the server's nonce.
    public let signature: Data
    /// The client's public key for this session.
    public let clientPublicKey: Data

    /// Creates a new authentication response.
    /// - Parameters:
    ///   - method: The authentication method chosen.
    ///   - signature: HMAC signature of the nonce.
    ///   - clientPublicKey: Client public key.
    public init(method: VBAuthMethod, signature: Data, clientPublicKey: Data) {
        self.method = method
        self.signature = signature
        self.clientPublicKey = clientPublicKey
    }
}

// MARK: - VBSession

/// An authenticated session granted by the server after successful authentication.
public struct VBSession: Codable, Sendable, Equatable {
    /// A unique identifier for this session.
    public let sessionID: UUID
    /// The timestamp at which this session expires.
    public let expiresAt: Date
    /// The set of permissions granted for this session.
    public let permissions: [VBPermission]

    /// Creates a new session.
    /// - Parameters:
    ///   - sessionID: Unique session identifier.
    ///   - expiresAt: Expiration timestamp.
    ///   - permissions: Granted permissions.
    public init(
        sessionID: UUID = UUID(),
        expiresAt: Date,
        permissions: [VBPermission]
    ) {
        self.sessionID = sessionID
        self.expiresAt = expiresAt
        self.permissions = permissions
    }
}
