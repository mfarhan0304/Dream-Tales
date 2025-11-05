// Supabase Edge Function: generate-thumbnail
// Generates story thumbnails using Google Imagen (Banana) or alternative image generation API

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const IMAGE_API_KEY = Deno.env.get("IMAGE_API_KEY"); // Google Banana or alternative
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

interface ThumbnailRequest {
  synopsis: string;
  childAge: number;
}

serve(async (req) => {
  const corsHeaders = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers":
      "authorization, x-client-info, apikey, content-type",
  };

  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Verify user authentication
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      throw new Error("Missing authorization header");
    }

    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
    const token = authHeader.replace("Bearer ", "");
    const {
      data: { user },
      error: authError,
    } = await supabase.auth.getUser(token);

    if (authError || !user) {
      throw new Error("Unauthorized");
    }

    const { synopsis, childAge }: ThumbnailRequest = await req.json();

    // Generate image prompt
    const imagePrompt = generateImagePrompt(synopsis, childAge);

    // Call image generation API
    // NOTE: Replace with actual Google Banana API or alternative
    const imageUrl = await generateImage(imagePrompt);

    // Optionally: Upload to Supabase Storage
    // const storageUrl = await uploadToStorage(imageUrl, user.id);

    return new Response(
      JSON.stringify({
        url: imageUrl,
        prompt: imagePrompt,
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (error) {
    console.error("Thumbnail generation error:", error);
    return new Response(
      JSON.stringify({ error: error.message }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});

function generateImagePrompt(synopsis: string, childAge: number): string {
  // Create child-friendly, whimsical image prompt
  const style = childAge <= 5
    ? "cute, colorful, simple illustration style, bright colors"
    : "whimsical illustration, detailed, vibrant colors, storybook style";

  const safetyModifiers =
    "child-friendly, wholesome, magical, gentle, appropriate for children";

  return `${synopsis}. ${style}, ${safetyModifiers}, high quality illustration, no text`;
}

async function generateImage(prompt: string): Promise<string> {
  // PLACEHOLDER IMPLEMENTATION
  // Replace with actual Google Banana API call or alternative image generation service

  // Example structure for Google Imagen API:
  /*
  const response = await fetch('https://imagen.googleapis.com/v1/images:generate', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${IMAGE_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      prompt: prompt,
      numberOfImages: 1,
      aspectRatio: '16:9',
      safeguards: 'strict',
      style: 'illustration',
    }),
  });

  const data = await response.json();
  return data.images[0].url;
  */

  // For now, return a placeholder
  console.log("Image generation prompt:", prompt);

  // Temporary: Use a placeholder image service
  const encodedPrompt = encodeURIComponent(prompt.substring(0, 100));
  return `https://source.unsplash.com/800x600/?children,illustration&sig=${
    Math.random()
  }`;
}

async function uploadToStorage(
  imageUrl: string,
  userId: string
): Promise<string> {
  // Download image from URL
  const imageResponse = await fetch(imageUrl);
  const imageBlob = await imageResponse.blob();

  // Upload to Supabase Storage
  const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
  const fileName = `${userId}/${Date.now()}-thumbnail.jpg`;

  const { data, error } = await supabase.storage
    .from("story-thumbnails")
    .upload(fileName, imageBlob, {
      contentType: "image/jpeg",
      cacheControl: "3600",
    });

  if (error) {
    throw new Error(`Storage upload failed: ${error.message}`);
  }

  // Get public URL
  const { data: urlData } = supabase.storage
    .from("story-thumbnails")
    .getPublicUrl(fileName);

  return urlData.publicUrl;
}
