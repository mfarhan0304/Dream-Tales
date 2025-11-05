//
//  StoryGeneratorView.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

struct StoryGeneratorView: View {
    @EnvironmentObject var profileManager: ProfileManager
    @StateObject private var storyService = StoryService.shared

    @State private var selectedMode: StoryGenerationRequest.GenerationMode = .defaultMode
    @State private var selectedGenres: Set<StoryGenre> = []
    @State private var generatedStory: StoryGenerationResponse?
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationView {
            ZStack {
                if profileManager.selectedProfile == nil {
                    noProfileSelectedView
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Profile selector
                            profileSelectorSection

                            // Mode selector
                            modeSelectorSection

                            // Genre selection (for Options mode)
                            if selectedMode == .options {
                                genreSelectionSection
                            }

                            // Generate button
                            generateButton

                            // Generated story preview
                            if let story = generatedStory {
                                StoryPreviewCard(
                                    story: story,
                                    onAccept: acceptStory,
                                    onRegenerate: regenerateStory
                                )
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Create Story")
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private var noProfileSelectedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Profile Selected")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Please select or create a child profile in the Profile tab to start generating stories.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    private var profileSelectorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Storytelling for:")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if let profile = profileManager.selectedProfile {
                HStack {
                    Image(systemName: "person.circle.fill")
                        .foregroundColor(.purple)
                    Text(profile.name)
                        .fontWeight(.medium)
                    Spacer()
                    Text("Age \(profile.age)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
            }
        }
    }

    private var modeSelectorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Story Mode")
                .font(.headline)

            Picker("Mode", selection: $selectedMode) {
                Text("Default").tag(StoryGenerationRequest.GenerationMode.defaultMode)
                Text("Options").tag(StoryGenerationRequest.GenerationMode.options)
                Text("Shock Me").tag(StoryGenerationRequest.GenerationMode.shockMe)
            }
            .pickerStyle(.segmented)

            modeDescriptionText
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    private var modeDescriptionText: some View {
        Group {
            switch selectedMode {
            case .defaultMode:
                Text("AI will create a story based on your child's profile and preferences")
            case .options:
                Text("Choose up to 3 genres to combine in your story")
            case .shockMe:
                Text("Surprise me! Get 3 random story combinations")
            }
        }
    }

    private var genreSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Genres (up to 3)")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                ForEach(StoryGenre.allCases, id: \.self) { genre in
                    GenreButton(
                        genre: genre,
                        isSelected: selectedGenres.contains(genre),
                        action: { toggleGenre(genre) }
                    )
                }
            }
        }
    }

    private var generateButton: some View {
        Button(action: generateStory) {
            if storyService.isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
            } else {
                Label("Generate Story", systemImage: "sparkles")
                    .font(.system(size: 16, weight: .semibold))
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(canGenerate ? Color.purple : Color.gray)
        .foregroundColor(.white)
        .cornerRadius(12)
        .disabled(!canGenerate || storyService.isLoading)
    }

    private var canGenerate: Bool {
        profileManager.selectedProfile != nil &&
        (selectedMode != .options || !selectedGenres.isEmpty)
    }

    private func toggleGenre(_ genre: StoryGenre) {
        if selectedGenres.contains(genre) {
            selectedGenres.remove(genre)
        } else if selectedGenres.count < 3 {
            selectedGenres.insert(genre)
        }
    }

    private func generateStory() {
        guard let profile = profileManager.selectedProfile else { return }

        Task {
            do {
                let request = StoryGenerationRequest(
                    profileId: profile.id,
                    mode: selectedMode,
                    selectedGenres: selectedMode == .options ? Array(selectedGenres) : nil,
                    randomSeed: selectedMode == .shockMe ? Int.random(in: 1...1000) : nil
                )

                let response = try await storyService.generateStory(request: request)
                await MainActor.run {
                    generatedStory = response
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }

    private func regenerateStory() {
        generatedStory = nil
        generateStory()
    }

    private func acceptStory() {
        guard let story = generatedStory,
              let profile = profileManager.selectedProfile else { return }

        Task {
            do {
                _ = try await storyService.acceptStory(story, for: profile.id)
                await MainActor.run {
                    generatedStory = nil
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
}

struct GenreButton: View {
    let genre: StoryGenre
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(genre.emoji)
                    .font(.title2)
                Text(genre.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? Color.purple.opacity(0.2) : Color(.systemGray6))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Color.purple : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    StoryGeneratorView()
        .environmentObject(ProfileManager.shared)
}
