// AI Edge Function — deployment marker v1.0.0 (2026-06-24)
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { validateApiVersion } from "../_shared/apiVersion.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequest } from "../_shared/requestValidation.ts";
import { validateRequiredFields } from "../_shared/responseHelpers.ts";
import { redactName } from "../_shared/pii.ts";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";

serve(async (req) => {
  if (req.method === "OPTIONS") return handleOptionsRequest(req);

  // P1-SEC: Validate Content-Type and body size
  const validationError = validateRequest(req);
  if (validationError) return validationError;

  // P2-CONTRACT: Validate X-API-Version header against api_versions.
  const versionError = await validateApiVersion(req);
  if (versionError) return versionError;

  try {
    const { name, batchYear, department } = await req.json();

    if (!name || !department) {
      return new Response(
        JSON.stringify({ fallback: true, message: "Name and department are required." }),
        { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } }
      );
    }

    // Input length limits to mitigate prompt injection and abuse
    const sanitizedInputName = String(name).slice(0, 200);
    const sanitizedDepartment = String(department).slice(0, 200);
    const sanitizedBatchYear = batchYear ? String(batchYear).slice(0, 20) : null;

    // Extract user ID from auth if available. Onboarding may be anonymous,
    // so this is optional and only used for rate-limiting/logging.
    let userId: string | null = null;
    const authHeader = req.headers.get("Authorization");
    if (authHeader?.startsWith("Bearer ")) {
      try {
        const supabaseUser = createClient(
          Deno.env.get("SUPABASE_URL")!,
          Deno.env.get("SUPABASE_ANON_KEY")!,
          {
            db: { schema: 'public' },
            auth: { persistSession: false, autoRefreshToken: false },
            global: { headers: { Authorization: authHeader } },
          }
        );
        const { data: { user } } = await supabaseUser.auth.getUser();
        userId = user?.id ?? null;
      } catch {
        userId = null;
      }
    }

    if (userId) {
      const limit = await checkRateLimit("generate-profile", userId, 10);
      if (!limit.allowed) {
        return new Response(
          JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }),
          { status: 429, headers: { ...corsHeaders(req), "Content-Type": "application/json" } }
        );
      }
    } else {
      // Anonymous (pre-signup onboarding) — rate limit by IP to prevent abuse
      const clientIp = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() || "anonymous";
      const limit = await checkRateLimit("generate-profile-anon", clientIp, 5);
      if (!limit.allowed) {
        return new Response(
          JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }),
          { status: 429, headers: { ...corsHeaders(req), "Content-Type": "application/json" } }
        );
      }
    }

    const redactedName = redactName(sanitizedInputName);

    const messages: LLMMessage[] = [
      {
        role: "user",
        content: `You are a professional profile writer for Indian college students and alumni. Write a LinkedIn-style profile for this person.

Profile Subject: ${redactedName}
Graduation Year / Batch: ${sanitizedBatchYear ?? "Recent graduate"}
Department / Field: ${sanitizedDepartment}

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
- suggestedSkills: exactly 6-8 items, mix of technical and interpersonal`,
      },
    ];

    const result = await callLLM({
      feature: "generate-profile",
      messages,
      userId,
      jsonMode: true,
    });

    if (!result.parsedJson) {
      throw new Error("AI response was not valid JSON");
    }

    if (!validateRequiredFields(result.parsedJson, ["headline", "bio", "suggestedSkills"])) {
      throw new Error("AI response missing required fields");
    }

    const output = {
      headline: result.parsedJson.headline,
      bio: result.parsedJson.bio,
      suggestedSkills: Array.isArray(result.parsedJson.suggestedSkills)
        ? result.parsedJson.suggestedSkills
        : [],
      _meta: {
        source: result.fallbackUsed ? "fallback" : "ai",
        provider: result.provider,
        model: result.model,
      },
    };

    return new Response(JSON.stringify(output), {
      headers: { ...corsHeaders(req), "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("generate-profile error:", error);
    return new Response(
      JSON.stringify({ fallback: true, message: "Profile generation failed. Fill in manually." }),
      { status: 500, headers: { ...corsHeaders(req), "Content-Type": "application/json" } }
    );
  }
});
