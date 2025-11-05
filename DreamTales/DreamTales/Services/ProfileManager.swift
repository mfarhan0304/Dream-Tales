//
//  ProfileManager.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation
import Combine
import Supabase

class ProfileManager: ObservableObject {
    static let shared = ProfileManager()

    @Published var childProfiles: [ChildProfile] = []
    @Published var selectedProfile: ChildProfile?
    @Published var isLoading = false

    private let maxProfilesPerAccount = 2

    private init() {}

    var canAddProfile: Bool {
        childProfiles.count < maxProfilesPerAccount
    }

    func fetchProfiles() async throws {
        await MainActor.run {
            self.isLoading = true
        }

        defer {
            Task { @MainActor in
                self.isLoading = false
            }
        }

        do {
            let profiles: [ChildProfile] = try await SupabaseClient.shared.client
                .from("child_profiles")
                .select()
                .order("created_at", ascending: true)
                .execute()
                .value

            await MainActor.run {
                self.childProfiles = profiles
                if self.selectedProfile == nil && !profiles.isEmpty {
                    self.selectedProfile = profiles.first
                }
            }
        } catch {
            throw mapProfileError(error)
        }
    }

    func createProfile(_ profile: ChildProfile) async throws {
        guard canAddProfile else {
            throw ProfileError.maxProfilesReached
        }

        do {
            let created: ChildProfile = try await SupabaseClient.shared.client
                .from("child_profiles")
                .insert(profile)
                .single()
                .execute()
                .value

            await MainActor.run {
                self.childProfiles.append(created)
                if self.selectedProfile == nil {
                    self.selectedProfile = created
                }
            }
        } catch {
            throw mapProfileError(error)
        }
    }

    func updateProfile(_ profile: ChildProfile) async throws {
        do {
            let updated: ChildProfile = try await SupabaseClient.shared.client
                .from("child_profiles")
                .update(profile)
                .equals("id", value: profile.id.uuidString)
                .single()
                .execute()
                .value

            await MainActor.run {
                if let index = self.childProfiles.firstIndex(where: { $0.id == profile.id }) {
                    self.childProfiles[index] = updated
                    if self.selectedProfile?.id == profile.id {
                        self.selectedProfile = updated
                    }
                }
            }
        } catch {
            throw mapProfileError(error)
        }
    }

    func deleteProfile(_ profile: ChildProfile) async throws {
        do {
            try await SupabaseClient.shared.client
                .from("child_profiles")
                .delete()
                .equals("id", value: profile.id.uuidString)
                .execute()

            await MainActor.run {
                self.childProfiles.removeAll { $0.id == profile.id }
                if self.selectedProfile?.id == profile.id {
                    self.selectedProfile = self.childProfiles.first
                }
            }
        } catch {
            throw mapProfileError(error)
        }
    }

    // MARK: - Error Mapping

    private func mapProfileError(_ error: Error) -> ProfileError {
        let errorMessage = error.localizedDescription.lowercased()

        if errorMessage.contains("maximum") || errorMessage.contains("2 child profiles") {
            return .maxProfilesReached
        } else if errorMessage.contains("not found") {
            return .profileNotFound
        } else {
            return .invalidData
        }
    }

    func selectProfile(_ profile: ChildProfile) {
        selectedProfile = profile
    }
}

enum ProfileError: LocalizedError {
    case maxProfilesReached
    case profileNotFound
    case invalidData

    var errorDescription: String? {
        switch self {
        case .maxProfilesReached:
            return "You can only create up to 2 child profiles"
        case .profileNotFound:
            return "Profile not found"
        case .invalidData:
            return "Invalid profile data"
        }
    }
}
