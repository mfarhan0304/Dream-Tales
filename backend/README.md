# DreamTales Backend

This directory contains all backend infrastructure for DreamTales, including database schema, edge functions, and deployment configurations.

## Structure

```
backend/
├── supabase/
│   ├── migrations/              # Database migrations
│   │   ├── 001_initial_schema.sql
│   │   └── 002_row_level_security.sql
│   ├── functions/               # Edge functions
│   │   ├── generate-story/      # Story generation with Claude
│   │   └── generate-thumbnail/  # Thumbnail generation
│   └── config.toml              # Supabase configuration
└── README.md
```

## Database Schema

### Tables

**child_profiles**
- Stores child profiles (max 2 per user)
- Fields: id, user_id, name, gender, age, favorite_themes
- RLS enforced for data isolation

**stories**
- Stores generated and accepted stories
- Fields: id, user_id, profile_id, title, content, synopsis, thumbnail_url, genres, feedback_rating
- RLS enforced for data isolation

**story_generations**
- Tracks daily quotas (3 generations, 1 acceptance per day)
- Fields: id, user_id, profile_id, generation_date, generation_count, accepted_count
- Automatic cleanup of old records

### Key Functions

**Quota Management**
- `can_generate_story(user_id, profile_id)` - Check if user can generate
- `can_accept_story(user_id)` - Check if user can accept
- `increment_generation_count(user_id, profile_id)` - Track generations
- `increment_accepted_count(user_id, profile_id)` - Track acceptances
- `get_quota_status(user_id)` - Get current quota status

## Edge Functions

### 1. generate-story

Handles story generation using Claude API.

**Endpoint**: `POST /functions/v1/generate-story`

**Request**:
```json
{
  "profileId": "uuid",
  "mode": "default" | "options" | "shock_me",
  "selectedGenres": ["Adventure", "Fantasy"],
  "randomSeed": 123
}
```

**Response**:
```json
{
  "title": "Story Title",
  "content": "Full story text...",
  "synopsis": "Brief summary",
  "genres": ["Adventure", "Fantasy"],
  "thumbnailUrl": "https://...",
  "remainingRegenerations": 2,
  "canAccept": true
}
```

**Features**:
- Age-appropriate content generation
- Content safety filters
- Quota enforcement (3 generations/day)
- Personalization based on profile and feedback

### 2. generate-thumbnail

Generates story thumbnails using Google Imagen or alternative.

**Endpoint**: `POST /functions/v1/generate-thumbnail`

**Request**:
```json
{
  "synopsis": "Story summary...",
  "childAge": 5
}
```

**Response**:
```json
{
  "url": "https://...",
  "prompt": "Generated image prompt"
}
```

## Setup Instructions

### 1. Install Supabase CLI

```bash
npm install -g supabase
```

### 2. Initialize Supabase Project

```bash
supabase init
```

### 3. Link to Your Supabase Project

```bash
supabase link --project-ref YOUR_PROJECT_REF
```

### 4. Run Migrations

```bash
supabase db push
```

### 5. Deploy Edge Functions

```bash
# Deploy story generation function
supabase functions deploy generate-story --no-verify-jwt

# Deploy thumbnail generation function
supabase functions deploy generate-thumbnail --no-verify-jwt
```

### 6. Set Environment Variables

```bash
# Set Claude API key
supabase secrets set CLAUDE_API_KEY=your_claude_api_key

# Set Image API key (Google Banana or alternative)
supabase secrets set IMAGE_API_KEY=your_image_api_key
```

## Environment Variables

Required environment variables for edge functions:

- `CLAUDE_API_KEY` - Anthropic Claude API key for story generation
- `IMAGE_API_KEY` - Google Banana or alternative image API key
- `SUPABASE_URL` - Auto-provided by Supabase
- `SUPABASE_SERVICE_ROLE_KEY` - Auto-provided by Supabase

## Row-Level Security (RLS)

All tables have RLS enabled with the following policies:

**child_profiles**
- Users can only view/edit/delete their own profiles
- Max 2 profiles enforced at insert

**stories**
- Users can only view/edit/delete their own stories
- Acceptance quota enforced at insert (1 per day)

**story_generations**
- Users can view/update their own quota records
- Service role can manage all records (for edge functions)

## Quota Rules

**Daily Limits Per User**:
- 3 story regenerations per day
- 1 story acceptance per day
- 2 child profiles maximum (lifetime)

**Reset**:
- Quotas reset at midnight UTC
- No automatic cleanup of old generation records (implement as needed)

## Testing

### Test Quota Functions

```sql
-- Check if user can generate
SELECT can_generate_story('user-uuid', 'profile-uuid');

-- Check if user can accept
SELECT can_accept_story('user-uuid');

-- Get quota status
SELECT * FROM get_quota_status('user-uuid');
```

### Test RLS Policies

```sql
-- Try to access another user's data (should fail)
SET request.jwt.claims.sub = 'user-uuid-1';
SELECT * FROM child_profiles WHERE user_id = 'user-uuid-2';
```

## Security Best Practices

1. **API Keys**: Never expose API keys in client code
2. **RLS**: Always verify RLS policies are enabled and tested
3. **Input Validation**: All user inputs validated server-side
4. **Content Safety**: Claude prompts include explicit content filters
5. **Rate Limiting**: Consider adding Supabase rate limiting
6. **Monitoring**: Set up logging and error tracking

## Deployment Checklist

- [ ] Run all migrations
- [ ] Deploy edge functions
- [ ] Set environment variables
- [ ] Test RLS policies
- [ ] Test quota enforcement
- [ ] Verify content safety filters
- [ ] Set up monitoring/alerts
- [ ] Configure storage bucket for thumbnails
- [ ] Test error handling

## Monitoring

Key metrics to track:
- Story generation success rate
- API response times (<3 seconds target)
- Quota enforcement accuracy
- RLS policy violations
- Edge function errors

## Support

For Supabase-specific issues, refer to:
- [Supabase Documentation](https://supabase.com/docs)
- [Supabase Edge Functions Guide](https://supabase.com/docs/guides/functions)
- [PostgreSQL RLS Guide](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)
