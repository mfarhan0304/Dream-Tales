//
//  StoryReaderView.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

struct StoryReaderView: View {
    let story: Story
    @Environment(\.dismiss) private var dismiss
    @State private var showRatingSheet = false
    @State private var userRating: Int = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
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
                    .frame(height: 250)
                    .clipped()
                    .cornerRadius(16)
                }

                // Title
                Text(story.title)
                    .font(.title)
                    .fontWeight(.bold)

                // Genres
                HStack(spacing: 8) {
                    ForEach(story.genres, id: \.self) { genre in
                        HStack(spacing: 4) {
                            Text(genre.emoji)
                            Text(genre.displayName)
                                .font(.caption)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(8)
                    }
                }

                Divider()

                // Story content
                Text(story.content)
                    .font(.body)
                    .lineSpacing(8)

                Divider()

                // Rating section
                VStack(alignment: .leading, spacing: 12) {
                    Text("How did you like this story?")
                        .font(.headline)

                    HStack(spacing: 12) {
                        ForEach(1...5, id: \.self) { rating in
                            Button(action: { rateStory(rating) }) {
                                Image(systemName: rating <= (story.feedbackRating ?? 0) ? "star.fill" : "star")
                                    .font(.title2)
                                    .foregroundColor(rating <= (story.feedbackRating ?? 0) ? .yellow : .gray)
                            }
                        }
                    }
                }
                .padding(.vertical)
            }
            .padding()
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func rateStory(_ rating: Int) {
        Task {
            do {
                try await StoryService.shared.rateStory(story, rating: rating)
            } catch {
                print("Error rating story: \(error)")
            }
        }
    }
}
