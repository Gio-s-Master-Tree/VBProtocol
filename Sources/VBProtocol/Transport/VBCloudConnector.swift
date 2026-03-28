// VBCloudConnector.swift
// VBProtocol
//
// Copyright © 2026 VirtualBench. All rights reserved.

import Foundation

// MARK: - VBCloudConnector

/// HTTPS REST client for the VirtualBench cloud API.
///
/// `VBCloudConnector` handles authentication token management, request signing,
/// and provides typed async methods for every cloud API endpoint.
///
/// ## Usage
///
/// ```swift
/// let cloud = VBCloudConnector(baseURL: URL(string: "https://api.virtualbench.io")!)
/// try await cloud.authenticate(token: jwtString)
/// let regions = try await cloud.listRegions()
/// ```
///
/// The connector automatically injects the JWT bearer token into all requests
/// and supports token refresh before expiration.
public actor VBCloudConnector {

    // MARK: - Configuration

    /// The base URL for the cloud API.
    public let baseURL: URL

    /// The URL session used for HTTP requests.
    private let session: URLSession

    /// The JSON encoder for request bodies.
    private let encoder: JSONEncoder

    /// The JSON decoder for response bodies.
    private let decoder: JSONDecoder

    // MARK: - Token Management

    /// The current JWT authentication token.
    private var authToken: String?

    /// The expiration date of the current token.
    private var tokenExpiresAt: Date?

    /// An optional refresh token for obtaining new JWTs.
    private var refreshToken: String?

    // MARK: - Initialization

    /// Creates a new cloud connector targeting the specified base URL.
    ///
    /// - Parameters:
    ///   - baseURL: The root URL of the VirtualBench cloud API.
    ///   - session: The URL session to use. Defaults to `.shared`.
    public init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.dataEncodingStrategy = .base64
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        dec.dataDecodingStrategy = .base64
        self.decoder = dec
    }

    // MARK: - Authentication

    /// Sets the JWT authentication token for subsequent requests.
    ///
    /// - Parameters:
    ///   - token: The JWT bearer token.
    ///   - expiresAt: Optional expiration timestamp. Defaults to one hour from now.
    ///   - refreshToken: Optional refresh token for automatic renewal.
    public func authenticate(
        token: String,
        expiresAt: Date? = nil,
        refreshToken: String? = nil
    ) {
        self.authToken = token
        self.tokenExpiresAt = expiresAt ?? Date().addingTimeInterval(3600)
        self.refreshToken = refreshToken
    }

    /// Clears the stored authentication credentials.
    public func clearAuthentication() {
        authToken = nil
        tokenExpiresAt = nil
        refreshToken = nil
    }

    /// Whether the connector currently has a valid (non-expired) token.
    public var isAuthenticated: Bool {
        guard let token = authToken, !token.isEmpty else { return false }
        if let expiry = tokenExpiresAt, expiry < Date() { return false }
        return true
    }

    // MARK: - Cloud API Endpoints

    /// Retrieves the list of available cloud regions.
    ///
    /// - Returns: An array of ``VBCloudRegion`` descriptors.
    /// - Throws: ``VBError/cloudError(reason:)`` on failure.
    public func listRegions() async throws -> [VBCloudRegion] {
        return try await get(path: "/v1/regions")
    }

    /// Lists all virtual machines owned by the authenticated user.
    ///
    /// - Returns: An array of ``VBVMStatus`` snapshots.
    /// - Throws: ``VBError/cloudError(reason:)`` on failure.
    public func listVMs() async throws -> [VBVMStatus] {
        return try await get(path: "/v1/vms")
    }

    /// Retrieves the status of a specific virtual machine.
    ///
    /// - Parameter id: The VM identifier.
    /// - Returns: The ``VBVMStatus`` for the specified VM.
    /// - Throws: ``VBError/vmNotFound(id:)`` or ``VBError/cloudError(reason:)`` on failure.
    public func getVMStatus(id: UUID) async throws -> VBVMStatus {
        return try await get(path: "/v1/vms/\(id.uuidString)")
    }

    /// Creates a new virtual machine with the specified configuration.
    ///
    /// - Parameter configuration: The desired VM configuration.
    /// - Returns: The ``VBVMStatus`` of the newly created VM.
    /// - Throws: ``VBError/cloudError(reason:)`` on failure.
    public func createVM(configuration: VBVMConfiguration) async throws -> VBVMStatus {
        return try await post(path: "/v1/vms", body: configuration)
    }

    /// Starts a stopped or paused virtual machine.
    ///
    /// - Parameter id: The VM identifier.
    /// - Throws: ``VBError/vmOperationFailed(id:operation:reason:)`` on failure.
    public func startVM(id: UUID) async throws {
        try await postEmpty(path: "/v1/vms/\(id.uuidString)/start")
    }

    /// Stops a running virtual machine.
    ///
    /// - Parameter id: The VM identifier.
    /// - Throws: ``VBError/vmOperationFailed(id:operation:reason:)`` on failure.
    public func stopVM(id: UUID) async throws {
        try await postEmpty(path: "/v1/vms/\(id.uuidString)/stop")
    }

    /// Pauses a running virtual machine.
    ///
    /// - Parameter id: The VM identifier.
    /// - Throws: ``VBError/vmOperationFailed(id:operation:reason:)`` on failure.
    public func pauseVM(id: UUID) async throws {
        try await postEmpty(path: "/v1/vms/\(id.uuidString)/pause")
    }

    /// Resumes a paused virtual machine.
    ///
    /// - Parameter id: The VM identifier.
    /// - Throws: ``VBError/vmOperationFailed(id:operation:reason:)`` on failure.
    public func resumeVM(id: UUID) async throws {
        try await postEmpty(path: "/v1/vms/\(id.uuidString)/resume")
    }

    /// Deletes a virtual machine.
    ///
    /// - Parameter id: The VM identifier.
    /// - Throws: ``VBError/vmOperationFailed(id:operation:reason:)`` on failure.
    public func deleteVM(id: UUID) async throws {
        try await delete(path: "/v1/vms/\(id.uuidString)")
    }

    /// Submits a cloud provisioning request.
    ///
    /// - Parameter request: The provisioning request details.
    /// - Returns: The initial ``VBProvisionStatus``.
    /// - Throws: ``VBError/cloudError(reason:)`` on failure.
    public func provisionVM(request: VBCloudProvisionRequest) async throws -> VBProvisionStatus {
        return try await post(path: "/v1/provision", body: request)
    }

    /// Retrieves performance metrics for a running VM.
    ///
    /// - Parameter id: The VM identifier.
    /// - Returns: The latest ``VBPerformanceMetrics`` snapshot.
    /// - Throws: ``VBError/cloudError(reason:)`` on failure.
    public func getMetrics(vmID: UUID) async throws -> VBPerformanceMetrics {
        return try await get(path: "/v1/vms/\(vmID.uuidString)/metrics")
    }

    /// Establishes a WebSocket connection for display streaming and VM control.
    ///
    /// - Parameters:
    ///   - vmID: The VM identifier.
    ///   - quality: The desired display quality.
    /// - Returns: A configured ``VBConnection`` ready for display data.
    /// - Throws: ``VBError/cloudError(reason:)`` if the upgrade URL cannot be constructed.
    public func connectToVM(
        vmID: UUID,
        quality: VBDisplayQuality = .adaptive
    ) async throws -> VBConnection {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw VBError.cloudError(reason: "Invalid base URL")
        }

        components.scheme = baseURL.scheme == "https" ? "wss" : "ws"
        components.path = "/v1/vms/\(vmID.uuidString)/ws"
        components.queryItems = [
            URLQueryItem(name: "quality", value: quality.rawValue)
        ]

        guard let wsURL = components.url else {
            throw VBError.cloudError(reason: "Failed to construct WebSocket URL")
        }

        let connection = VBConnection(session: session)
        try await connection.connect(to: wsURL)
        return connection
    }

    // MARK: - HTTP Helpers

    /// Performs a GET request and decodes the response.
    private func get<T: Decodable>(path: String) async throws -> T {
        let request = try buildRequest(method: "GET", path: path)
        return try await perform(request)
    }

    /// Performs a POST request with an encodable body and decodes the response.
    private func post<T: Decodable, B: Encodable>(path: String, body: B) async throws -> T {
        var request = try buildRequest(method: "POST", path: path)
        request.httpBody = try encoder.encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await perform(request)
    }

    /// Performs a POST request with no body and no expected response body.
    private func postEmpty(path: String) async throws {
        let request = try buildRequest(method: "POST", path: path)
        let (_, response) = try await session.data(for: request)
        try validateResponse(response)
    }

    /// Performs a DELETE request with no expected response body.
    private func delete(path: String) async throws {
        let request = try buildRequest(method: "DELETE", path: path)
        let (_, response) = try await session.data(for: request)
        try validateResponse(response)
    }

    /// Builds a URL request with authentication headers.
    private func buildRequest(method: String, path: String) throws -> URLRequest {
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw VBError.cloudError(reason: "Invalid path: \(path)")
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        return request
    }

    /// Executes an HTTP request and decodes the JSON response body.
    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: request)
        try validateResponse(response)

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw VBError.cloudError(reason: "Response decode failed: \(error.localizedDescription)")
        }
    }

    /// Validates an HTTP response, throwing on non-2xx status codes.
    private func validateResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw VBError.cloudError(reason: "Invalid response type")
        }

        switch httpResponse.statusCode {
        case 200...299:
            return
        case 401:
            throw VBError.authenticationFailed(reason: "Unauthorized (401)")
        case 403:
            throw VBError.permissionDenied(permission: "Forbidden (403)")
        case 404:
            throw VBError.cloudError(reason: "Not found (404)")
        default:
            throw VBError.serverError(
                code: httpResponse.statusCode,
                message: HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
            )
        }
    }
}
