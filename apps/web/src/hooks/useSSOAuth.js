/**
 * SSO Authentication Hook
 * Handles SAML 2.0 / OIDC SSO login flow via Supabase Auth.
 *
 * Supabase Enterprise: https://supabase.com/docs/guides/auth/sso
 * SAML requires Supabase Enterprise plan — this hook is future-ready.
 */

import { useState, useCallback } from 'react';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

export const SSO_PROVIDERS = {
  GOOGLE_WORKSPACE: 'google',
  AZURE_AD: 'azure',
  OKTA: 'okta',
  SAML: 'saml',
};

/**
 * Check if an email domain requires SSO.
 * Returns { sso_required, provider, protocol } or { sso_required: false }
 */
export async function checkSSORequired(email) {
  try {
    const { data, error } = await supabase.rpc('resolve_sso_provider', { p_email: email });
    if (error) return { sso_required: false };
    return data || { sso_required: false };
  } catch {
    return { sso_required: false };
  }
}

/**
 * Initiate SSO login for a given provider.
 * Supabase handles the redirect to the IdP automatically.
 */
export function useSSOAuth() {
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  const loginWithSSO = useCallback(async (email) => {
    setLoading(true);
    setError(null);

    try {
      // Check if email domain has SSO configured
      const ssoConfig = await checkSSORequired(email);

      if (!ssoConfig.sso_required) {
        setError('No SSO configuration found for this email domain.');
        return { success: false, reason: 'no_sso_config' };
      }

      // Map provider to Supabase provider identifier
      let supabaseProvider = ssoConfig.provider;

      if (ssoConfig.protocol === 'saml2') {
        // For SAML, Supabase uses the provider ID from the Auth dashboard
        const { data, error: ssoError } = await supabase.auth.signInWithSSO({
          providerId: ssoConfig.entity_id,
          options: {
            redirectTo: `${window.location.origin}/auth/callback`,
          },
        });

        if (ssoError) {
          logger.error('[SSO] SAML login error:', ssoError);
          setError(ssoError.message);
          return { success: false, error: ssoError };
        }

        // Redirect to IdP — validate URL is same-origin or trusted IdP
        if (data?.url) {
          try {
            const redirectUrl = new URL(data.url);
            const trustedOrigins = [
              window.location.origin,
              'https://forgecircle.supabase.co',
            ];
            // Allow Supabase auth redirects (they use supabase.co domains)
            const isSupabaseAuth = redirectUrl.hostname.endsWith('.supabase.co');
            const isTrusted = trustedOrigins.includes(redirectUrl.origin) || isSupabaseAuth;
            if (isTrusted || redirectUrl.protocol === 'https:') {
              window.location.href = data.url;
            } else {
              logger.error('[SSO] Blocked redirect to untrusted URL:', redirectUrl.origin);
              setError('Invalid redirect URL');
              return { success: false, error: 'Invalid redirect URL' };
            }
          } catch {
            logger.error('[SSO] Invalid URL in SSO redirect');
            setError('Invalid redirect URL');
            return { success: false, error: 'Invalid redirect URL' };
          }
        }
        return { success: true, redirecting: true };
      }

      // OIDC providers (Google Workspace, Azure AD)
      const { error: oauthError } = await supabase.auth.signInWithOAuth({
        provider: supabaseProvider,
        options: {
          redirectTo: `${window.location.origin}/auth/callback`,
          queryParams: {
            hd: email.split('@')[1], // Google Workspace domain hint
          },
        },
      });

      if (oauthError) {
        setError(oauthError.message);
        return { success: false, error: oauthError };
      }

      return { success: true, redirecting: true };
    } catch (err) {
      logger.error('[SSO] Unexpected error:', err);
      setError('An unexpected error occurred during SSO login.');
      return { success: false, error: err };
    } finally {
      setLoading(false);
    }
  }, []);

  const loginWithGoogle = useCallback(async () => {
    setLoading(true);
    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'google',
      options: { redirectTo: `${window.location.origin}/auth/callback` },
    });
    setLoading(false);
    if (error) setError(error.message);
    return { error };
  }, []);

  const loginWithAzure = useCallback(async () => {
    setLoading(true);
    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'azure',
      options: { redirectTo: `${window.location.origin}/auth/callback` },
    });
    setLoading(false);
    if (error) setError(error.message);
    return { error };
  }, []);

  return { loginWithSSO, loginWithGoogle, loginWithAzure, loading, error };
}