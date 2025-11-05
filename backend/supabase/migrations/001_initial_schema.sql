-- DreamTales Database Schema
-- Migration 001: Initial Schema

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- CHILD PROFILES TABLE
-- =====================================================
CREATE TABLE child_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    gender VARCHAR(20) NOT NULL CHECK (gender IN ('Boy', 'Girl', 'Non-binary')),
    age INTEGER NOT NULL CHECK (age >= 1 AND age <= 12),
    favorite_themes TEXT[] DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes for child_profiles
CREATE INDEX idx_child_profiles_user_id ON child_profiles(user_id);
CREATE INDEX idx_child_profiles_created_at ON child_profiles(created_at);

-- =====================================================
-- STORIES TABLE
-- =====================================================
CREATE TABLE stories (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    profile_id UUID NOT NULL REFERENCES child_profiles(id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    content TEXT NOT NULL,
    synopsis TEXT NOT NULL,
    thumbnail_url TEXT,
    genres TEXT[] NOT NULL DEFAULT '{}',
    feedback_rating INTEGER CHECK (feedback_rating >= 1 AND feedback_rating <= 5),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    -- Ensure genres array is not empty
    CONSTRAINT genres_not_empty CHECK (array_length(genres, 1) > 0)
);

-- Indexes for stories
CREATE INDEX idx_stories_user_id ON stories(user_id);
CREATE INDEX idx_stories_profile_id ON stories(profile_id);
CREATE INDEX idx_stories_created_at ON stories(created_at DESC);
CREATE INDEX idx_stories_genres ON stories USING GIN(genres);

-- =====================================================
-- STORY GENERATIONS TABLE (for quota tracking)
-- =====================================================
CREATE TABLE story_generations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    profile_id UUID NOT NULL REFERENCES child_profiles(id) ON DELETE CASCADE,
    generation_date DATE NOT NULL DEFAULT CURRENT_DATE,
    generation_count INTEGER NOT NULL DEFAULT 0 CHECK (generation_count >= 0 AND generation_count <= 3),
    accepted_count INTEGER NOT NULL DEFAULT 0 CHECK (accepted_count >= 0 AND accepted_count <= 1),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    -- One record per user per day
    UNIQUE(user_id, generation_date)
);

-- Indexes for story_generations
CREATE INDEX idx_story_generations_user_id ON story_generations(user_id);
CREATE INDEX idx_story_generations_date ON story_generations(generation_date);
CREATE INDEX idx_story_generations_user_date ON story_generations(user_id, generation_date);

-- =====================================================
-- TRIGGERS
-- =====================================================

-- Trigger to update updated_at timestamp on child_profiles
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_child_profiles_updated_at
    BEFORE UPDATE ON child_profiles
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_story_generations_updated_at
    BEFORE UPDATE ON story_generations
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Trigger to enforce max 2 profiles per user
CREATE OR REPLACE FUNCTION check_max_profiles_per_user()
RETURNS TRIGGER AS $$
DECLARE
    v_profile_count INTEGER;
BEGIN
    -- Count existing profiles for this user
    SELECT COUNT(*) INTO v_profile_count
    FROM child_profiles
    WHERE user_id = NEW.user_id;

    -- Raise exception if limit exceeded
    IF v_profile_count >= 2 THEN
        RAISE EXCEPTION 'Maximum of 2 child profiles per user allowed';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER enforce_max_profiles_per_user
    BEFORE INSERT ON child_profiles
    FOR EACH ROW
    EXECUTE FUNCTION check_max_profiles_per_user();

-- =====================================================
-- HELPER FUNCTIONS
-- =====================================================

-- Function to get or create today's generation record
CREATE OR REPLACE FUNCTION get_or_create_generation_record(p_user_id UUID, p_profile_id UUID)
RETURNS story_generations AS $$
DECLARE
    v_record story_generations;
BEGIN
    -- Try to get existing record for today
    SELECT * INTO v_record
    FROM story_generations
    WHERE user_id = p_user_id AND generation_date = CURRENT_DATE;

    -- If no record exists, create one
    IF NOT FOUND THEN
        INSERT INTO story_generations (user_id, profile_id, generation_date, generation_count, accepted_count)
        VALUES (p_user_id, p_profile_id, CURRENT_DATE, 0, 0)
        RETURNING * INTO v_record;
    END IF;

    RETURN v_record;
