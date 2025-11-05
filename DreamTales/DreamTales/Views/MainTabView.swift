//
//  MainTabView.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var profileManager: ProfileManager

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Library", systemImage: "books.vertical.fill")
                }

            StoryGeneratorView()
                .tabItem {
                    Label("Create", systemImage: "sparkles")
                }

            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.circle.fill")
                }
        }
        .accentColor(.purple)
    }
}

#Preview {
    MainTabView()
        .environmentObject(AuthenticationManager.shared)
        .environmentObject(ProfileManager.shared)
}
