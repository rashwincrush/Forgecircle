// STATUS: ON HOLD — Phase 3: Career Transition Coach (deferred)
// DO NOT wire to any UI. Backend only.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { callLLM } from '../_shared/llmProxy.ts';
import { redactFreeText } from '../_shared/pii.ts';

interface UserProfile {
  id: string;
  email: string;
  full_name: string | null;
  role: string;
  expected_graduation_year: number;
}

interface JobAlert {
  id: string;
  alert_name: string;
  keywords: string[] | null;
  location: string | null;
  job_type: string | null;
  experience_level: string | null;
  min_salary: number | null;
  max_salary: number | null;
}

interface TransitionSuggestion {
  alert_id: string;
  current_keywords: string[];
  suggested_keywords: string[];
  current_experience_level: string | null;
  suggested_experience_level: string;
  current_min_salary: number | null;
  current_max_salary: number | null;
  suggested_min_salary: number;
  suggested_max_salary: number;
  reasoning: string;
}

interface GroqResult {
  suggestions: {
    keywords: string[];
    experience_level: string;
    min_salary: number;
    max_salary: number;
    reasoning: string;
  };
}

Deno.serve(async (req: Request) => {
  // Only allow POST requests
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' }
    });
  }

  // FC-SEC-P1: Only callable by Supabase cron or with CRON_SECRET.
  // This function mass-converts students to alumni — must not be publicly callable.
  const cronSecret = Deno.env.get('CRON_SECRET');
  const reqSecret = req.headers.get('x-cron-secret') || '';
  const isSupabaseCron = req.headers.get('x-supabase-cron') === '1';

  if (!isSupabaseCron && (!cronSecret || reqSecret !== cronSecret)) {
    return new Response(JSON.stringify({ error: 'Forbidden: cron-only endpoint' }), {
      status: 403,
      headers: { 'Content-Type': 'application/json' }
    });
  }

  // Rate limit: 1 batch per minute (cron function, no user ID — use fixed key)
  const limit = await checkRateLimit('graduation-transition-agent', 'cron-batch', 1);
  if (!limit.allowed) {
    return new Response(JSON.stringify({ error: 'Rate limit exceeded. Only one batch run per minute.' }), {
      status: 429,
      headers: { 'Content-Type': 'application/json' }
    });
  }

  try {
    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseServiceKey, { db: { schema: 'public' } });

    console.log('Starting graduation transition agent...');

    const currentYear = new Date().getFullYear();
    console.log(`Checking for students graduating in ${currentYear}...`);

    // Find students who graduated this year
    // P0-SEC: Data minimization — only select fields needed for transition logic
    const { data: graduatedStudents, error: studentsError } = await supabase
      .from('profiles')
      .select('id, expected_graduation_year, tenant_memberships!inner(tenant_role)')
      .eq('tenant_memberships.tenant_role', 'student')
      .eq('expected_graduation_year', currentYear);

    if (studentsError) {
      console.error('Error fetching graduated students:', studentsError);
      return new Response(JSON.stringify({ error: 'Failed to fetch students' }), { 
        status: 500,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    if (!graduatedStudents || graduatedStudents.length === 0) {
      console.log('No graduated students found');
      return new Response(JSON.stringify({ 
        message: 'No graduated students to process',
        processed: 0 
      }), { 
        status: 200,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    console.log(`Found ${graduatedStudents.length} graduated students`);

    let totalSuggestionsCreated = 0;

    for (const student of graduatedStudents) {
      // Redact email in logs — log only user ID for correlation
      console.log(`Processing student: ${student.id}`);

      // Fetch student's job alerts
      // P0-SEC: Data minimization — select only fields needed for transition suggestion
      const { data: rawAlerts, error: alertsError } = await supabase
        .from('job_alerts')
        .select('id, name, criteria')
        .eq('user_id', student.id)
        .eq('is_active', true);

      if (alertsError) {
        console.error(`Error fetching alerts for ${student.id}:`, alertsError);
        continue;
      }

      if (!rawAlerts || rawAlerts.length === 0) {
        console.log(`No active alerts for ${student.id}`);
        continue;
      }

      const alerts = rawAlerts.map((a: any) => {
        const c = a.criteria || {};
        return {
          id: a.id,
          alert_name: a.name,
          keywords: c.keywords || [],
          location: c.location,
          job_type: c.job_type,
          experience_level: c.experience_level,
          min_salary: c.min_salary,
          max_salary: c.max_salary,
        };
      });

      console.log(`Found ${alerts.length} alerts for ${student.id}`);

      for (const alert of alerts) {
        try {
          // Check if suggestion already exists for this alert
          const { data: existing } = await supabase
            .from('alert_transition_suggestions')
            .select('id')
            .eq('alert_id', alert.id)
            .eq('status', 'pending')
            .single();

          if (existing) {
            console.log(`Suggestion already exists for alert ${alert.id}`);
            continue;
          }

          // Call Groq API for transition suggestions
          const suggestionResult = await generateTransitionSuggestion(alert);
          
          if (!suggestionResult) {
            console.log(`Failed to generate suggestion for alert ${alert.id}`);
            continue;
          }

          // Save suggestion to database
          const { error: insertError } = await supabase
            .from('alert_transition_suggestions')
            .insert({
              user_id: student.id,
              alert_id: alert.id,
              current_keywords: alert.keywords || [],
              suggested_keywords: suggestionResult.suggestions.keywords,
              current_experience_level: alert.experience_level,
              suggested_experience_level: suggestionResult.suggestions.experience_level,
              current_min_salary: alert.min_salary,
              current_max_salary: alert.max_salary,
              suggested_min_salary: suggestionResult.suggestions.min_salary,
              suggested_max_salary: suggestionResult.suggestions.max_salary,
              reasoning: suggestionResult.suggestions.reasoning,
              status: 'pending',
              created_at: new Date().toISOString(),
            });

          if (insertError) {
            console.error('Error inserting suggestion:', insertError);
            continue;
          }

          totalSuggestionsCreated++;
          console.log(`Created transition suggestion for alert ${alert.id}`);
        } catch (error) {
          console.error('Error processing alert:', error);
          continue;
        }
      }

      // Update student tenant role to alumni
      const { error: updateError } = await supabase
        .from('tenant_memberships')
        .update({ tenant_role: 'alumni' })
        .eq('user_id', student.id)
        .eq('tenant_role', 'student');

      if (updateError) {
        console.error(`Error updating role for ${student.id}:`, updateError);
      } else {
        console.log(`Updated ${student.id} role to alumni`);
      }
    }

    console.log(`Processing complete. Created ${totalSuggestionsCreated} suggestions.`);

    return new Response(JSON.stringify({ 
      message: 'Graduation transition processing complete',
      processed: graduatedStudents.length,
      suggestions_created: totalSuggestionsCreated
    }), { 
      status: 200,
      headers: { 'Content-Type': 'application/json' }
    });

  } catch (error) {
    console.error('Error in graduation-transition-agent:', error);
    return new Response(JSON.stringify({ error: 'Failed to process graduation transitions. Please try again later.' }), { 
      status: 500,
      headers: { 'Content-Type': 'application/json' }
    });
  }
});

async function generateTransitionSuggestion(alert: JobAlert): Promise<GroqResult | null> {
  const systemPrompt = `You are a career transition assistant helping new graduates update their job search criteria.
The user has just graduated and needs to transition from student-oriented job alerts to professional job alerts.

Return ONLY a valid JSON object with this exact structure:
{
  "suggestions": {
    "keywords": ["keyword1", "keyword2", "keyword3"],
    "experience_level": "entry" | "mid" | "senior",
    "min_salary": number (in LPA, typically 3-6 for freshers),
    "max_salary": number (in LPA, typically 6-10 for freshers),
    "reasoning": "one-line explanation of the changes"
  }
}

Guidelines:
- Remove student/internship-specific terms: "Intern", "Trainee", "Summer Intern", "Winter Intern"
- Add professional terms: "Fresher", "Entry Level", "Junior", "Associate"
- Update experience level from "intern" to "entry"
- Increase salary range by ~30% from current (min 3 LPA, max 10 LPA for freshers)
- Keep location and job_type the same
- Be specific with 3-5 relevant keywords`;

  // P0-SEC: Redact PII from free text before sending to LLM
  const userPrompt = `Current Job Alert:
- Alert Name: ${redactFreeText(alert.alert_name)}
- Current Keywords: ${alert.keywords?.map(redactFreeText).join(', ') || 'None'}
- Current Experience Level: ${alert.experience_level || 'Not specified'}
- Current Salary Range: ${alert.min_salary || 'Not specified'} - ${alert.max_salary || 'Not specified'} LPA
- Location: ${redactFreeText(alert.location) || 'Not specified'}
- Job Type: ${alert.job_type || 'Not specified'}

The user has just graduated. Suggest updated job alert criteria for a fresh graduate.
Return ONLY the JSON object.`;

  try {
    // P0-SEC: Use centralized llmProxy with circuit breaker + provider fallback
    const result = await callLLM({
      feature: 'graduation-transition',
      userId: 'cron',
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userPrompt },
      ],
      jsonMode: true,
      maxTokens: 300,
      temperature: 0.3,
    });

    // P2-SEC: Log fallback usage for monitoring instead of silent failure
    if (result.fallbackUsed || !result.raw) {
      console.warn(`[graduation-transition] LLM fallback used for transition suggestion`);
      return null;
    }

    const cleaned = result.raw.replace(/^```json\s*/i, '').replace(/^```\s*/i, '').replace(/\s*```$/i, '').trim();
    const parsed = JSON.parse(cleaned);
    return parsed as GroqResult;
  } catch (error) {
    console.error('Error calling LLM:', error);
    return null;
  }
}
