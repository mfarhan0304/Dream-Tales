-- DreamTales Row-Level Security Policies
-- Migration 002: RLS Policies

-- =====================================================
-- ENABLE ROW LEVEL SECURITY
-- =====================================================

ALTER TABLE child_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE stories ENABLE ROW LEVEL SECURITY;
ALTER TABLE story_generations ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- CHILD PROFILES POLICIES
-- =====================================================

-- Users can view their own child profiles
CREATE POLICY "Users can view own child profiles"
    ON child_profiles
    FOR SELECT
    USING (auth.uid() = user_id);

-- Users can insert their own child profiles (max 2)
CREATE POLICY "Users can create own child profiles"
    ON child_profiles
    FOR INSERT
    WITH CHECK (
        auth.uid() = user_id
        AND (
            SELECT COUNT(*)
            FROM child_profiles
            WHERE user_id = auth.uid()
        ) < 2
    );

-- Users can update their own child profiles
CREATE POLICY "Users can update own child profiles"
    ON child_profiles
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Users can delete their own child profiles
CREATE POLICY "Users can delete own child profiles"
    ON child_profiles
    FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- STORIES POLICIES
-- =====================================================

-- Users can view their own stories
CREATE POLICY "Users can view own stories"
    ON stories
    FOR SELECT
    USING (auth.uid() = user_id);

-- Users can insert their own stories (with quota check)
CREATE POLICY "Users can create own stories"
    ON stories
    FOR INSERT
    WITH CHECK (
        auth.uid() = user_id
        AND can_accept_story(auth.uid()) = TRUE
    );

-- Users can update their own stories (only rating)
CREATE POLICY "Users can update own stories"
    ON stories
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Users can delete their own stories
CREATE POLICY "Users can delete own stories"
    ON stories
    FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- STORY GENERATIONS POLICIES
-- =====================================================

-- Users can view their own generation records
CREATE POLICY "Users can view own generation records"
    ON story_generations
    FOR SELECT
    USING (auth.uid() = user_id);

-- Users can insert their own generation records
CREATE POLICY "Users can create own generation records"
    ON story_generations
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can update their own generation records
CREATE POLICY "Users can update own generation records"
    ON story_generations
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- System/service role can manage all records (for edge functions)
CREATE POLICY "Service role can manage all generation records"
    ON story_generations
    FOR ALL
    USING (auth.role() = 'service_role');

-- =====================================================
-- GRANT PERMISSIONS
-- =====================================================

-- Grant authenticated users access to tables
GRANT SELECT, INSERT, UPDATE, DELETE ON child_profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON stories TO authenticated;
GRANT SELECT, INSERT, UPDATE ON story_generations TO authenticated;

-- Grant service role full access (for edge functions)
GRANT ALL ON child_profiles TO service_role;
GRANT ALL ON stories TO service_role;
GRANT ALL ON story_generations TO service_role;

-- Grant execute permissions on functions
GRANT EXECUTE ON FUNCTION get_or_create_generation_record TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION can_generate_story TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION can_accept_story TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION increment_generation_count TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION increment_accepted_count TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION get_quota_status TO authenticated, service_role;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON POLICY "Users can view own child profiles" ON child_profiles IS
    'Ensures users can only see their own child profiles';

COMMENT ON POLICY "Users can create own child profiles" ON child_profiles IS
    'Limits users to creating maximum 2 child profiles';

COMMENT ON POLICY "Users can create own stories" ON stories IS
    'Enforces daily quota: users can only accept 1 story per day';

COMMENT ON POLICY "Service role can manage all generation records" ON story_generations IS
    'Allows edge functions to manage quota tracking on behalf of users';
