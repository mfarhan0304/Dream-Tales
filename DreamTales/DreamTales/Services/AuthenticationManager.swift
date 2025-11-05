//
//  AuthenticationManager.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation
import Combine
import Supabase

class AuthenticationManager: ObservableObject {
    static let shared = AuthenticationManager()

    @Published var isAuthenticated = false
    @Published var currentUserId: UUID?
    @Published var userEmail: String?

    private init() {
        // Check for existing session on init
        checkAuthenticationStatus()
    }

    func checkAuthenticationStatus() {
        Task {
            do {
                // Check if there's an active session
                let session = try await SupabaseClient.shared.auth.session

                await MainActor.run {
                    self.isAuthenticated = true
                    self.currentUserId = UUID(uuidString: session.user.id.uuidString)
                    self.userEmail = session.user.email
                }
            } catch {
                // No active session
                await MainActor.run {
                    self.isAuthenticated = false
                    self.currentUserId = nil
                    self.userEmail = nil
                }
            }
        }
    }

    func signUp(email: String, password: String) async throws {
        do {
            let response = try await SupabaseClient.shared.auth.signUp(
                email: email,
                password: password
            )

            guard let session = response.session else {
                throw AuthError.invalidCredentials
            }

            await MainActor.run {
                self.isAuthenticated = true
                self.currentUserId = UUID(uuidString: session.user.id.uuidString)
                self.userEmail = session.user.email
            }
        } catch {
            throw mapAuthError(error)
        }
    }

    func signIn(email: String, password: String) async throws {
        do {
            let session = try await SupabaseClient.shared.auth.signIn(
                email: email,
                password: password
            )

            await MainActor.run {
                self.isAuthenticated = true
                self.currentUserId = UUID(uuidString: session.user.id.uuidString)
                self.userEmail = session.user.email
            }
        } catch {
            throw mapAuthError(error)
        }
    }

    func signOut() async throws {
        do {
            try await SupabaseClient.shared.auth.signOut()

            await MainActor.run {
                self.isAuthenticated = false
                self.currentUserId = nil
                self.userEmail = nil
            }
        } catch {
            throw mapAuthError(error)
        }
    }

    func resetPassword(email: String) async throws {
        do {
            try await SupabaseClient.shared.auth.resetPasswordForEmail(email)
        } catch {
            throw mapAuthError(error)
        }
    }

    // MARK: - Error Mapping

    private func mapAuthError(_ error: Error) -> AuthError {
        // Map Supabase errors to app-specific errors
        let errorMessage = error.localizedDescription.lowercased()

        if errorMessage.contains("invalid") || errorMessage.contains("wrong") || errorMessage.contains("incorrect") {
            return .invalidCredentials
        } else if errorMessage.contains("network") || errorMessage.contains("connection") {
            return .networkError
        } else {
            return .unknown
        }
    }
}

enum AuthError: LocalizedError {
    case notImplemented
    case invalidCredentials
    case networkError
    case unknown

    var errorDescription: String? {
        switch self {
        case .notImplemented:
            return "This feature is not yet implemented"
        case .invalidCredentials:
            return "Invalid email or password"
        case .networkError:
            return "Network error. Please check your connection."
        case .unknown:
            return "An unknown error occurred"
        }
    }
}