END;
$$ LANGUAGE plpgsql;

-- Function to check if user can generate a story
CREATE OR REPLACE FUNCTION can_generate_story(p_user_id UUID, p_profile_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_generation_count INTEGER;
BEGIN
    SELECT generation_count INTO v_generation_count
    FROM story_generations
    WHERE user_id = p_user_id AND generation_date = CURRENT_DATE;

    -- If no record for today, they can generate
    IF NOT FOUND THEN
        RETURN TRUE;
    END IF;

    -- Check if they've exceeded the limit (3 generations)
    RETURN v_generation_count < 3;
END;
$$ LANGUAGE plpgsql;

-- Function to check if user can accept a story
CREATE OR REPLACE FUNCTION can_accept_story(p_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_accepted_count INTEGER;
BEGIN
    SELECT accepted_count INTO v_accepted_count
    FROM story_generations
    WHERE user_id = p_user_id AND generation_date = CURRENT_DATE;

    -- If no record for today, they can accept
    IF NOT FOUND THEN
        RETURN TRUE;
    END IF;

    -- Check if they've already accepted a story today
    RETURN v_accepted_count < 1;
END;
$$ LANGUAGE plpgsql;

-- Function to increment generation count
CREATE OR REPLACE FUNCTION increment_generation_count(p_user_id UUID, p_profile_id UUID)
RETURNS INTEGER AS $$
DECLARE
    v_new_count INTEGER;
BEGIN
    -- Ensure record exists
    PERFORM get_or_create_generation_record(p_user_id, p_profile_id);

    -- Increment and return new count
    UPDATE story_generations
    SET generation_count = generation_count + 1
    WHERE user_id = p_user_id AND generation_date = CURRENT_DATE
    RETURNING generation_count INTO v_new_count;

    RETURN v_new_count;
END;
$$ LANGUAGE plpgsql;

-- Function to increment accepted count
CREATE OR REPLACE FUNCTION increment_accepted_count(p_user_id UUID, p_profile_id UUID)
RETURNS INTEGER AS $$
DECLARE
    v_new_count INTEGER;
BEGIN
    -- Ensure record exists
    PERFORM get_or_create_generation_record(p_user_id, p_profile_id);

    -- Increment and return new count
    UPDATE story_generations
    SET accepted_count = accepted_count + 1
    WHERE user_id = p_user_id AND generation_date = CURRENT_DATE
    RETURNING accepted_count INTO v_new_count;

    RETURN v_new_count;
END;
$$ LANGUAGE plpgsql;

-- Function to get quota status
CREATE OR REPLACE FUNCTION get_quota_status(p_user_id UUID)
RETURNS TABLE (
    remaining_regenerations INTEGER,
    can_accept_story BOOLEAN,
    next_reset_date TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        COALESCE(3 - sg.generation_count, 3) AS remaining_regenerations,
        COALESCE(sg.accepted_count, 0) < 1 AS can_accept_story,
        (CURRENT_DATE + INTERVAL '1 day')::TIMESTAMP WITH TIME ZONE AS next_reset_date
    FROM story_generations sg
    WHERE sg.user_id = p_user_id AND sg.generation_date = CURRENT_DATE
    UNION ALL
    SELECT 3, TRUE, (CURRENT_DATE + INTERVAL '1 day')::TIMESTAMP WITH TIME ZONE
    WHERE NOT EXISTS (
        SELECT 1 FROM story_generations
        WHERE user_id = p_user_id AND generation_date = CURRENT_DATE
    )
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON TABLE child_profiles IS 'Stores child profiles for personalized story generation. Max 2 profiles per user.';
COMMENT ON TABLE stories IS 'Stores generated and accepted stories with metadata and ratings.';
COMMENT ON TABLE story_generations IS 'Tracks daily story generation and acceptance quotas per user.';

COMMENT ON FUNCTION can_generate_story IS 'Checks if user has remaining story generations for today (max 3).';
COMMENT ON FUNCTION can_accept_story IS 'Checks if user can accept a story today (max 1).';
COMMENT ON FUNCTION get_quota_status IS 'Returns current quota status for a user.';
