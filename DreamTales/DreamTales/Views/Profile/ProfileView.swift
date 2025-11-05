//
//  ProfileView.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var profileManager: ProfileManager
    @State private var showCreateProfile = false

    var body: some View {
        NavigationView {
            List {
                // Child Profiles Section
                Section {
                    ForEach(profileManager.childProfiles) { profile in
                        ChildProfileRow(
                            profile: profile,
                            isSelected: profileManager.selectedProfile?.id == profile.id,
                            onSelect: { profileManager.selectProfile(profile) }
                        )
                    }

                    if profileManager.canAddProfile {
                        Button(action: { showCreateProfile = true }) {
                            Label("Add Child Profile", systemImage: "plus.circle.fill")
                                .foregroundColor(.purple)
                        }
                    } else {
                        Text("Maximum 2 profiles allowed")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Child Profiles")
                }

                // Account Section
                Section {
                    if let email = authManager.userEmail {
                        HStack {
                            Text("Email")
                            Spacer()
                            Text(email)
                                .foregroundColor(.secondary)
                        }
                    }

                    Button(role: .destructive, action: signOut) {
                        Text("Sign Out")
                    }
                } header: {
                    Text("Account")
                }

                // Info Section
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("App Info")
                }
            }
            .navigationTitle("Profile")
            .sheet(isPresented: $showCreateProfile) {
                CreateProfileView()
            }
        }
    }

    private func signOut() {
        Task {
            do {
                try await authManager.signOut()
            } catch {
                print("Error signing out: \(error)")
            }
        }
    }
}

struct ChildProfileRow: View {
    let profile: ChildProfile
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.name)
                        .font(.headline)

                    HStack(spacing: 8) {
                        Text(profile.gender.displayName)
                        Text("•")
                        Text("Age \(profile.age)")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.purple)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct CreateProfileView: View {
    @EnvironmentObject var profileManager: ProfileManager
    @EnvironmentObject var authManager: AuthenticationManager
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var gender: ChildProfile.Gender = .boy
    @State private var age: Int = 5
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Name", text: $name)

                    Picker("Gender", selection: $gender) {
                        ForEach(ChildProfile.Gender.allCases, id: \.self) { gender in
                            Text(gender.displayName).tag(gender)
                        }
                    }

                    Stepper("Age: \(age)", value: $age, in: 1...12)
                } header: {
                    Text("Profile Details")
                } footer: {
                    Text("For children ages 1-12")
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Create Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveProfile()
                    }
                    .disabled(name.isEmpty || isLoading)
                }
            }
        }
    }

    private func saveProfile() {
        guard let userId = authManager.currentUserId else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                let profile = ChildProfile(
                    userId: userId,
                    name: name,
                    gender: gender,
                    age: age
                )

                try await profileManager.createProfile(profile)

                await MainActor.run {
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthenticationManager.shared)
        .environmentObject(ProfileManager.shared)
}
