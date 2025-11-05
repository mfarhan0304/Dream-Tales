//
//  ChildProfile.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation

struct ChildProfile: Identifiable, Codable {
    let id: UUID
    let userId: UUID
    var name: String
    var gender: Gender
    var age: Int
    var favoriteThemes: [String]
    let createdAt: Date
    var updatedAt: Date

    enum Gender: String, Codable, CaseIterable {
        case boy = "Boy"
        case girl = "Girl"
        case nonBinary = "Non-binary"

        var displayName: String {
            self.rawValue
        }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case gender
        case age
        case favoriteThemes = "favorite_themes"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    init(id: UUID = UUID(), userId: UUID, name: String, gender: Gender, age: Int, favoriteThemes: [String] = []) {
        self.id = id
        self.userId = userId
        self.name = name
        self.gender = gender
        self.age = age
        self.favoriteThemes = favoriteThemes
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
