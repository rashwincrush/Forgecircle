// Deno Edge Function: google-calendar-integration
// Creates Google Calendar events with automatic Google Meet link generation for mentorship sessions
// Requires: GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, SUPABASE_URL, SUPABASE_ANON_KEY

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { getAppContext, hasAnyPermission, PERMISSIONS } from "../_shared/canonicalAuth.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") || Deno.env.get("SB_URL");
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SB_ANON_KEY");
const GOOGLE_CLIENT_ID = Deno.env.get("GOOGLE_CLIENT_ID");
const GOOGLE_CLIENT_SECRET = Deno.env.get("GOOGLE_CLIENT_SECRET");

// P1-SEC: SSRF protection — allowlist of valid Google API domains
const ALLOWED_GOOGLE_DOMAINS = new Set([
  'oauth2.googleapis.com',
  'www.googleapis.com',
  'accounts.google.com',
]);

function validateGoogleUrl(url: string): boolean {
  try {
    const parsed = new URL(url);
    return ALLOWED_GOOGLE_DOMAINS.has(parsed.hostname) && parsed.protocol === 'https:';
  } catch {
    return false;
  }
}

if (!SUPABASE_URL || !SUPABASE_ANON_KEY || !GOOGLE_CLIENT_ID || !GOOGLE_CLIENT_SECRET) {
  console.error("Missing required environment variables for google-calendar-integration function");
}

const supabase = createClient(SUPABASE_URL || "", SUPABASE_ANON_KEY || "", { db: { schema: 'public' } });

// Helper function to get fresh Google access token
async function getGoogleAccessToken(userId: string): Promise<string | null> {
  try {
    // Get user's Google OAuth tokens from Supabase auth
    const { data: { user }, error: userError } = await supabase.auth.admin.getUserById(userId);
    
    if (userError || !user) {
      console.error("Error fetching user:", userError);
      return null;
    }

    // Check if user has Google OAuth identity
    const googleIdentity = user.identities?.find(
      (identity: any) => identity.provider === 'google'
    );

    if (!googleIdentity) {
      console.error("User does not have Google OAuth identity");
      return null;
    }

    // P1-SEC: Read token from dedicated oauth_tokens table first (with fallback to identity_data for migration)
    const supabaseAdmin = createClient(
      SUPABASE_URL!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
      { db: { schema: 'public' } }
    );
    const { data: storedToken } = await supabaseAdmin
      .from("oauth_tokens")
      .select("access_token, refresh_token, expires_at")
      .eq("user_id", userId)
      .eq("provider", "google")
      .single();

    let accessToken: string | null = storedToken?.access_token || googleIdentity.identity_data?.access_token;
    let refreshToken: string | null = storedToken?.refresh_token || googleIdentity.identity_data?.refresh_token;
    const expiresAt = storedToken?.expires_at
      ? new Date(storedToken.expires_at).getTime()
      : googleIdentity.identity_data?.expires_at;

    // If token is expired or will expire soon, refresh it
    if (!accessToken || (expiresAt && Date.now() >= expiresAt - 60000)) {

      if (!refreshToken) {
        console.error("No refresh token available");
        return null;
      }

      // Refresh the token
      // P1-SEC: Validate Google OAuth endpoint before fetching (SSRF defense)
      const tokenUrl = "https://oauth2.googleapis.com/token";
      if (!validateGoogleUrl(tokenUrl)) {
        console.error("Invalid Google OAuth URL");
        return null;
      }
      const tokenResponse = await fetch(tokenUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
        },
        body: new URLSearchParams({
          client_id: GOOGLE_CLIENT_ID!,
          client_secret: GOOGLE_CLIENT_SECRET!,
          refresh_token: refreshToken,
          grant_type: "refresh_token",
        }),
      });

      const tokenData = await tokenResponse.json();
      
      if (tokenData.error) {
        console.error("Error refreshing token:", tokenData);
        return null;
      }

      accessToken = tokenData.access_token;

      // Persist the refreshed token to the dedicated oauth_tokens table
      // (P1-SEC: no longer stored in auth.users.app_metadata)
      try {
        const supabaseAdmin = createClient(
          SUPABASE_URL!,
          Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
          { db: { schema: 'public' } }
        );
        await supabaseAdmin
          .from("oauth_tokens")
          .upsert({
            user_id: userId,
            provider: "google",
            access_token: tokenData.access_token,
            refresh_token: refreshToken,
            expires_at: new Date(Date.now() + (tokenData.expires_in || 3600) * 1000).toISOString(),
            scope: googleIdentity.identity_data?.scope || null,
            updated_at: new Date().toISOString(),
          }, { onConflict: "user_id,provider" });
        console.log(`[google-calendar] Refreshed and persisted token for user ${userId}`);
      } catch (persistErr) {
        console.warn(`[google-calendar] Token refresh succeeded but persistence failed:`, persistErr);
        // Continue with the fresh token even if persistence fails
      }
    }

    return accessToken;
  } catch (error) {
    console.error("Error getting Google access token:", error);
    return null;
  }
}

