/**
 * useTenantLocales — Hook for tenant language add-on system.
 *
 * Returns:
 *   - availableLocales: string[] — always includes 'en', plus the tenant's second locale if entitled
 *   - secondLocale: string | null — the tenant's configured second language
 *   - userLocale: string — the current user's preferred locale ('en' by default)
 *   - effectiveLocale: string — the resolved locale (must be in availableLocales)
 *   - setUserLocale: (locale: string) => Promise<void> — sets the user's preferred locale
 *   - setSecondLocale: (locale: string) => Promise<void> — admin: sets the tenant's second language
 *   - isLoading: boolean
 *
 * Resolution order:
 *   1. User's preferred_locale from profiles table
 *   2. Tenant's second_locale from tenants.settings
 *   3. 'en' (English, always available)
 *
 * Language pack loading (CIRCLE-574):
 *   - Fetches the tenant-specific language pack via get_tenant_language_pack RPC
 *   - Deep-merges the RPC pack over the static bundled JSON (so partial packs keep all keys)
 *   - Registers the merged bundle with i18n via addResourceBundle
 *   - Falls back to the static bundled JSON if the RPC fails
 */

import { useCallback, useEffect, useMemo } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '../utils/supabase';
import { useAuth } from '../contexts/AuthContext';
import { useTenant } from '../contexts/TenantContext';
import i18n from '../i18n';
import logger from '../utils/logger';

const RTL_LOCALES = ['ar', 'ur', 'fa'];

export function useTenantLocales() {
  const { profile } = useAuth();
  const { tenant, resolutionState } = useTenant();
  const queryClient = useQueryClient();
  // Only consider tenant "resolved" (not fallback default) when resolutionState is 'resolved'
  const tenantResolved = resolutionState === 'resolved' && !!tenant?.id;

  // Fetch available locales for the tenant
  const {
    data: availableLocales = ['en'],
    isLoading,
  } = useQuery({
    queryKey: ['tenant-locales', tenant?.id],
    queryFn: async () => {
      if (!tenant?.id) return ['en'];
      const { data, error } = await supabase.rpc('get_tenant_available_locales', {
        p_tenant_id: tenant.id,
      });
      if (error) {
        logger.warn('Failed to fetch tenant locales:', error);
        return ['en'];
      }
      return data || ['en'];
    },
    staleTime: 5 * 60 * 1000,
    enabled: !!tenant?.id,
  });

  // The tenant's second locale (from tenant.settings.second_locale)
  const secondLocale = useMemo(() => {
    return tenant?.settings?.second_locale || null;
  }, [tenant?.settings?.second_locale]);

  // The user's preferred locale (from profile.preferred_locale)
  const userLocale = useMemo(() => {
    return profile?.preferred_locale || 'en';
  }, [profile?.preferred_locale]);

  // Determine the effective locale (must be in availableLocales)
  const effectiveLocale = useMemo(() => {
    if (availableLocales.includes(userLocale)) return userLocale;
    return 'en';
  }, [userLocale, availableLocales]);

  // Fetch the tenant-specific language pack for the effective locale (CIRCLE-574)
  // The RPC returns the default pack deep-merged with tenant overrides.
  // We merge the RPC result over the static bundled JSON so partial packs keep all keys.
  const { data: tenantLanguagePack } = useQuery({
    queryKey: ['tenant-language-pack', effectiveLocale],
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_tenant_language_pack', {
        p_locale: effectiveLocale,
      });
      if (error) {
        logger.warn('Failed to fetch tenant language pack, using static fallback:', error);
        return null;
      }
      return data;
    },
    staleTime: 10 * 60 * 1000,
    enabled: !!profile?.id && !!effectiveLocale && tenantResolved,
  });

  // When the tenant language pack arrives, deep-merge it over the static bundle
  // and register the merged bundle with i18n.
  useEffect(() => {
    if (!tenantLanguagePack || typeof tenantLanguagePack !== 'object') return;
    // Retrieve the static bundle that was loaded at i18n init (fallback)
    const staticBundle = i18n.getResourceBundle(effectiveLocale, 'translation') || {};
    // Deep-merge: static bundle as base, tenant pack as overrides
    const merged = deepMergeObjects(staticBundle, tenantLanguagePack);
    // Register the merged bundle (overwrite: true replaces the bundle for this lng/ns)
    i18n.addResourceBundle(effectiveLocale, 'translation', merged, true, true);
    // If i18n is already using this locale, reload resources so the UI updates
    if (i18n.language === effectiveLocale) {
      i18n.reloadResources([effectiveLocale]).catch((err) => {
        logger.warn('Failed to reload i18n resources after tenant pack merge:', err);
      });
    }
  }, [tenantLanguagePack, effectiveLocale]);

  // Apply locale to i18n + set document direction for RTL
  useEffect(() => {
    if (i18n.language !== effectiveLocale) {
      i18n.changeLanguage(effectiveLocale).catch((err) => {
        logger.warn('Failed to change i18n language:', err);
      });
    }

    // Set document direction for RTL languages
    const isRTL = RTL_LOCALES.includes(effectiveLocale);
    document.documentElement.dir = isRTL ? 'rtl' : 'ltr';
    document.documentElement.lang = effectiveLocale;
  }, [effectiveLocale]);

  // Set user's preferred locale
  const setUserLocaleMutation = useMutation({
    mutationFn: async (locale) => {
      const { error } = await supabase.rpc('set_user_preferred_locale', {
        p_locale: locale === 'en' ? null : locale,
      });
      if (error) throw error;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['profile'] });
    },
  });

  // Set tenant's second locale (admin only)
  const setSecondLocaleMutation = useMutation({
    mutationFn: async (locale) => {
      const { error } = await supabase.rpc('set_tenant_second_locale', {
        p_locale: locale === 'en' ? null : locale,
      });
      if (error) throw error;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['tenant-context'] });
      queryClient.invalidateQueries({ queryKey: ['tenant-locales'] });
    },
  });

  const setUserLocale = useCallback(
    (locale) => setUserLocaleMutation.mutateAsync(locale),
    [setUserLocaleMutation]
  );

  const setSecondLocale = useCallback(
    (locale) => setSecondLocaleMutation.mutateAsync(locale),
    [setSecondLocaleMutation]
  );

  return {
    availableLocales,
    secondLocale,
    userLocale,
    effectiveLocale,
    setUserLocale,
    setSecondLocale,
    isLoading,
    isRTL: RTL_LOCALES.includes(effectiveLocale),
  };
}

