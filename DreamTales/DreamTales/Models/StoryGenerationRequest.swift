//
//  StoryGenerationRequest.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation

struct StoryGenerationRequest: Codable {
    let profileId: UUID
    let mode: GenerationMode
    let selectedGenres: [StoryGenre]?
    let randomSeed: Int?

    enum GenerationMode: String, Codable {
        case defaultMode = "default"
        case options = "options"
        case shockMe = "shock_me"
    }

    enum CodingKeys: String, CodingKey {
        case profileId = "profile_id"
        case mode
        case selectedGenres = "selected_genres"
        case randomSeed = "random_seed"
    }
}

struct StoryGenerationResponse: Codable {
    let title: String
    let content: String
    let synopsis: String
    let genres: [StoryGenre]
    let thumbnailUrl: String?
    let remainingRegenerations: Int
    let canAccept: Bool

    enum CodingKeys: String, CodingKey {
        case title
        case content
        case synopsis
        case genres
        case thumbnailUrl = "thumbnail_url"
        case remainingRegenerations = "remaining_regenerations"
        case canAccept = "can_accept"
    }
}

struct QuotaStatus: Codable {
    let remainingRegenerations: Int
    let canAcceptStory: Bool
    let nextResetDate: Date

    enum CodingKeys: String, CodingKey {
        case remainingRegenerations = "remaining_regenerations"
        case canAcceptStory = "can_accept_story"
        case nextResetDate = "next_reset_date"
    }
}
