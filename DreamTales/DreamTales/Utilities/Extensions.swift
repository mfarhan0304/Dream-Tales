//
//  Extensions.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation
import SwiftUI

// MARK: - Date Extensions

extension Date {
    var isToday: Bool {
        Calendar.current.isDateInToday(self)
    }

    var isYesterday: Bool {
        Calendar.current.isDateInYesterday(self)
    }

    var relativeDescription: String {
        if isToday {
            return "Today"
        } else if isYesterday {
            return "Yesterday"
        } else {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            return formatter.string(from: self)
        }
    }
}

// MARK: - Color Extensions

extension Color {
    static let dreamTalesPurple = Color("AccentColor")
    static let dreamTalesBackground = Color("Background")

    static func forGenre(_ genre: StoryGenre) -> Color {
        switch genre {
        case .adventure:
            return .orange
        case .fantasy:
            return .purple
        case .animal:
            return .green
        case .space:
            return .blue
        case .kindness:
            return .pink
        case .friendship:
            return .yellow
        case .nature:
            return .green
        case .mystery:
            return .indigo
        case .magical:
            return .purple
        case .ocean:
            return .cyan
        case .dinosaurs:
            return .brown
        case .pirates:
            return .red
        }
    }
}

// MARK: - String Extensions

extension String {
    var isValidEmail: Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: self)
    }

    func truncated(to length: Int, addEllipsis: Bool = true) -> String {
        if self.count <= length {
            return self
        }
        let truncated = String(self.prefix(length))
        return addEllipsis ? truncated + "..." : truncated
    }
}

// MARK: - Array Extensions

extension Array where Element == StoryGenre {
    var displayString: String {
        self.map { $0.displayName }.joined(separator: ", ")
    }
}

// MARK: - View Extensions

extension View {
    func errorAlert(error: Binding<Error?>, onDismiss: (() -> Void)? = nil) -> some View {
        alert(
            "Error",
            isPresented: Binding(
                get: { error.wrappedValue != nil },
                set: { if !$0 { error.wrappedValue = nil } }
            ),
            presenting: error.wrappedValue
        ) { _ in
            Button("OK", role: .cancel) {
                onDismiss?()
            }
        } message: { error in
            Text(error.localizedDescription)
        }
    }

    func loadingOverlay(isLoading: Bool, message: String = "Loading...") -> some View {
        ZStack {
            self

            if isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)

                    Text(message)
                        .foregroundColor(.white)
                        .font(.headline)
                }
                .padding(32)
                .background(Color.black.opacity(0.7))
                .cornerRadius(16)
            }
        }
    }
}