/**
 * Deep-merge two plain objects. `overrides` wins over `base` at every level.
 * Non-object values from `overrides` replace `base` wholesale (matches the
 * server-side jsonb_deep_merge semantics in get_tenant_language_pack).
 */
function deepMergeObjects(base, overrides) {
  if (!overrides || typeof overrides !== 'object') return base;
  if (!base || typeof base !== 'object') return overrides;
  const result = { ...base };
  for (const key of Object.keys(overrides)) {
    const baseVal = base[key];
    const overVal = overrides[key];
    if (
      baseVal &&
      typeof baseVal === 'object' &&
      !Array.isArray(baseVal) &&
      overVal &&
      typeof overVal === 'object' &&
      !Array.isArray(overVal)
    ) {
      result[key] = deepMergeObjects(baseVal, overVal);
    } else {
      result[key] = overVal;
    }
  }
  return result;
}

// Locale metadata for display
export const LOCALE_METADATA = {
  en: { name: 'English', nativeName: 'English', flag: '🇬🇧', rtl: false },
  hi: { name: 'Hindi', nativeName: 'हिन्दी', flag: '🇮🇳', rtl: false },
  ar: { name: 'Arabic', nativeName: 'العربية', flag: '🇦🇪', rtl: true },
  bn: { name: 'Bengali', nativeName: 'বাংলা', flag: '🇧🇩', rtl: false },
  te: { name: 'Telugu', nativeName: 'తెలుగు', flag: '🇮🇳', rtl: false },
  mr: { name: 'Marathi', nativeName: 'मराठी', flag: '🇮🇳', rtl: false },
  ta: { name: 'Tamil', nativeName: 'தமிழ்', flag: '🇮🇳', rtl: false },
  ur: { name: 'Urdu', nativeName: 'اردو', flag: '🇵🇰', rtl: true },
  gu: { name: 'Gujarati', nativeName: 'ગુજરાતી', flag: '🇮🇳', rtl: false },
  kn: { name: 'Kannada', nativeName: 'ಕನ್ನಡ', flag: '🇮🇳', rtl: false },
  ml: { name: 'Malayalam', nativeName: 'മലയാളം', flag: '🇮🇳', rtl: false },
  pa: { name: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ', flag: '🇮🇳', rtl: false },
  or: { name: 'Odia', nativeName: 'ଓଡ଼ିଆ', flag: '🇮🇳', rtl: false },
  fil: { name: 'Filipino', nativeName: 'Filipino', flag: '🇵🇭', rtl: false },
  fa: { name: 'Persian', nativeName: 'فارسی', flag: '🇮🇷', rtl: true },
};