// Helper function to create Google Calendar event with Meet link
async function createCalendarEventWithMeet(
  accessToken: string,
  mentorEmail: string,
  menteeEmail: string,
  startTime: string,
  endTime: string,
  timezone: string,
  summary: string
): Promise<{ meetLink: string; eventId: string } | null> {
  try {
    const requestId = crypto.randomUUID();
    
    const eventData = {
      summary: summary,
      start: {
        dateTime: startTime,
        timeZone: timezone,
      },
      end: {
        dateTime: endTime,
        timeZone: timezone,
      },
      attendees: [
        { email: mentorEmail },
        { email: menteeEmail },
      ],
      conferenceDataVersion: 1,
      conferenceData: {
        createRequest: {
          conferenceSolutionKey: {
            type: "hangoutsMeet",
          },
          requestId: requestId,
        },
      },
    };

    // P1-SEC: Validate Google Calendar API endpoint before fetching (SSRF defense)
    const calendarUrl = "https://www.googleapis.com/calendar/v3/calendars/primary/events?conferenceDataVersion=1&sendUpdates=all";
    if (!validateGoogleUrl(calendarUrl)) {
      throw new Error("Invalid Google Calendar API URL");
    }
    const response = await fetch(
      calendarUrl,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(eventData),
      }
    );

    const responseData = await response.json();

    if (!response.ok) {
      console.error("Error creating calendar event:", responseData);
      return null;
    }

    return {
      meetLink: responseData.hangoutLink,
      eventId: responseData.id,
    };
  } catch (error) {
    console.error("Error creating calendar event:", error);
    return null;
  }
}

