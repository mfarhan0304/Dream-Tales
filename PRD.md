📘 PRD: DreamTales – Personalized Bedtime Story Generator

🧾 1. Overview

Product Name: DreamTales
Platform: iOS (iPhone + iPad)
Purpose: To help parents (or guardians) generate personalized and engaging bedtime stories tailored to children’s age, gender, and genre preferences.

⸻

✨ 2. Goals & Objectives
	•	Build meaningful bedtime routines for children using personalized stories.
	•	Deliver entertaining, appropriate, and age-specific content.
	•	Enable fun exploration through genre selection and randomization modes.
	•	Retain stories for future reading, reflection, or sharing.

⸻

👤 3. Target Users
	•	Primary User: Parents or guardians (18+) using the app to generate stories for kids.
	•	Secondary User: Child (but content viewed via parent’s session).
	•	User Profile Fields:
	•	Name
	•	Gender (Child)
	•	Age (Child)
	•	Favorite themes (optional)

⸻

🕹️ 4. Key Features

4.1 Story Generation Modes
	1.	Default Mode
	•	Uses:
	•	The child’s profile (age, gender)
	•	Past story feedback to tweak tone, theme, story complexity
	•	Auto-suggests a fitting story concept.
	2.	Options Mode
	•	User chooses max 3 genres from list (e.g.: Adventure, Fantasy, Animal, Space, Kindness, etc.)
	•	Combine with child profile for personalized content.
	3.	Shock Me Mode
	•	Suggests 3 random story combinations (e.g. “Pirates + Kindness + Unicorns”)
	•	Uses child profile to adapt content.

⸻

4.2 Story Preview & Selection
	•	When generating:
	•	Show Synopsis + Thumbnail (auto-generated summary image)
	•	User can:
	•	✅ Accept (saves the story)
	•	🔄 Regenerate (up to 3x per day)
	•	Finalized story + thumbnail saved in Supabase linked to user and profile.
	•	📌 Limitations:
	•	Only 1 accepted story per day per account.
	•	Max 3 story regenerations before being locked to Accept.

⸻

4.3 User Profiles
	•	Each account can create up to 2 child profiles.
	•	Data stored securely in Supabase.
	•	Switch profiles in Profile tab.

⸻

4.4 Main Navigation
Tab | Description
🏠 Home | Display a library of saved stories (thumbnail, date, tags).
✨ Story Generator | Start story creation (select profile first).
👤 Profile | Manage user, child profiles, preferences, and story feedback.

⸻

🧠 5. AI Provider & Architecture

LLMs Considered:
	•	Primary Recommendation: Claude (for high-quality storytelling & safe content)

Story generation logic:
	•	Create prompt templates embedding:
	•	Story mode
	•	Genre preferences
	•	Age-based complexity
	•	Prior feedback sentiment summary (liked/disliked aspects)

Thumbnail:
	•	Use stable Google Banana to auto-generate a story cover (brief summary caption provided to image generator).

⸻

🗄️ 6. Data Flow
graph TD
    A[User Request] --> B[Story Generator Service]
    B --> C[Prompt Builder (LLM)]
    C --> D[LLM Response with Story + Synopsis]
    D --> E[Thumbnail Generator]
    D --> F[Regenerate or Accept?]
    F -->|Accept| G[Save Story to Supabase]
    F -->|Regenerate| B

⸻

💾 7. Tech Stack
Layer | Tech
Mobile | iOS (Swift, SwiftUI)
Backend | Supabase (PostgreSQL + Auth)
Story Gen API | Claude
Thumbnail Generator | Google Banana
CI/CD | GitHub Actions + TestFlight

Recommended architecture (v1)
	•	Client (iOS, Swift/SwiftUI) → calls your own serverless endpoints (Supabase Edge Functions / Cloudflare Workers / Vercel Functions).
	•	Supabase (Auth + Postgres + Storage):
	•	Auth, profiles, stories table, thumbnails (Storage).
	•	RLS policies to keep data per-user/profile.
	•	A couple of SQL RPCs (stored procedures) to enforce quotas and invariants.
	•	Edge Functions (your “mini-backend”)
	•	Call LLMs (Claude/OpenAI/Gemini/DeepSeek) and image API server-side so keys aren’t exposed.
	•	Enforce business rules: “max 1 accepted story per account per day,” “max 3 regenerations per request,” etc.
	•	Do content moderation, prompt templating, and model routing/fallbacks.
	•	Generate and upload the thumbnail to Supabase Storage.
	•	Write accepted stories to Postgres.

This gives you the benefits of a backend (security, logic, rate limits) without operating a long-running server.

⸻

✅ 8. Requirements

Functional Requirements
ID | Requirement
FR1 | User can register/sign in (Supabase Auth)
FR2 | User can create up to 2 child profiles
FR3 | Generate story based on 3 modes
FR4 | Show synopsis + thumbnail preview
FR5 | Regenerate story up to 3x/day
FR6 | Accepting a story saves it to Supabase
FR7 | Limit 1 saved story per day
FR8 | Show all past stories in library
FR9 | Feedback/Rating on each story
FR10 | Thumbnail automatically generated for each story

Non-Functional Requirements
Type | Description
Reliability | Uptime >= 99% (Supabase + LLM endpoints)
Latency | Story generation < 3 seconds
Security | Supabase row-level auth for user data
Safety | Use child-safe content filters and controlled prompt instructions
Scalability | Multi-model failover AI design

⸻

🧪 9. Analytics & Success Metrics
	•	% of users who finish first story generation flow.
	•	Story generation success rate.
	•	Retention: % of returning users over 7 days.
	•	Avg story feedback rating (1-5 ⭐).
	•	Number of stories saved per week per account.