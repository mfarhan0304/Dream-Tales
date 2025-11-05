//
//  Story.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation

struct Story: Identifiable, Codable {
    let id: UUID
    let userId: UUID
    let profileId: UUID
    var title: String
    var content: String
    var synopsis: String
    var thumbnailUrl: String?
    var genres: [StoryGenre]
    var feedbackRating: Int?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case profileId = "profile_id"
        case title
        case content
        case synopsis
        case thumbnailUrl = "thumbnail_url"
        case genres
        case feedbackRating = "feedback_rating"
        case createdAt = "created_at"
    }
}

enum StoryGenre: String, Codable, CaseIterable {
    case adventure = "Adventure"
    case fantasy = "Fantasy"
    case animal = "Animal"
    case space = "Space"
    case kindness = "Kindness"
    case friendship = "Friendship"
    case nature = "Nature"
    case mystery = "Mystery"
    case magical = "Magical"
    case ocean = "Ocean"
    case dinosaurs = "Dinosaurs"
    case pirates = "Pirates"

    var displayName: String {
        self.rawValue
    }

    var emoji: String {
        switch self {
        case .adventure: return "🗺️"
        case .fantasy: return "🧚"
        case .animal: return "🦁"
        case .space: return "🚀"
        case .kindness: return "💝"
        case .friendship: return "🤝"
        case .nature: return "🌳"
        case .mystery: return "🔍"
        case .magical: return "✨"
        case .ocean: return "🌊"
        case .dinosaurs: return "🦕"
        case .pirates: return "🏴‍☠️"
        }
    }
}
