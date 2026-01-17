//
//  AuthService.swift
//  SparrowExpenses
//
//  Authentication service for login, logout, and session management
//

import Foundation

actor AuthService {
    static let shared = AuthService()

    private let client = APIClient.shared

    private init() {}

    // MARK: - Public Methods

    /// Login with email and password
    func login(email: String, password: String) async throws -> LoginResponse {
        let request = LoginRequest(email: email, password: password)
        let response: LoginResponse = try await client.request(
            endpoint: "/auth/login",
            method: .POST,
            body: request
        )

        // Store token and update auth state
        if let token = response.token {
            print("🔐 Login successful - Token received: \(String(token.prefix(10)))...")
            await MainActor.run {
                AuthManager.shared.setSession(
                    user: response.user,
                    folio: nil,
                    token: token
                )
                print("🔐 Token stored in AuthManager: \(AuthManager.shared.token != nil)")
            }
        } else {
            print("⚠️ Login response has no token!")
        }

        return response
    }

    /// Get current user and session info
    func me() async throws -> MeResponse {
        let response: MeResponse = try await client.request(
            endpoint: "/auth/me",
            method: .GET
        )

        // Update auth state with current user
        await MainActor.run {
            AuthManager.shared.updateUser(response.user)
            AuthManager.shared.updateFolio(response.activeFolio)
        }

        return response
    }

    /// Logout and clear session
    func logout() async throws {
        do {
            try await client.requestVoid(
                endpoint: "/auth/logout",
                method: .POST
            )
        } catch {
            // Even if logout fails on server, clear local session
            print("Logout request failed: \(error)")
        }

        // Clear local session
        await MainActor.run {
            AuthManager.shared.clearSession()
        }
    }

    /// Check if initial setup is required
    func checkSetup() async throws -> Bool {
        struct SetupResponse: Codable {
            let setupRequired: Bool
        }

        let response: SetupResponse = try await client.request(
            endpoint: "/auth/setup",
            method: .GET
        )

        return response.setupRequired
    }

    /// Initial owner setup (first user)
    func setup(email: String, password: String, name: String?) async throws -> LoginResponse {
        struct SetupRequest: Codable {
            let email: String
            let password: String
            let name: String?
        }

        let request = SetupRequest(email: email, password: password, name: name)
        let response: LoginResponse = try await client.request(
            endpoint: "/auth/setup",
            method: .POST,
            body: request
        )

        // Store token and update auth state
        if let token = response.token {
            await MainActor.run {
                AuthManager.shared.setSession(
                    user: response.user,
                    folio: nil,
                    token: token
                )
            }
        }

        return response
    }

    /// Validate current session is still active
    func validateSession() async -> Bool {
        do {
            _ = try await me()
            return true
        } catch {
            return false
        }
    }
}
