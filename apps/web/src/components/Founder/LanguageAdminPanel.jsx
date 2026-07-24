/**
 * LanguageAdminPanel — Admin UI for managing tenant language add-ons.
 *
 * Shows:
 *   - Current second language (or "English only")
 *   - List of all 14 available languages with pricing
 *   - Which languages the tenant has active entitlements for
 *   - Button to set/change the institution's second language
 *   - Button to request provisioning of a new language (super_admin flow)
 *
 * This is embedded inside TenantManagementPanel's expanded tenant card.
 */

import React, { useState, useEffect, useCallback } from 'react';
import { supabase } from '../../utils/supabase';
import { LOCALE_METADATA } from '../../hooks/useTenantLocales';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';

// All 14 available languages with their package keys
const ALL_LANGUAGES = [
  { locale: 'hi', packageKey: 'lang_hi_addon', readiness: 'ready' },
  { locale: 'ar', packageKey: 'lang_ar_addon', readiness: 'ready' },
  { locale: 'bn', packageKey: 'lang_bn_addon', readiness: 'planned' },
  { locale: 'te', packageKey: 'lang_te_addon', readiness: 'planned' },
  { locale: 'mr', packageKey: 'lang_mr_addon', readiness: 'planned' },
  { locale: 'ta', packageKey: 'lang_ta_addon', readiness: 'planned' },
  { locale: 'ur', packageKey: 'lang_ur_addon', readiness: 'planned' },
  { locale: 'gu', packageKey: 'lang_gu_addon', readiness: 'planned' },
  { locale: 'kn', packageKey: 'lang_kn_addon', readiness: 'planned' },
  { locale: 'ml', packageKey: 'lang_ml_addon', readiness: 'planned' },
  { locale: 'pa', packageKey: 'lang_pa_addon', readiness: 'planned' },
  { locale: 'or', packageKey: 'lang_or_addon', readiness: 'planned' },
  { locale: 'fil', packageKey: 'lang_fil_addon', readiness: 'planned' },
  { locale: 'fa', packageKey: 'lang_fa_addon', readiness: 'planned' },
];

