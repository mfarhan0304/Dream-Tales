# DreamTales Project Context

## Project Overview

**DreamTales** is an iOS application that generates personalized bedtime stories for children using AI. The app helps parents create engaging, age-appropriate bedtime stories tailored to their children's preferences.

**Platform**: iOS (iPhone + iPad)
**Primary Users**: Parents/guardians (18+)
**Secondary Users**: Children (content consumers)

## Core Objectives

- Build meaningful bedtime routines through personalized storytelling
- Deliver entertaining, appropriate, and age-specific content
- Enable exploration through genre selection and randomization
- Retain stories for future reading and sharing
- Ensure child-safe content with appropriate filters and moderation

## Technical Architecture

### Tech Stack

- **Mobile**: iOS (Swift, SwiftUI)
- **Backend**: Supabase (PostgreSQL + Auth + Storage)
- **Story Generation**: Claude API (primary recommendation)
- **Thumbnail Generation**: Google Banana (image generation)
- **CI/CD**: GitHub Actions + TestFlight

### Architecture Pattern

```
iOS App (SwiftUI)
    ↓
Serverless Edge Functions (Supabase/Cloudflare/Vercel)
    ↓
├── Claude API (story generation)
├── Google Banana (thumbnail generation)
└── Supabase (Auth + Database + Storage)
```

**Key architectural decisions**:
- Client calls serverless endpoints (not direct LLM APIs)
- API keys kept server-side for security
- Business logic enforced in edge functions
- Row-level security (RLS) policies for data isolation
- SQL stored procedures for quota enforcement

## Key Features

### 1. Story Generation Modes

**Default Mode**
- Uses child profile (age, gender)
- Incorporates past story feedback
- Auto-suggests fitting story concepts

**Options Mode**
- User selects up to 3 genres
- Available genres: Adventure, Fantasy, Animal, Space, Kindness, etc.
- Combines with child profile

**Shock Me Mode**
- Suggests 3 random story combinations
- Adapts to child's age/profile

### 2. Story Workflow

1. Generate story with synopsis + thumbnail
2. User can Accept or Regenerate
3. Max 3 regenerations per day
4. Max 1 accepted story per day per account
5. Accepted stories saved to Supabase with thumbnail

### 3. User Profiles

- Each account can create up to 2 child profiles
- Profile fields: Name, Gender, Age, Favorite themes (optional)
- Profiles stored in Supabase with RLS
- Switch between profiles in Profile tab

### 4. Navigation Structure

- **Home Tab**: Library of saved stories (thumbnails, dates, tags)
- **Story Generator Tab**: Create new stories (select profile first)
- **Profile Tab**: Manage user and child profiles, preferences, feedback

## Data Model

### Key Entities

**Users** (Supabase Auth)
- Authentication and account management

**Child Profiles**
- name, gender, age, favorite_themes
- user_id (foreign key)
- Max 2 per account

**Stories**
- id, user_id, profile_id
- title, content, synopsis
- thumbnail_url
- genres (array)
- created_at
- feedback_rating

**Story Generations** (tracking quotas)
- user_id, profile_id
- date
- generation_count (max 3)
- accepted_count (max 1)

## Business Rules & Constraints

### Quotas
- 1 accepted story per day per account
- 3 regenerations maximum before forced accept
- 2 child profiles maximum per account

### Content Safety
- Use child-safe content filters
- Controlled prompt instructions
- Age-appropriate complexity adjustment
- Content moderation in edge functions

### Performance
- Story generation < 3 seconds target
- Uptime >= 99% target
- Multi-model failover for reliability

## AI Prompt Strategy

### Story Generation Prompts Should Include:
- Story mode (Default/Options/Shock Me)
- Selected genres (if applicable)
- Child's age (for complexity adjustment)
- Child's gender (for personalization)
- Prior feedback sentiment summary
- Content safety guidelines
- Age-appropriate vocabulary constraints

### Thumbnail Generation:
- Brief summary caption from story synopsis
- Child-friendly imagery style
- Consistent visual style across app

## Development Guidelines

### When working on this project:

1. **Security First**
   - Never expose API keys in client code
   - Always use RLS policies for data access
   - Validate all inputs server-side

2. **User Experience**
   - Optimize for quick story generation
   - Provide clear feedback on quota limits
   - Handle errors gracefully with user-friendly messages

3. **Code Organization**
   - Use SwiftUI best practices
   - Separate networking layer from UI
   - Create reusable components for story cards/previews

4. **Testing**
   - Test quota enforcement thoroughly
   - Validate content safety filters
   - Test across different age ranges
   - Verify RLS policies

5. **Content Quality**
   - Ensure stories are age-appropriate
   - Maintain consistent tone and quality
   - Validate genre combinations make sense

## Success Metrics

Track these analytics:
- Story generation completion rate
- Story generation success rate (API reliability)
- 7-day user retention
- Average story feedback rating (1-5 stars)
- Stories saved per week per account

## Important Considerations

- This is a v1 product - focus on core functionality
- Child safety is paramount - all content must be filtered
- Serverless architecture keeps costs low while scaling
- Claude is recommended for high-quality, safe storytelling
- Keep the parent user experience simple and intuitive
- Stories should be appropriate for bedtime (calming, positive)
