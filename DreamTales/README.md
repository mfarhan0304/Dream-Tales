# DreamTales iOS App

Personalized bedtime stories for children, powered by AI.

## Project Structure

```
DreamTales/
├── DreamTales/
│   ├── DreamTalesApp.swift          # Main app entry point
│   ├── Models/                       # Data models
│   │   ├── ChildProfile.swift
│   │   ├── Story.swift
│   │   └── StoryGenerationRequest.swift
│   ├── Services/                     # Business logic & API services
│   │   ├── AuthenticationManager.swift
│   │   ├── ProfileManager.swift
│   │   └── StoryService.swift
│   ├── Views/                        # SwiftUI views
│   │   ├── MainTabView.swift
│   │   ├── Auth/                     # Authentication screens
│   │   ├── Home/                     # Story library
│   │   ├── StoryGenerator/          # Story creation & reading
│   │   ├── Profile/                  # User & child profiles
│   │   └── Components/              # Reusable UI components
│   ├── Utilities/                    # Helper functions
│   ├── Assets.xcassets/             # Images & colors
│   └── Info.plist
├── Package.swift                     # Swift Package Manager
└── .gitignore

```

## Requirements

- iOS 16.0+
- Xcode 15.0+
- Swift 5.9+

## Dependencies

- [Supabase Swift](https://github.com/supabase/supabase-swift) - Authentication, database, and storage

## Setup Instructions

### 1. Xcode Project Setup

This is a Swift Package-based iOS project. To create the Xcode project:

1. Open Xcode
2. File → New → Project
3. Choose "App" under iOS
4. Product Name: `DreamTales`
5. Interface: SwiftUI
6. Language: Swift
7. Add the existing files to the project

### 2. Add Swift Package Dependencies

1. In Xcode: File → Add Package Dependencies
2. Add: `https://github.com/supabase/supabase-swift.git`
3. Version: 2.0.0 or later

### 3. Configure Supabase

Create a `SupabaseConfig.swift` file (not tracked in git):

```swift
import Foundation

enum SupabaseConfig {
    static let url = "YOUR_SUPABASE_URL"
    static let anonKey = "YOUR_SUPABASE_ANON_KEY"
}
```

### 4. Backend Setup

See `/backend` directory for:
- Database schema and migrations
- Row-Level Security (RLS) policies
- Edge functions for story generation
- Quota enforcement stored procedures

## Key Features

- **Story Generation Modes**
  - Default: AI-suggested based on child profile
  - Options: Select up to 3 genres
  - Shock Me: Random story combinations

- **Child Profiles**
  - Max 2 profiles per account
  - Age-appropriate content (ages 1-12)
  - Personalized story generation

- **Daily Quotas**
  - 1 accepted story per day
  - 3 story regenerations per day

- **Story Library**
  - Save and revisit stories
  - Rate stories (1-5 stars)
  - Beautiful thumbnail previews

## Architecture

```
iOS App (SwiftUI)
    ↓
Supabase Edge Functions
    ↓
├── Claude API (story generation)
├── Google Banana (thumbnails)
└── Supabase (database + auth)
```

## Development Status

See `TASKS.md` for the complete development checklist and progress tracking.

## Security Notes

- API keys are stored server-side only
- Row-Level Security (RLS) enforces data isolation
- All user inputs validated server-side
- Content safety filters for child-appropriate stories

## License

Copyright © 2025. All rights reserved.
