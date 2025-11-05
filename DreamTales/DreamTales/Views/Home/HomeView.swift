//
//  HomeView.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

struct HomeView: View {
    @StateObject private var storyService = StoryService.shared
    @EnvironmentObject var profileManager: ProfileManager

    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        NavigationView {
            ZStack {
                if storyService.isLoading {
                    ProgressView("Loading stories...")
                } else if storyService.stories.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(storyService.stories) { story in
                                NavigationLink(destination: StoryReaderView(story: story)) {
                                    StoryCard(story: story)
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Story Library")
            .task {
                await loadStories()
            }
            .refreshable {
                await loadStories()
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Stories Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Create your first bedtime story in the Create tab!")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    private func loadStories() async {
        do {
            try await storyService.fetchStories(for: profileManager.selectedProfile?.id)
        } catch {
            print("Error loading stories: \(error)")
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(ProfileManager.shared)
}
