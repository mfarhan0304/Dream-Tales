// Supabase Edge Function: generate-story
// Handles story generation using Claude API with content safety filters

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const CLAUDE_API_KEY = Deno.env.get("CLAUDE_API_KEY");
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

interface StoryRequest {
  profileId: string;
  mode: "default" | "options" | "shock_me";
  selectedGenres?: string[];
  randomSeed?: number;
}

interface ChildProfile {
  id: string;
  name: string;
  age: number;
  gender: string;
  favorite_themes: string[];
}

serve(async (req) => {
  // CORS headers
  const corsHeaders = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers":
      "authorization, x-client-info, apikey, content-type",
  };

  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Get user from authorization header
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      throw new Error("Missing authorization header");
    }

    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);

    // Verify JWT and get user
    const token = authHeader.replace("Bearer ", "");
    const {
      data: { user },
      error: authError,
    } = await supabase.auth.getUser(token);

    if (authError || !user) {
      throw new Error("Unauthorized");
    }

    // Parse request body
    const requestData: StoryRequest = await req.json();
    const { profileId, mode, selectedGenres, randomSeed } = requestData;

    // Check quota - can user generate a story?
    const { data: quotaCheck } = await supabase.rpc("can_generate_story", {
      p_user_id: user.id,
      p_profile_id: profileId,
    });

    if (!quotaCheck) {
      return new Response(
        JSON.stringify({
          error: "Daily generation limit reached (3 stories per day)",
        }),
        {
          status: 429,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    // Fetch child profile
    const { data: profile, error: profileError } = await supabase
      .from("child_profiles")
      .select("*")
      .eq("id", profileId)
      .eq("user_id", user.id)
      .single();

    if (profileError || !profile) {
      throw new Error("Profile not found");
    }

    // Fetch previous stories for feedback context (optional enhancement)
    const { data: previousStories } = await supabase
      .from("stories")
      .select("feedback_rating, genres")
      .eq("profile_id", profileId)
      .not("feedback_rating", "is", null)
      .order("created_at", { ascending: false })
      .limit(5);

    // Generate story prompt based on mode
    const prompt = generatePrompt(
      profile,
      mode,
      selectedGenres,
      previousStories
    );

    // Call Claude API
    const storyResponse = await callClaudeAPI(prompt, profile.age);

    // Parse Claude's response
    const story = parseClaudeResponse(storyResponse);

    // Increment generation count
    await supabase.rpc("increment_generation_count", {
      p_user_id: user.id,
      p_profile_id: profileId,
    });

    // Get updated quota status
    const { data: quotaStatus } = await supabase.rpc("get_quota_status", {
      p_user_id: user.id,
    });

    // Generate thumbnail (call thumbnail edge function)
    let thumbnailUrl = null;
    try {
      const thumbnailResponse = await fetch(
        `${SUPABASE_URL}/functions/v1/generate-thumbnail`,
        {
          method: "POST",
          headers: {
            Authorization: authHeader,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            synopsis: story.synopsis,
            childAge: profile.age,
          }),
        }
      );

      if (thumbnailResponse.ok) {
        const thumbnailData = await thumbnailResponse.json();
        thumbnailUrl = thumbnailData.url;
      }
    } catch (error) {
      console.error("Thumbnail generation failed:", error);
      // Continue without thumbnail
    }

    return new Response(
      JSON.stringify({
        title: story.title,
        content: story.content,
        synopsis: story.synopsis,
        genres: story.genres,
        thumbnailUrl,
        remainingRegenerations: quotaStatus?.[0]?.remaining_regenerations ?? 0,
        canAccept: quotaStatus?.[0]?.can_accept_story ?? false,
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({ error: error.message }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});

function generatePrompt(
  profile: ChildProfile,
  mode: string,
  selectedGenres?: string[],
  previousStories?: any[]
): string {
  const ageGroup = getAgeGroup(profile.age);
  const vocabularyLevel = getVocabularyLevel(profile.age);

  let genreContext = "";
  if (mode === "options" && selectedGenres && selectedGenres.length > 0) {
    genreContext = `The story should combine these genres: ${selectedGenres.join(", ")}.`;
  } else if (mode === "shock_me") {
    genreContext =
      "Surprise me with a creative combination of genres that would be exciting and age-appropriate.";
  } else {
    // Default mode - use favorite themes if available
    if (profile.favorite_themes && profile.favorite_themes.length > 0) {
      genreContext = `The child enjoys these themes: ${profile.favorite_themes.join(", ")}. Use these as inspiration.`;
    }
  }

  const feedbackContext = previousStories && previousStories.length > 0
    ? `Previous stories the child enjoyed had these genres: ${
      previousStories
        .filter((s) => s.feedback_rating >= 4)
        .map((s) => s.genres.join(", "))
        .join("; ")
    }.`
    : "";

  return `You are a creative children's storyteller. Generate a bedtime story for a ${profile.age}-year-old child named ${profile.name}.

STORY REQUIREMENTS:
- Age Group: ${ageGroup}
- Vocabulary Level: ${vocabularyLevel}
- Story Length: ${getStoryLength(profile.age)} words
- Tone: Calming, positive, suitable for bedtime
- ${genreContext}
- ${feedbackContext}

CONTENT SAFETY RULES (CRITICAL):
- NO violence, scary content, or nightmares
- NO inappropriate themes or language
- NO death, loss, or sad endings
- Focus on positive values: kindness, friendship, courage, curiosity
- Ensure age-appropriate complexity and themes
- Include a gentle, calming conclusion perfect for bedtime

OUTPUT FORMAT (JSON):
{
  "title": "Story title (max 50 characters)",
  "synopsis": "Brief 1-2 sentence summary",
  "content": "Full story text",
  "genres": ["Genre1", "Genre2", "Genre3"]
}

Generate a magical bedtime story now:`;
}

function getAgeGroup(age: number): string {
  if (age <= 3) return "Toddler (1-3 years)";
  if (age <= 5) return "Preschool (4-5 years)";
  if (age <= 8) return "Early Elementary (6-8 years)";
  return "Late Elementary (9-12 years)";
}

function getVocabularyLevel(age: number): string {
  if (age <= 3) return "Very simple words, repetition, sounds";
  if (age <= 5) return "Simple sentences, common words";
  if (age <= 8) return "Intermediate vocabulary, varied sentences";
  return "Advanced vocabulary, complex sentences";
}

function getStoryLength(age: number): string {
  if (age <= 3) return "100-200";
  if (age <= 5) return "200-400";
  if (age <= 8) return "400-600";
  return "600-800";
}

async function callClaudeAPI(prompt: string, age: number): Promise<string> {
  const response = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-api-key": CLAUDE_API_KEY!,
      "anthropic-version": "2023-06-01",
    },
    body: JSON.stringify({
      model: "claude-3-5-sonnet-20241022",
      max_tokens: age <= 5 ? 1500 : 3000,
      temperature: 0.8,
      messages: [
        {
          role: "user",
          content: prompt,
        },
      ],
    }),
  });

  if (!response.ok) {
    throw new Error(`Claude API error: ${response.statusText}`);
  }

  const data = await response.json();
  return data.content[0].text;
}

function parseClaudeResponse(response: string): {
  title: string;
  synopsis: string;
  content: string;
  genres: string[];
} {
  try {
    // Try to extract JSON from response
    const jsonMatch = response.match(/\{[\s\S]*\}/);
    if (jsonMatch) {
      const parsed = JSON.parse(jsonMatch[0]);
      return {
        title: parsed.title || "Untitled Story",
        synopsis: parsed.synopsis || "",
        content: parsed.content || response,
        genres: parsed.genres || ["Adventure"],
      };
    }
  } catch (e) {
    console.error("Failed to parse JSON response:", e);
  }

  // Fallback if JSON parsing fails
  return {
    title: "A Magical Bedtime Story",
    synopsis: "A wonderful tale for bedtime",
    content: response,
    genres: ["Adventure", "Fantasy"],
  };
}