serve(async (req) => {
  try {
    // Handle CORS preflight
    if (req.method === "OPTIONS") {
      return handleOptionsRequest(req);
    }

    // Fail fast if env vars are missing
    if (!SUPABASE_URL || !SUPABASE_ANON_KEY || !GOOGLE_CLIENT_ID || !GOOGLE_CLIENT_SECRET) {
      return new Response(
        JSON.stringify({ error: "Server misconfigured" }),
        { status: 500, headers: { ...corsHeaders(req), "Content-Type": "application/json" } }
      );
    }

    if (req.method !== "POST") {
      return new Response(
        JSON.stringify({ error: "Method not allowed" }),
        { status: 405, headers: { "Content-Type": "application/json" } }
      );
    }

    // Get authorization header
    const authHeader = req.headers.get("authorization");
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: "Missing authorization header" }),
        { status: 401, headers: { "Content-Type": "application/json" } }
      );
    }

    // Parse request body
    const {
      mentorship_request_id,
      mentor_email,
      mentee_email,
      scheduled_start_time,
      scheduled_end_time,
      timezone = "Asia/Kolkata",
    } = await req.json();

    // Validate inputs
    if (!mentorship_request_id || !mentor_email || !mentee_email || !scheduled_start_time || !scheduled_end_time) {
      return new Response(
        JSON.stringify({ error: "Missing required fields" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // Create a user-scoped client for auth and canonical permission checks
    const userClient = createClient(SUPABASE_URL!, SUPABASE_ANON_KEY!, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } },
    });

    // Get user ID from JWT
    const { data: { user }, error: authError } = await userClient.auth.getUser();
    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: "Invalid authorization token" }),
        { status: 401, headers: { "Content-Type": "application/json" } }
      );
    }

    // Rate limit: 5 calendar creations per user per minute
    const rateLimited = await checkRateLimit('google-calendar-integration', user.id, 5);
    if (!rateLimited.allowed) {
      return new Response(
        JSON.stringify({ error: 'Rate limit exceeded' }),
        {
          status: 429,
          headers: { ...corsHeaders(req), 'Content-Type': 'application/json', 'Retry-After': '60' },
        }
      );
    }

    // FC-SEC-P1: Verify the caller is authorized to create a calendar event for
    // this mentorship session. The caller must be the mentor for the request or have
    // tenant mentorship/event management permission.
    // This prevents any authenticated user from creating calendar events for sessions they
    // are not a party to.
    const supabaseAdmin = createClient(
      SUPABASE_URL!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
      { db: { schema: 'public' } }
    );

    const { data: mentorshipRow, error: mentorshipError } = await supabaseAdmin
      .from("mentorship_requests")
      .select("mentor_id, mentee_id, tenant_id")
      .eq("id", mentorship_request_id)
      .single();

    if (mentorshipError || !mentorshipRow) {
      return new Response(
        JSON.stringify({ error: "Mentorship request not found" }),
        { status: 404, headers: { "Content-Type": "application/json", ...corsHeaders(req) } }
      );
    }

    const ctx = await getAppContext(userClient);
    const sameTenant =
      ctx?.active_tenant_id === mentorshipRow.tenant_id ||
      ctx?.tenant_roles?.some((m) => m.is_active && m.tenant_id === mentorshipRow.tenant_id);
    const isCallerAdmin = sameTenant && hasAnyPermission(ctx, [PERMISSIONS.tenant.mentorship, PERMISSIONS.tenant.eventsCreate]);
    const isCallerMentor = mentorshipRow.mentor_id === user.id;

    if (!isCallerMentor && !isCallerAdmin) {
      return new Response(
        JSON.stringify({ error: "Forbidden: only the mentor can create calendar events for this session" }),
        { status: 403, headers: { "Content-Type": "application/json", ...corsHeaders(req) } }
      );
    }

    // Get Google access token
    const accessToken = await getGoogleAccessToken(user.id);
    
    if (!accessToken) {
      return new Response(
        JSON.stringify({ error: "Failed to get Google access token. Please connect your Google account." }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // Create calendar event with Meet link
    const calendarResult = await createCalendarEventWithMeet(
      accessToken,
      mentor_email,
      mentee_email,
      scheduled_start_time,
      scheduled_end_time,
      timezone,
      "Mentorship Video Session"
    );

    if (!calendarResult) {
      return new Response(
        JSON.stringify({ error: "Failed to create Google Calendar event" }),
        { status: 500, headers: { "Content-Type": "application/json" } }
      );
    }

    // Update mentorship request with Google Meet details
    const { error: updateError } = await userClient
      .from("mentorship_requests")
      .update({
        google_meet_link: calendarResult.meetLink,
        google_calendar_event_id: calendarResult.eventId,
        updated_at: new Date().toISOString(),
      })
      .eq("id", mentorship_request_id);

    if (updateError) {
      console.error("Error updating mentorship request:", updateError);
      return new Response(
        JSON.stringify({ 
          error: "Failed to update mentorship request",
          meetLink: calendarResult.meetLink,
          eventId: calendarResult.eventId,
        }),
        { status: 500, headers: { "Content-Type": "application/json" } }
      );
    }

    return new Response(
      JSON.stringify({
        success: true,
        meetLink: calendarResult.meetLink,
        eventId: calendarResult.eventId,
        message: "Google Calendar event created with Meet link",
      }),
      {
        status: 200,
        headers: {
          "Content-Type": "application/json",
          ...corsHeaders(req),
        }
      }
    );
  } catch (error) {
    console.error("google-calendar-integration error:", error);
    return new Response(
      JSON.stringify({ error: "Internal server error" }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }
});
