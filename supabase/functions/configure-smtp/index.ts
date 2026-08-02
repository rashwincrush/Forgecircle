import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders, handleOptionsRequest } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { validateRequest } from '../_shared/requestValidation.ts';
import { getAppContext, hasAnyPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

serve(async (req: Request) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return handleOptionsRequest(req);
  }

  // P1-SEC: Validate Content-Type and body size
  const validationError = validateRequest(req);
  if (validationError) return validationError;

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY');

  if (!supabaseUrl || !serviceRoleKey || !supabaseAnonKey) {
    return new Response(
      JSON.stringify({ error: 'Server misconfigured' }),
      { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }

  // Get user from auth header using a JWT-carrying user-scoped client.
  const authHeader = req.headers.get('Authorization') || req.headers.get('authorization');
  if (!authHeader || !authHeader.toLowerCase().startsWith('bearer ')) {
    return new Response(
      JSON.stringify({ error: 'Missing authorization header' }),
      { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }

  const supabaseUser = createClient(supabaseUrl, supabaseAnonKey, {
    db: { schema: 'public' },
    auth: { persistSession: false },
    global: { headers: { Authorization: authHeader } },
  });
  const { data: { user }, error: authError } = await supabaseUser.auth.getUser();

  if (authError || !user) {
    return new Response(
      JSON.stringify({ error: 'Invalid authorization token' }),
      { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }

  // Canonical authorization: tenant-scoped settings management or platform tenant management.
  const ctx = await getAppContext(supabaseUser);
  if (!hasAnyPermission(ctx, [PERMISSIONS.tenant.settings, PERMISSIONS.platform.tenants])) {
    return new Response(
      JSON.stringify({ error: 'Only administrators can configure SMTP settings' }),
      { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }

  // P2-SEC: Resolve tenant_id from the canonical context — the RPC uses this to scope SMTP settings
  const tenantId = ctx?.active_tenant_id ?? null;

  const supabase = createClient(supabaseUrl, serviceRoleKey, { db: { schema: 'public' } });

  // GET: Fetch current SMTP settings
  if (req.method === 'GET') {
    try {
      const { data: settings, error } = await supabase.rpc('get_active_smtp_settings', {
        p_tenant_id: tenantId,
      });

      if (error) {
        console.error('Failed to fetch SMTP settings:', error);
        return new Response(
          JSON.stringify({ error: 'Failed to fetch SMTP settings' }),
          { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
        );
      }

      return new Response(
        JSON.stringify({ settings }),
        { status: 200, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    } catch (error) {
      console.error('Failed to fetch SMTP settings:', error);
      return new Response(
        JSON.stringify({ error: 'Failed to fetch SMTP settings' }),
        { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }
  }

  // POST: Configure SMTP settings
  if (req.method === 'POST') {
    try {
      // Rate limit: 5 config changes per admin per minute
      const limit = await checkRateLimit('configure-smtp', user.id, 5);
      if (!limit.allowed) {
        return new Response(
          JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }),
          { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
        );
      }

      const body = await req.json();
      const { 
        provider_name,
        is_active = true,
        smtp_host,
        smtp_port,
        smtp_username,
        smtp_password,
        use_tls = true,
        from_email,
        from_name,
        reply_to_email,
        api_key,
        webhook_secret,
        daily_limit = 1000,
        rate_limit_per_second = 10
      } = body;

      // P2-SEC: Validate SMTP port range
      if (smtp_port !== undefined && smtp_port !== null) {
        const portNum = Number(smtp_port);
        if (!Number.isInteger(portNum) || portNum < 1 || portNum > 65535) {
          return new Response(
            JSON.stringify({ error: 'smtp_port must be an integer between 1 and 65535' }),
            { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
          );
        }
      }

      // Validate required fields based on provider
      if (!provider_name || !from_email) {
        return new Response(
          JSON.stringify({ 
            error: 'Missing required fields: provider_name, from_email' 
          }),
          { 
            status: 400, 
            headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
          }
        );
      }

      // Provider-specific validation
      if (provider_name === 'custom_smtp') {
        if (!smtp_host || !smtp_port || !smtp_username || !smtp_password) {
          return new Response(
            JSON.stringify({ 
              error: 'Custom SMTP requires: smtp_host, smtp_port, smtp_username, smtp_password' 
            }),
            { 
              status: 400, 
              headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
            }
          );
        }
      } else if (provider_name === 'sendgrid' || provider_name === 'resend' || provider_name === 'plunk') {
        if (!api_key) {
          return new Response(
            JSON.stringify({ 
              error: `${provider_name} requires: api_key` 
            }),
            { 
              status: 400, 
              headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
            }
          );
        }
      }

      // Validate provider name
      const validProviders = ['sendgrid', 'resend', 'plunk', 'custom_smtp'];
      if (!validProviders.includes(provider_name)) {
        return new Response(
          JSON.stringify({ 
            error: `Invalid provider_name. Must be one of: ${validProviders.join(', ')}` 
          }),
          { 
            status: 400, 
            headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
          }
        );
      }

      // Call RPC to upsert settings
      const { data: settingsId, error: rpcError } = await supabase.rpc('upsert_smtp_settings', {
        p_provider_name: provider_name,
        p_is_active: is_active,
        p_smtp_host: smtp_host || null,
        p_smtp_port: smtp_port || null,
        p_smtp_username: smtp_username || null,
        p_smtp_password: smtp_password || null,
        p_use_tls: use_tls,
        p_from_email: from_email,
        p_from_name: from_name || null,
        p_reply_to_email: reply_to_email || null,
        p_api_key: api_key || null,
        p_webhook_secret: webhook_secret || null,
        p_daily_limit: daily_limit,
        p_rate_limit_per_second: rate_limit_per_second,
        p_tenant_id: tenantId
      });

      if (rpcError) {
        console.error('Failed to configure SMTP:', rpcError);
        return new Response(
          JSON.stringify({ error: 'Failed to configure SMTP' }),
          { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
        );
      }

      // P1-SEC (VULN-012): Audit log the SMTP configuration change.
      // Errors are logged to console but do NOT block the operation — the config already saved.
      // The previous code silently swallowed errors in a try/catch; now we log them explicitly.
      const auditMetadata = {
        provider: provider_name,
        from_email: from_email,
        tenant_id: tenantId,
        changed_fields: Object.keys(body).filter(k => !['api_key', 'smtp_password'].includes(k))
      };

      const { error: adminActionErr } = await supabase.from('admin_actions').insert({
        admin_id: user.id,
        action_type: 'config_change',
        target_type: 'smtp_settings',
        target_id: tenantId,
        description: `Updated SMTP configuration (provider: ${provider_name})`,
        metadata: auditMetadata,
      });
      if (adminActionErr) {
        console.error('configure-smtp: Failed to log admin_actions audit entry:', adminActionErr);
      }

      // P1-SEC (VULN-012): Also log to security_events for security monitoring
      const { error: securityEventErr } = await supabase.from('security_events').insert({
        event_type: 'smtp_config_change',
        user_id: user.id,
        severity: 'info',
        description: `SMTP configuration updated (provider: ${provider_name})`,
        metadata: auditMetadata,
      });
      if (securityEventErr) {
        console.error('configure-smtp: Failed to log security_events audit entry:', securityEventErr);
      }

      return new Response(
        JSON.stringify({ 
          success: true, 
          message: 'SMTP settings saved successfully',
          settings_id: settingsId
        }),
        { 
          status: 200, 
          headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
        }
      );

    } catch (error) {
      console.error('SMTP config error:', error);
      return new Response(
        JSON.stringify({ error: 'Failed to configure SMTP' }),
        {
          status: 500,
          headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
        }
      );
    }
  }

  return new Response('Method not allowed', { 
    status: 405, 
    headers: corsHeaders(req) 
  });
});
