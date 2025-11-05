//
//  StoryPreviewCard.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

struct StoryPreviewCard: View {
    let story: StoryGenerationResponse
    let onAccept: () -> Void
    let onRegenerate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Thumbnail
            if let thumbnailUrl = story.thumbnailUrl {
                AsyncImage(url: URL(string: thumbnailUrl)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay(ProgressView())
                }
                .frame(height: 200)
                .clipped()
                .cornerRadius(12)
            }

            // Title
            Text(story.title)
                .font(.title2)
                .fontWeight(.bold)

            // Genres
            HStack(spacing: 8) {
                ForEach(story.genres, id: \.self) { genre in
                    HStack(spacing: 4) {
                        Text(genre.emoji)
                        Text(genre.displayName)
                            .font(.caption)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(8)
                }
            }

            // Synopsis
            Text(story.synopsis)
                .font(.body)
                .foregroundColor(.secondary)

            // Quota info
            HStack {
                Image(systemName: "arrow.clockwise")
                    .foregroundColor(.orange)
                Text("Regenerations left: \(story.remainingRegenerations)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Action buttons
            HStack(spacing: 12) {
                if story.remainingRegenerations > 0 {
                    Button(action: onRegenerate) {
                        Label("Regenerate", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }

                if story.canAccept {
                    Button(action: onAccept) {
                        Label("Accept", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}
