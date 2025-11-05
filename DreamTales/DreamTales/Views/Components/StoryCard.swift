//
//  StoryCard.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

struct StoryCard: View {
    let story: Story

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Thumbnail
            if let thumbnailUrl = story.thumbnailUrl {
                AsyncImage(url: URL(string: thumbnailUrl)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(
                            ProgressView()
                        )
                }
                .frame(height: 150)
                .clipped()
                .cornerRadius(12)
            } else {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.purple.opacity(0.6), .blue.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 150)
                    .overlay(
                        Image(systemName: "book.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.white)
                    )
                    .cornerRadius(12)
            }

            // Title
            Text(story.title)
                .font(.headline)
                .lineLimit(2)
                .foregroundColor(.primary)

            // Genres
            HStack(spacing: 4) {
                ForEach(story.genres.prefix(3), id: \.self) { genre in
                    Text(genre.emoji)
                        .font(.caption)
                }
            }

            // Date
            Text(story.createdAt, style: .date)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    StoryCard(story: Story(
        id: UUID(),
        userId: UUID(),
        profileId: UUID(),
        title: "The Magical Forest Adventure",
        content: "Once upon a time...",
        synopsis: "A magical story about friendship",
        thumbnailUrl: nil,
        genres: [.fantasy, .adventure],
        feedbackRating: 5,
        createdAt: Date()
    ))
    .frame(width: 180)
    .padding()
}
