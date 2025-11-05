//
//  DreamTalesApp.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import SwiftUI

@main
struct DreamTalesApp: App {
    @StateObject private var authManager = AuthenticationManager.shared
    @StateObject private var profileManager = ProfileManager.shared

    var body: some Scene {
        WindowGroup {
            if authManager.isAuthenticated {
                MainTabView()
                    .environmentObject(authManager)
                    .environmentObject(profileManager)
            } else {
                AuthenticationView()
                    .environmentObject(authManager)
            }
        }
    }
}
