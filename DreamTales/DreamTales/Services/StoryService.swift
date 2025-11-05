//
//  StoryService.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation
import Combine
import Supabase

class StoryService: ObservableObject {
    static let shared = StoryService()

    @Published var stories: [Story] = []
    @Published var isLoading = false
    @Published var quotaStatus: QuotaStatus?

    private init() {}

    // MARK: - Story Generation

    func generateStory(request: StoryGenerationRequest) async throws -> StoryGenerationResponse {
        await MainActor.run {
            self.isLoading = true
        }

        defer {
            Task { @MainActor in
                self.isLoading = false
            }
        }

        do {
            // Call the generate-story edge function
            let response: StoryGenerationResponse = try await SupabaseClient.shared.functions
                .invoke(
                    "generate-story",
                    options: FunctionInvokeOptions(
                        body: request
                    )
                )

            return response
        } catch {
            throw mapStoryError(error)
        }
    }

    func regenerateStory(request: StoryGenerationRequest) async throws -> StoryGenerationResponse {
        // Check quota before regenerating
        try await checkQuota()
        return try await generateStory(request: request)
    }

    func acceptStory(_ response: StoryGenerationResponse, for profileId: UUID) async throws -> Story {
        guard let userId = AuthenticationManager.shared.currentUserId else {
            throw StoryError.networkError
        }

        do {
            // Create story object
            let story = Story(
                id: UUID(),
                userId: userId,
                profileId: profileId,
                title: response.title,
                content: response.content,
                synopsis: response.synopsis,
                thumbnailUrl: response.thumbnailUrl,
                genres: response.genres,
                feedbackRating: nil,
                createdAt: Date()
            )

            // Insert into database
            let created: Story = try await SupabaseClient.shared.client
                .from("stories")
                .insert(story)
                .single()
                .execute()
                .value

            // Increment accepted count
            try await SupabaseClient.shared.client
                .rpc("increment_accepted_count", params: [
                    "p_user_id": userId.uuidString,
                    "p_profile_id": profileId.uuidString
                ])
                .execute()

            await MainActor.run {
                self.stories.insert(created, at: 0)
            }

            return created
        } catch {
            throw mapStoryError(error)
        }
    }

    // MARK: - Story Management

    func fetchStories(for profileId: UUID? = nil) async throws {
        await MainActor.run {
            self.isLoading = true
        }

        defer {
            Task { @MainActor in
                self.isLoading = false
            }
        }

        do {
            let fetchedStories: [Story]

            if let profileId = profileId {
                fetchedStories = try await SupabaseClient.shared.client
                    .from("stories")
                    .select()
                    .equals("profile_id", value: profileId.uuidString)
                    .order("created_at", ascending: false)
                    .execute()
                    .value
            } else {
                fetchedStories = try await SupabaseClient.shared.client
                    .from("stories")
                    .select()
                    .order("created_at", ascending: false)
                    .execute()
                    .value
            }

            await MainActor.run {
                self.stories = fetchedStories
            }
        } catch {
            throw mapStoryError(error)
        }
    }

    func rateStory(_ story: Story, rating: Int) async throws {
        guard (1...5).contains(rating) else {
            throw StoryError.invalidRating
        }

        do {
            var updatedStory = story
            updatedStory.feedbackRating = rating

            let _: Story = try await SupabaseClient.shared.client
                .from("stories")
                .update(["feedback_rating": rating])
                .equals("id", value: story.id.uuidString)
                .single()
                .execute()
                .value

            await MainActor.run {
                if let index = self.stories.firstIndex(where: { $0.id == story.id }) {
                    self.stories[index].feedbackRating = rating
                }
            }
        } catch {
            throw mapStoryError(error)
        }
    }

    func deleteStory(_ story: Story) async throws {
        do {
            try await SupabaseClient.shared.client
                .from("stories")
                .delete()
                .equals("id", value: story.id.uuidString)
                .execute()

            await MainActor.run {
                self.stories.removeAll { $0.id == story.id }
            }
        } catch {
            throw mapStoryError(error)
        }
    }

    // MARK: - Quota Management

    func checkQuota() async throws {
        guard let userId = AuthenticationManager.shared.currentUserId else {
            throw StoryError.networkError
        }

        let status = try await fetchQuotaStatus()
        await MainActor.run {
            self.quotaStatus = status
        }
    }

    func fetchQuotaStatus() async throws -> QuotaStatus {
        guard let userId = AuthenticationManager.shared.currentUserId else {
            throw StoryError.networkError
        }

        do {
            let result: [QuotaStatus] = try await SupabaseClient.shared.client
                .rpc("get_quota_status", params: ["p_user_id": userId.uuidString])
                .execute()
                .value

            guard let status = result.first else {
                // Default status if no record exists
                return QuotaStatus(
                    remainingRegenerations: 3,
                    canAcceptStory: true,
                    nextResetDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                )
            }

            return status
        } catch {
            throw mapStoryError(error)
        }
    }

    // MARK: - Error Mapping

    private func mapStoryError(_ error: Error) -> StoryError {
        let errorMessage = error.localizedDescription.lowercased()

        if errorMessage.contains("quota") || errorMessage.contains("limit") || errorMessage.contains("exceeded") {
            return .quotaExceeded
        } else if errorMessage.contains("network") || errorMessage.contains("connection") {
            return .networkError
        } else if errorMessage.contains("generation") || errorMessage.contains("failed") {
            return .generationFailed
        } else {
            return .networkError
        }
    }
}

enum StoryError: LocalizedError {
    case notImplemented
    case quotaExceeded
    case invalidRating
    case generationFailed
    case networkError

    var errorDescription: String? {
        switch self {
        case .notImplemented:
            return "This feature is not yet implemented"
        case .quotaExceeded:
            return "You've reached your daily story limit. Try again tomorrow!"
        case .invalidRating:
            return "Rating must be between 1 and 5 stars"
        case .generationFailed:
            return "Failed to generate story. Please try again."
        case .networkError:
            return "Network error. Please check your connection."
        }
    }
}