export default function LanguageAdminPanel({ tenant, onRefresh }) {
  const [entitledLocales, setEntitledLocales] = useState([]);
  const [currentSecondLocale, setCurrentSecondLocale] = useState(null);
  const [loading, setLoading] = useState(true);
  const [settingLocale, setSettingLocale] = useState(null);
  const [error, setError] = useState(null);

  const fetchLanguageState = useCallback(async () => {
    if (!tenant?.id) return;
    setLoading(true);
    setError(null);
    try {
      // Get current second locale
      const { data: secondLocale, error: localeErr } = await supabase.rpc(
        'get_tenant_second_locale',
        { p_tenant_id: tenant.id }
      );
      if (localeErr) throw localeErr;
      setCurrentSecondLocale(secondLocale);

      // Get entitled language features for this tenant
      const { data: entitlements, error: entErr } = await supabase
        .from('tenant_entitlements')
        .select(`
          id,
          status,
          is_addon,
          package_id,
          packages:package_id (
            id,
            package_key,
            metadata
          )
        `)
        .eq('tenant_id', tenant.id)
        .eq('status', 'active')
        .eq('is_addon', true);

      if (entErr) throw entErr;

      // Extract entitled locales from package metadata
      const locales = new Set();
      (entitlements || []).forEach((ent) => {
        const meta = ent.packages?.metadata || {};
        if (meta.type === 'language_addon' && meta.locale) {
          locales.add(meta.locale);
        } else if (meta.type === 'language_bundle' && Array.isArray(meta.locales)) {
          meta.locales.forEach((l) => locales.add(l));
        }
      });
      setEntitledLocales([...locales]);
    } catch (err) {
      logger.error('Failed to fetch language state:', err);
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, [tenant?.id]);

  useEffect(() => {
    fetchLanguageState();
  }, [fetchLanguageState]);

  const handleSetSecondLocale = async (locale) => {
    setSettingLocale(locale);
    try {
      const { error: rpcErr } = await supabase.rpc('set_tenant_second_locale', {
        p_locale: locale === 'en' ? null : locale,
      });
      if (rpcErr) throw rpcErr;

      setCurrentSecondLocale(locale === 'en' ? null : locale);
      toast.success(
        locale === 'en'
          ? 'Reset to English only'
          : `Set ${LOCALE_METADATA[locale]?.nativeName || locale} as institution language`
      );
      if (onRefresh) onRefresh();
    } catch (err) {
      logger.error('Failed to set second locale:', err);
      toast.error(err.message || 'Failed to set language');
    } finally {
      setSettingLocale(null);
    }
  };

  if (loading) {
    return <div className="fc-lang-admin-loading">Loading languages…</div>;
  }

  if (error) {
    return <div className="fc-lang-admin-error">Error: {error}</div>;
  }

  return (
    <div className="fc-lang-admin-panel">
      <div className="fc-tenant-section">
        <div className="fc-tenant-section-header">
          <strong>Language Add-on</strong>
          <span className="fc-lang-current">
            Current: {currentSecondLocale
              ? `${LOCALE_METADATA[currentSecondLocale]?.flag || '🌐'} ${LOCALE_METADATA[currentSecondLocale]?.nativeName || currentSecondLocale}`
              : '🇬🇧 English only'}
          </span>
        </div>

        {/* Current second language selector */}
        {entitledLocales.length > 0 && (
          <div className="fc-lang-selector">
            <p className="fc-lang-selector-label">
              Select the institution's second language (users can toggle between English and this):
            </p>
            <div className="fc-lang-options">
              <button
                type="button"
                onClick={() => handleSetSecondLocale('en')}
                disabled={settingLocale !== null}
                className={`fc-lang-option ${!currentSecondLocale ? 'fc-lang-option-active' : ''}`}
              >
                <span className="fc-lang-flag">🇬🇧</span>
                <span>English only</span>
                {!currentSecondLocale && <span className="fc-lang-check">✓</span>}
              </button>
              {entitledLocales.map((locale) => {
                const meta = LOCALE_METADATA[locale] || { nativeName: locale, flag: '🌐', rtl: false };
                const isActive = currentSecondLocale === locale;
                return (
                  <button
                    key={locale}
                    type="button"
                    onClick={() => handleSetSecondLocale(locale)}
                    disabled={settingLocale !== null}
                    className={`fc-lang-option ${isActive ? 'fc-lang-option-active' : ''}`}
                  >
                    <span className="fc-lang-flag">{meta.flag}</span>
                    <span>{meta.nativeName}</span>
                    {meta.rtl && <span className="fc-lang-rtl-badge">RTL</span>}
                    {isActive && <span className="fc-lang-check">✓</span>}
                  </button>
                );
              })}
            </div>
          </div>
        )}

        {/* All available languages with entitlement status */}
        <div className="fc-lang-catalog">
          <p className="fc-lang-catalog-label">All available languages:</p>
          <div className="fc-lang-catalog-grid">
            {ALL_LANGUAGES.map(({ locale, readiness }) => {
              const meta = LOCALE_METADATA[locale] || { nativeName: locale, flag: '🌐' };
              const isEntitled = entitledLocales.includes(locale);
              const isCurrent = currentSecondLocale === locale;
              return (
                <div
                  key={locale}
                  className={`fc-lang-catalog-item ${isEntitled ? 'fc-lang-catalog-entitled' : ''}`}
                >
                  <div className="fc-lang-catalog-info">
                    <span className="fc-lang-flag">{meta.flag}</span>
                    <div>
                      <div className="fc-lang-catalog-name">{meta.nativeName}</div>
                      <div className="fc-lang-catalog-meta">
                        {readiness === 'ready' ? (
                          <span className="fc-lang-badge fc-lang-badge-ready">Ready</span>
                        ) : (
                          <span className="fc-lang-badge fc-lang-badge-planned">Planned</span>
                        )}
                        {meta.rtl && <span className="fc-lang-badge fc-lang-badge-rtl">RTL</span>}
                      </div>
                    </div>
                  </div>
                  <div className="fc-lang-catalog-status">
                    {isCurrent ? (
                      <span className="fc-lang-status fc-lang-status-current">Active</span>
                    ) : isEntitled ? (
                      <span className="fc-lang-status fc-lang-status-entitled">Entitled</span>
                    ) : (
                      <span className="fc-lang-status fc-lang-status-none">Not purchased</span>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {entitledLocales.length === 0 && (
          <p className="fc-lang-empty-hint">
            No language add-ons purchased. Use the Package Builder to provision a language add-on for this tenant.
          </p>
        )}
      </div>
    </div>
  );
}
