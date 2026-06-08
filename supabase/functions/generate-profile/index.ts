import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  try {
    const { name, batchYear, department } = await req.json();

    if (!name || !department) {
      return new Response(
        JSON.stringify({ fallback: true, message: "Name and department are required." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const apiKey = Deno.env.get("GROQ_API_KEY");
    const prompt = `You are a professional profile writer for Indian college students and alumni. Write a LinkedIn-style profile for this person.

Name: ${name}
Graduation Year / Batch: ${batchYear ?? "Recent graduate"}
Department / Field: ${department}

Return ONLY valid JSON. No markdown. No explanation:
{
  "headline": "<Professional headline, 8-12 words. Example: 'Mechanical Engineering Graduate | Class of 2024 | Aspiring Product Engineer'>",
  "bio": "<Exactly 3 sentences. Sentence 1: academic background and department. Sentence 2: interests and strengths. Sentence 3: career aspiration and what they bring to the professional world.>",
  "suggestedSkills": ["<skill 1>", "<skill 2>", "<skill 3>", "<skill 4>", "<skill 5>", "<skill 6>", "<skill 7>", "<skill 8>"]
}

Rules:
- Headline must sound professional, not generic. Include batch year if provided.
- Bio must be first-person. Warm but professional tone.
- Skills must be realistic for someone from this department. Include both technical and soft skills.
- Never fabricate specific company names, project names, or achievements.
- If department is engineering: include relevant technical skills (e.g., CAD, MATLAB, or programming based on branch)
- If department is management: include skills like project management, communication, analysis
- suggestedSkills: exactly 6-8 items, mix of technical and interpersonal`;

    const res = await fetch("https://api.groq.com/openai/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "llama-3.1-8b-instant",
        messages: [{ role: "user", content: prompt }],
        temperature: 0.5,
        max_tokens: 400,
      }),
    });

    const data = await res.json();
    const content = data.choices?.[0]?.message?.content ?? "{}";
    const cleaned = content.replace(/```json\n?/gi, "").replace(/```\n?/gi, "").trim();
    const result = JSON.parse(cleaned);

    // Log successful generation to ai_usage_logs
    try {
      const supabase = createClient(
        Deno.env.get("SUPABASE_URL")!,
        Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
      );
      
      await supabase.from("ai_usage_logs").insert({
        feature: "generate_profile",
        action: "generate",
        model_used: "llama-3.1-8b-instant",
        status: "success",
        metadata: {
          name: name,
          department: department,
        },
      }).catch(() => {
        // Silently fail if logging fails — don't break the feature
      });
    } catch (_err) {
      // Ignore logging errors
    }

    return new Response(JSON.stringify(result), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });

  } catch (error) {
    console.error("generate-profile error:", error);
    
    // Log the error
    try {
      const supabase = createClient(
        Deno.env.get("SUPABASE_URL")!,
        Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
      );
      
      await supabase.from("ai_usage_logs").insert({
        feature: "generate_profile",
        action: "generate",
        model_used: "llama-3.1-8b-instant",
        status: "error",
        error_message: error instanceof Error ? error.message : String(error),
      }).catch(() => {});
    } catch (_) {}
    
    return new Response(
      JSON.stringify({ fallback: true, message: "Profile generation failed. Fill in manually." }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
