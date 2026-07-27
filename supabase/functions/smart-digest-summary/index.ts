// AI Edge Function — smart-digest-summary
// Summarizes a user's notifications into a concise daily digest.
// Created: 2026-07-16 — completes the 6th AI feature (smart-digest-summary).
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { redactObject } from "../_shared/pii.ts";
import { validateRequiredFields } from "../_shared/responseHelpers.ts";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";

// FC-SEC-P1: Verify the caller's JWT
async function verifyCaller(req: Request, supabaseUrl: string, anonKey: string) {
  const authHeader = req.headers.get('authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return { authorized: false, status: 401, error: 'Authentication required' };
  }
  const token = authHeader.replace('Bearer ', '');
  const supabase = createClient(supabaseUrl, anonKey, { db: { schema: 'public' } });
  const { data: { user }, error: authError } = await supabase.auth.getUser(token);
  if (authError || !user) {
    return { authorized: false, status: 401, error: 'Invalid or expired session' };
  }
  return { authorized: true, user };
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return handleOptionsRequest(req);

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

    const authResult = await verifyCaller(req, supabaseUrl, anonKey);
    if (!authResult.authorized) {
      return new Response(JSON.stringify({ fallback: true, message: authResult.error }), {
        status: authResult.status, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const userId = authResult.user!.id;

    // Rate limit: max 3 digest requests/minute per user
    const limit = await checkRateLimit('smart-digest-summary', userId, 3);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }), {
        status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(supabaseUrl, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, { db: { schema: 'public' } });

    // Fetch unread notifications from the last 24 hours
    const oneDayAgo = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
    const { data: notifications, error: notifErr } = await supabase
      .from('notifications')
      .select('type, title, body, created_at, is_read')
      .eq('user_id', userId)
      .gte('created_at', oneDayAgo)
      .order('created_at', { ascending: false })
      .limit(50);

    if (notifErr) throw notifErr;

    if (!notifications || notifications.length === 0) {
      return new Response(JSON.stringify({
        success: true,
        digest: {
          summary: "You're all caught up! No new notifications in the last 24 hours.",
          highlights: [],
          actionItems: [],
          unreadCount: 0,
        },
        _meta: { source: 'ai', provider: 'none', model: 'none' },
      }), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
    }

    const unreadCount = notifications.filter(n => !n.is_read).length;

    // Build a compact representation for the LLM — redact PII from notification content
    const compactNotifs = notifications.map(n => redactObject({
      type: n.type,
      title: n.title,
      read: n.is_read,
      time: n.created_at,
    }));

    const messages: LLMMessage[] = [
      {
        role: 'user',
        content: `You are a notification digest assistant for an alumni networking platform.
Summarize the user's notifications from the last 24 hours into a concise, scannable digest.

Return STRICT JSON only (no markdown):
{
  "summary": "1-2 sentence overview of what happened",
  "highlights": ["key event 1", "key event 2"],
  "actionItems": ["action needed 1", "action needed 2"],
  "categories": {
    "messages": 0,
    "jobs": 0,
    "events": 0,
    "mentorship": 0,
    "other": 0
  }
}

Rules:
- summary: friendly, concise, mention if there are urgent items
- highlights: 2-4 most important notifications (not all of them)
- actionItems: things the user needs to do (e.g., "Reply to 2 messages", "Review 1 job application")
- categories: count of notifications by type. Use "other" for anything that doesn't fit.
- Never include personal names or PII in the digest
- If all notifications are read, mention that in the summary

Notifications (${notifications.length} total, ${unreadCount} unread):
${JSON.stringify(compactNotifs)}`,
      },
    ];

    const result = await callLLM({
      feature: 'smart-digest-summary',
      messages,
      userId,
      jsonMode: true,
      maxTokens: 800,
    });

    if (!result.parsedJson || !validateRequiredFields(result.parsedJson, ['summary', 'highlights', 'actionItems'])) {
      throw new Error('AI response was not valid JSON or missing required fields');
    }

    const output = {
      success: true,
      digest: {
        summary: result.parsedJson.summary || `You have ${notifications.length} notifications (${unreadCount} unread).`,
        highlights: Array.isArray(result.parsedJson.highlights) ? result.parsedJson.highlights : [],
        actionItems: Array.isArray(result.parsedJson.actionItems) ? result.parsedJson.actionItems : [],
        categories: result.parsedJson.categories || {},
        unreadCount,
        totalCount: notifications.length,
      },
      _meta: {
        source: result.fallbackUsed ? 'fallback' : 'ai',
      },
    };

    return new Response(JSON.stringify(output), {
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  } catch (error) {
    console.error('smart-digest-summary error:', error);
    return new Response(JSON.stringify({
      fallback: true,
      message: 'Could not generate digest right now. Check your notifications directly.',
    }), {
      status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
});
