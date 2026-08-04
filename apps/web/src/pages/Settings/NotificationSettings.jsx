import React, { useEffect, useState, useCallback } from 'react';
import { useTranslation } from 'react-i18next';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { profileAnalytics } from '../../utils/profileAnalytics';
import {
  ChatBubbleLeftRightIcon, ShieldCheckIcon,
  UserGroupIcon, BriefcaseIcon, AcademicCapIcon, CalendarIcon,
  PaperAirplaneIcon, ExclamationTriangleIcon
} from '@heroicons/react/24/outline';

// ============================================================================
// CATEGORY DEFINITIONS
// ============================================================================

const CATEGORIES = [
  {
    id: 'account_security',
    labelKey: 'notifications.catAccountSecurity',
    descKey: 'notifications.catAccountSecurityDesc',
    icon: ShieldCheckIcon,
    defaultPriority: 'critical',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: false,
  },
  {
    id: 'messages',
    labelKey: 'notifications.catMessages',
    descKey: 'notifications.catMessagesDesc',
    icon: ChatBubbleLeftRightIcon,
    defaultPriority: 'normal',
    defaultEmail: false,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'connections',
    labelKey: 'notifications.catConnections',
    descKey: 'notifications.catConnectionsDesc',
    icon: UserGroupIcon,
    defaultPriority: 'normal',
    defaultEmail: false,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'jobs_applications',
    labelKey: 'notifications.catJobsApplications',
    descKey: 'notifications.catJobsApplicationsDesc',
    icon: BriefcaseIcon,
    defaultPriority: 'important',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'mentorship',
    labelKey: 'notifications.catMentorship',
    descKey: 'notifications.catMentorshipDesc',
    icon: AcademicCapIcon,
    defaultPriority: 'important',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'events',
    labelKey: 'notifications.catEvents',
    descKey: 'notifications.catEventsDesc',
    icon: CalendarIcon,
    defaultPriority: 'normal',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'groups',
    labelKey: 'notifications.catGroups',
    descKey: 'notifications.catGroupsDesc',
    icon: UserGroupIcon,
    defaultPriority: 'low',
    defaultEmail: false,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'admin_system',
    labelKey: 'notifications.catAdminSystem',
    descKey: 'notifications.catAdminSystemDesc',
    icon: ExclamationTriangleIcon,
    defaultPriority: 'critical',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: false,
  },
];

const FREQUENCY_VALUES = ['immediate', 'daily_digest', 'weekly_digest', 'off'];
const FREQUENCY_LABEL_KEYS = {
  immediate: 'notifications.freqImmediate',
  daily_digest: 'notifications.freqDailyDigest',
  weekly_digest: 'notifications.freqWeeklyDigest',
  off: 'notifications.freqOff',
};

// ============================================================================
// MAIN COMPONENT
// ============================================================================

export default function NotificationSettings() {
  const { t } = useTranslation();
  const { user, isAdminLike } = useAuth();
  const [prefs, setPrefs] = useState({});
  const [quietHours, setQuietHours] = useState({ enabled: false, start: '22:00', end: '08:00', timezone: 'Asia/Kolkata' });
  const [whatsapp, setWhatsapp] = useState({ connected: false, phone: '' });
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [activeTab, setActiveTab] = useState('channels');

  // --------------------------------------------------------------------------
  // LOAD PREFERENCES
  // --------------------------------------------------------------------------

  useEffect(() => {
    if (!user) return;
    let mounted = true;

    const load = async () => {
      setLoading(true);

      // Load category preferences
      const { data: prefData, error: prefError } = await supabase
        .from('notification_preferences')
        .select('category,in_app_enabled,email_enabled,whatsapp_enabled,frequency,priority')
        .eq('user_id', user.id)
        .is('notification_type', null);

      if (mounted) {
        if (!prefError && prefData) {
          const map = {};
          prefData.forEach((r) => {
            if (r.category) map[r.category] = r;
          });
          setPrefs(map);
        }
      }

      // Load quiet hours
      const { data: emailPref } = await supabase
        .from('email_preferences')
        .select('quiet_hours_enabled,quiet_hours_start,quiet_hours_end,timezone')
        .eq('user_id', user.id)
        .maybeSingle();

      if (mounted && emailPref) {
        setQuietHours({
          enabled: emailPref.quiet_hours_enabled || false,
          start: emailPref.quiet_hours_start || '22:00',
          end: emailPref.quiet_hours_end || '08:00',
          timezone: emailPref.timezone || 'Asia/Kolkata',
        });
      }

      // Load whatsapp status
      const { data: profileData } = await supabase
        .from('profiles')
        .select('whatsapp_phone,whatsapp_connected_at')
        .eq('id', user.id)
        .maybeSingle();

      if (mounted && profileData) {
        setWhatsapp({
          connected: !!profileData.whatsapp_phone,
          phone: profileData.whatsapp_phone || '',
        });
      }

      setLoading(false);
    };

    load();
    return () => { mounted = false; };
  }, [user]);

  // --------------------------------------------------------------------------
  // SAVE CATEGORY PREFERENCE
  // --------------------------------------------------------------------------

  const saveCategoryPref = useCallback(async (category, updates) => {
    if (!user) return;
    setSaving(true);

    const current = prefs[category] || {};
    const payload = {
      user_id: user.id,
      category,
      notification_type: null,
      in_app_enabled: updates.in_app_enabled ?? current.in_app_enabled ?? true,
      email_enabled: updates.email_enabled ?? current.email_enabled ?? false,
      whatsapp_enabled: updates.whatsapp_enabled ?? current.whatsapp_enabled ?? false,
      frequency: updates.frequency ?? current.frequency ?? 'immediate',
      priority: updates.priority ?? current.priority ?? 'normal',
    };

    const { error } = await supabase
      .from('notification_preferences')
      .upsert(payload, { onConflict: 'user_id,category' });

    if (!error) {
      setPrefs((prev) => ({
        ...prev,
        [category]: { ...prev[category], ...updates },
      }));
      profileAnalytics.notificationPrefChanged(category);
    }

    setSaving(false);
  }, [user, prefs]);

  // --------------------------------------------------------------------------
  // SAVE QUIET HOURS
  // --------------------------------------------------------------------------

  const saveQuietHours = useCallback(async (updates) => {
    if (!user) return;
    setSaving(true);

    const next = { ...quietHours, ...updates };
    const payload = {
      user_id: user.id,
      quiet_hours_enabled: next.enabled,
      quiet_hours_start: next.start,
      quiet_hours_end: next.end,
      timezone: next.timezone,
    };

    const { error } = await supabase
      .from('email_preferences')
      .upsert(payload, { onConflict: 'user_id' });

    if (!error) {
      setQuietHours(next);
      profileAnalytics.quietHoursUpdated();
    }

    setSaving(false);
  }, [user, quietHours]);

  // --------------------------------------------------------------------------
  // RESTORE DEFAULTS
  // --------------------------------------------------------------------------

  const restoreDefaults = async () => {
    if (!user) return;
    setSaving(true);

    const payload = CATEGORIES.map((cat) => ({
      user_id: user.id,
      category: cat.id,
      notification_type: null,
      in_app_enabled: true,
      email_enabled: cat.defaultEmail,
      whatsapp_enabled: cat.defaultWhatsapp,
      frequency: cat.defaultPriority === 'critical' ? 'immediate' : 'daily_digest',
      priority: cat.defaultPriority,
    }));

    const { error } = await supabase
      .from('notification_preferences')
      .upsert(payload, { onConflict: 'user_id,category' });

    if (!error) {
      const map = {};
      payload.forEach((p) => {
        map[p.category] = {
          in_app_enabled: p.in_app_enabled,
          email_enabled: p.email_enabled,
          whatsapp_enabled: p.whatsapp_enabled,
          frequency: p.frequency,
          priority: p.priority,
        };
      });
      setPrefs(map);
    }

    setSaving(false);
  };

  // --------------------------------------------------------------------------
  // RENDER HELPERS
  // --------------------------------------------------------------------------

  const getCategoryPref = (catId) => {
    const cat = CATEGORIES.find((c) => c.id === catId);
    const saved = prefs[catId] || {};
    return {
      in_app_enabled: saved.in_app_enabled ?? true,
      email_enabled: saved.email_enabled ?? cat?.defaultEmail ?? false,
      whatsapp_enabled: saved.whatsapp_enabled ?? cat?.defaultWhatsapp ?? false,
      frequency: saved.frequency ?? 'immediate',
      priority: saved.priority ?? cat?.defaultPriority ?? 'normal',
    };
  };

  // --------------------------------------------------------------------------
  // RENDER
  // --------------------------------------------------------------------------

  if (loading) {
    return (
      <div className="max-w-3xl mx-auto p-6">
        <div className="animate-pulse space-y-4">
          <div className="h-8 bg-gray-200 rounded w-1/3" />
          <div className="h-4 bg-gray-200 rounded w-2/3" />
          <div className="h-32 bg-gray-200 rounded" />
          <div className="h-32 bg-gray-200 rounded" />
        </div>
      </div>
    );
  }

  const isAdmin = isAdminLike;
  const visibleCategories = isAdmin ? CATEGORIES : CATEGORIES.filter((c) => c.id !== 'admin_system');

  return (
    <div className="max-w-3xl mx-auto p-6">
      <h1 className="text-2xl font-semibold mb-1">{t('notifications.title')}</h1>
      <p className="text-sm text-gray-600 mb-6">
        Control which notifications you receive and how they are delivered. In-app remains the primary source.
      </p>

      {/* Channel status bar */}
      <div className="flex flex-wrap gap-2 mb-4">
        <ChannelBadge label={t('notifications.email')} status="active" />
        <ChannelBadge label={t('notifications.inApp')} status="active" />
        <ChannelBadge label={t('notifications.whatsapp')} status={whatsapp.connected ? 'active' : 'disabled'} />
        <ChannelBadge label="Push" status="coming_soon" />
        <ChannelBadge label={t('notifications.whatsapp')} status="coming_soon" />
        <ChannelBadge label="SMS" status="coming_soon" />
      </div>

      {/* Tabs */}
      <div className="flex gap-1 mb-6 bg-gray-100 p-1 rounded-lg">
        {[
          { id: 'channels', label: t('notifications.tabChannels') },
          { id: 'quiet', label: t('notifications.tabQuietHours') },
          { id: 'whatsapp', label: t('notifications.tabWhatsapp') },
          { id: 'providers', label: 'Providers' },
        ].map((tab) => (
          <button
            key={tab.id}
            onClick={() => setActiveTab(tab.id)}
            className={`flex-1 py-2 px-3 rounded-md text-sm font-medium transition ${
              activeTab === tab.id
                ? 'bg-white text-gray-900 shadow-sm'
                : 'text-gray-600 hover:text-gray-900'
            }`}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {/* CHANNELS TAB */}
      {activeTab === 'channels' && (
        <div className="space-y-4">
          {/* Header row */}
          <div className="hidden md:grid grid-cols-12 gap-4 px-4 py-2 text-xs font-medium text-gray-500 uppercase tracking-wider">
            <div className="col-span-4">{t('notifications.category')}</div>
            <div className="col-span-2 text-center">{t('notifications.inApp')}</div>
            <div className="col-span-2 text-center">{t('notifications.email')}</div>
            <div className="col-span-2 text-center">{t('notifications.whatsapp')}</div>
            <div className="col-span-2 text-center">{t('notifications.frequency')}</div>
          </div>

          {visibleCategories.map((cat) => {
            const p = getCategoryPref(cat.id);
            const Icon = cat.icon;
            const catLabel = t(cat.labelKey);
            const catDesc = t(cat.descKey);

            return (
              <div
                key={cat.id}
                className="bg-white rounded-lg border shadow-sm p-4 md:p-4"
              >
                {/* Mobile: stacked layout */}
                <div className="md:hidden mb-3">
                  <div className="flex items-center gap-3">
                    <Icon className="w-5 h-5 text-gray-600" />
                    <div>
                      <p className="font-medium text-gray-900">{catLabel}</p>
                      <p className="text-xs text-gray-500">{catDesc}</p>
                    </div>
                  </div>
                </div>

                {/* Desktop: grid layout */}
                <div className="grid grid-cols-1 md:grid-cols-12 gap-4 items-center">
                  {/* Category info */}
                  <div className="hidden md:flex md:col-span-4 items-center gap-3">
                    <Icon className="w-5 h-5 text-gray-600 shrink-0" />
                    <div>
                      <p className="font-medium text-gray-900">{catLabel}</p>
                      <p className="text-xs text-gray-500">{catDesc}</p>
                    </div>
                  </div>

                  {/* In-App toggle */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">{t('notifications.inApp')}</span>
                    <Toggle
                      checked={p.in_app_enabled}
                      onChange={() => {
                        if (cat.canDisableInApp) {
                          saveCategoryPref(cat.id, { in_app_enabled: !p.in_app_enabled });
                        }
                      }}
                      disabled={!cat.canDisableInApp || saving}
                      aria-label={`${t('notifications.inApp')} — ${catLabel}`}
                    />
                  </div>

                  {/* Email toggle */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">{t('notifications.email')}</span>
                    <Toggle
                      checked={p.email_enabled}
                      onChange={() => saveCategoryPref(cat.id, { email_enabled: !p.email_enabled })}
                      disabled={saving}
                      aria-label={`${t('notifications.email')} — ${catLabel}`}
                    />
                  </div>

                  {/* WhatsApp toggle */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">{t('notifications.whatsapp')}</span>
                    <Toggle
                      checked={p.whatsapp_enabled && whatsapp.connected}
                      onChange={() => {
                        if (whatsapp.connected) {
                          saveCategoryPref(cat.id, { whatsapp_enabled: !p.whatsapp_enabled });
                        }
                      }}
                      disabled={!whatsapp.connected || saving}
                      aria-label={`${t('notifications.whatsapp')} — ${catLabel}`}
                    />
                  </div>

                  {/* Frequency selector */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">{t('notifications.frequency')}</span>
                    <select
                      value={p.frequency}
                      onChange={(e) => saveCategoryPref(cat.id, { frequency: e.target.value })}
                      disabled={saving}
                      className="text-sm border rounded-md px-2 py-1 bg-white"
                      aria-label={`${t('notifications.frequency')} — ${catLabel}`}
                    >
                      {FREQUENCY_VALUES.map((val) => (
                        <option key={val} value={val}>
                          {t(FREQUENCY_LABEL_KEYS[val])}
                        </option>
                      ))}
                    </select>
                  </div>
                </div>
              </div>
            );
          })}

          <div className="flex items-center gap-3 mt-4">
            <button
              onClick={restoreDefaults}
              className="px-4 py-2 text-sm border rounded-lg hover:bg-gray-50 transition"
              disabled={saving}
            >
              {t('notifications.restoreDefaults')}
            </button>
            {saving && <span className="text-sm text-gray-500">{t('notifications.saving')}</span>}
          </div>
        </div>
      )}

      {/* QUIET HOURS TAB */}
      {activeTab === 'quiet' && (
        <div className="bg-white rounded-lg border shadow-sm p-6 space-y-6">
          <div>
            <h3 className="font-semibold text-gray-900 mb-1">{t('notifications.quietHoursTitle')}</h3>
            <p className="text-sm text-gray-600">
              {t('notifications.quietHoursDesc')}
            </p>
          </div>

          <div className="flex items-center gap-4">
            <Toggle
              checked={quietHours.enabled}
              onChange={() => saveQuietHours({ enabled: !quietHours.enabled })}
              disabled={saving}
              aria-label={t('notifications.quietHoursTitle')}
            />
            <span className="text-sm text-gray-700">
              {quietHours.enabled ? t('notifications.quietHoursTitle') : t('notifications.freqOff')}
            </span>
          </div>

          {quietHours.enabled && (
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="quiet-hours-start">{t('notifications.start')}</label>
                <input
                  type="time"
                  id="quiet-hours-start"
                  value={quietHours.start}
                  onChange={(e) => saveQuietHours({ start: e.target.value })}
                  className="w-full border rounded-md px-3 py-2 text-sm"
                  aria-label={t('notifications.start')}
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="quiet-hours-end">{t('notifications.end')}</label>
                <input
                  type="time"
                  id="quiet-hours-end"
                  value={quietHours.end}
                  onChange={(e) => saveQuietHours({ end: e.target.value })}
                  className="w-full border rounded-md px-3 py-2 text-sm"
                  aria-label={t('notifications.end')}
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="quiet-hours-timezone">{t('notifications.timezone')}</label>
                <select
                  id="quiet-hours-timezone"
                  value={quietHours.timezone}
                  onChange={(e) => saveQuietHours({ timezone: e.target.value })}
                  className="w-full border rounded-md px-3 py-2 text-sm"
                  aria-label={t('notifications.timezone')}
                >
                  <option value="Asia/Kolkata">Asia/Kolkata (IST)</option>
                  <option value="America/New_York">America/New_York (EST)</option>
                  <option value="America/Los_Angeles">America/Los_Angeles (PST)</option>
                  <option value="Europe/London">Europe/London (GMT)</option>
                  <option value="Europe/Berlin">Europe/Berlin (CET)</option>
                  <option value="Asia/Singapore">Asia/Singapore (SGT)</option>
                  <option value="Australia/Sydney">Australia/Sydney (AEST)</option>
                  <option value="UTC">UTC</option>
                </select>
              </div>
            </div>
          )}
        </div>
      )}

      {/* WHATSAPP TAB */}
      {activeTab === 'whatsapp' && (
        <WhatsappPanel
          whatsapp={whatsapp}
          setWhatsapp={setWhatsapp}
          user={user}
          saving={saving}
          setSaving={setSaving}
        />
      )}

      {/* PROVIDERS TAB */}
      {activeTab === 'providers' && <ProvidersPanel />}
    </div>
  );
}

// ============================================================================
// TOGGLE COMPONENT
// ============================================================================

function Toggle({ checked, onChange, disabled, 'aria-label': ariaLabel }) {
  return (
    <label className={`inline-flex items-center cursor-pointer ${disabled ? 'opacity-50 cursor-not-allowed' : ''}`}>
      <input
        type="checkbox"
        className="sr-only"
        checked={checked}
        onChange={onChange}
        disabled={disabled}
        aria-label={ariaLabel}
        role="switch"
        aria-checked={checked}
      />
      <span
        className={`w-10 h-5 flex items-center rounded-full p-0.5 transition ${
          checked ? 'bg-ocean-500' : 'bg-gray-300'
        }`}
      >
        <span
          className={`bg-white w-4 h-4 rounded-full shadow transform transition ${
            checked ? 'translate-x-5' : ''
          }`}
        />
      </span>
    </label>
  );
}

// ============================================================================
// WHATSAPP PANEL
// ============================================================================

function WhatsappPanel({ whatsapp, setWhatsapp, user, saving, setSaving }) {
  const { t } = useTranslation();
  const [phoneInput, setPhoneInput] = useState('');

  const handleConnect = async () => {
    if (!user) return;
    const digits = (phoneInput || '').replace(/[^0-9]/g, '');
    if (digits.length < 7 || digits.length > 15) {
      return;
    }
    const normalized = `+${digits}`;
    setSaving(true);

    const { error } = await supabase
      .from('profiles')
      .update({
        whatsapp_phone: normalized,
        whatsapp_connected_at: new Date().toISOString(),
      })
      .eq('id', user.id);

    if (!error) {
      setWhatsapp({ connected: true, phone: normalized });
      setPhoneInput('');
    }

    setSaving(false);
  };

  const handleDisconnect = async () => {
    if (!user) return;
    setSaving(true);

    const { error } = await supabase
      .from('profiles')
      .update({
        whatsapp_phone: null,
        whatsapp_connected_at: null,
      })
      .eq('id', user.id);

    if (!error) {
      setWhatsapp({ connected: false, phone: '' });
    }

    setSaving(false);
  };

  return (
    <div className="bg-white rounded-lg border shadow-sm p-6 space-y-6">
      <div>
        <h3 className="font-semibold text-gray-900 mb-1">{t('notifications.whatsappTitle')}</h3>
        <p className="text-sm text-gray-600">
          {t('notifications.whatsappDesc')}
        </p>
      </div>

      {whatsapp.connected ? (
        <div className="bg-green-50 border border-green-200 rounded-lg p-4">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-green-100 flex items-center justify-center">
              <PaperAirplaneIcon className="w-5 h-5 text-green-600" />
            </div>
            <div>
              <p className="font-medium text-green-900">{t('notifications.connectedToWhatsapp')}</p>
              {whatsapp.phone && (
                <p className="text-sm text-green-700">{whatsapp.phone}</p>
              )}
            </div>
          </div>
          <button
            onClick={handleDisconnect}
            disabled={saving}
            className="mt-3 px-4 py-2 text-sm border border-red-300 text-red-700 rounded-lg hover:bg-red-50 transition"
          >
            {t('notifications.disconnectWhatsapp')}
          </button>
        </div>
      ) : (
        <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
          <div className="flex items-center gap-3 mb-3">
            <div className="w-10 h-10 rounded-full bg-blue-100 flex items-center justify-center">
              <PaperAirplaneIcon className="w-5 h-5 text-blue-600" />
            </div>
            <div>
              <p className="font-medium text-blue-900">{t('notifications.connectWhatsapp')}</p>
              <p className="text-sm text-blue-700">{t('notifications.receiveInWhatsapp')}</p>
            </div>
          </div>
          <div className="space-y-2">
            <input
              type="tel"
              value={phoneInput}
              onChange={(e) => setPhoneInput(e.target.value)}
              placeholder="+919876543210"
              className="w-full border border-gray-300 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
            />
            <button
              onClick={handleConnect}
              disabled={saving || !phoneInput}
              className="inline-flex items-center gap-2 px-4 py-2 bg-green-600 text-white rounded-lg text-sm font-medium hover:bg-green-700 transition disabled:opacity-50"
            >
              <PaperAirplaneIcon className="w-4 h-4" />
              {t('notifications.connectWhatsapp')}
            </button>
          </div>
          <p className="text-xs text-blue-600 mt-2">
            {t('notifications.whatsappNumberPrompt')}
          </p>
        </div>
      )}

      <div className="bg-slate-50 border border-slate-200 rounded-lg p-3">
        <p className="text-xs text-slate-800 text-center">
          {t('notifications.whatsappComingSoon')}
        </p>
      </div>

      <div className="bg-gray-50 rounded-lg p-4 text-sm text-gray-600">
        <p className="font-medium text-gray-900 mb-2">{t('notifications.howItWorks')}</p>
        <ul className="space-y-1 list-disc list-inside">
          <li>{t('notifications.howItWorksStep1')}</li>
          <li>{t('notifications.howItWorksStep2')}</li>
          <li>{t('notifications.howItWorksStep3')}</li>
          <li>{t('notifications.howItWorksStep4')}</li>
        </ul>
      </div>
    </div>
  );
}

// ============================================================================
// CHANNEL BADGE
// ============================================================================

function ChannelBadge({ label, status }) {
  const styles = {
    active: 'bg-emerald-50 text-emerald-700 border-emerald-200',
    disabled: 'bg-gray-50 text-gray-400 border-gray-200',
    coming_soon: 'bg-slate-50 text-slate-700 border-slate-200',
  };
  const labels = {
    active: 'Active',
    disabled: 'Disabled',
    coming_soon: 'Soon',
  };
  return (
    <span className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium border ${styles[status] || styles.disabled}`}>
      {label}
      <span className="opacity-75">{labels[status]}</span>
    </span>
  );
}

// ============================================================================
// PROVIDERS PANEL
// ============================================================================

function ProvidersPanel() {
  const { t } = useTranslation();
  const [configs, setConfigs] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const load = async () => {
      const { data } = await supabase
        .from('notification_provider_configs')
        .select('key, enabled, is_mock')
        .order('key');
      setConfigs(data || []);
      setLoading(false);
    };
    load();
  }, []);

  if (loading) {
    return <div className="bg-white rounded-lg border shadow-sm p-6 text-sm text-gray-500">{t('notifications.loading')}</div>;
  }

  const providerLabels = {
    email_resend: 'Email (Resend)',
    push_fcm: 'Push Notifications (FCM)',
    whatsapp: t('notifications.whatsapp'),
    sms: 'SMS',
  };

  return (
    <div className="bg-white rounded-lg border shadow-sm p-6 space-y-6">
      <div>
        <h3 className="font-semibold text-gray-900 mb-1">{t('notifications.providersTitle')}</h3>
        <p className="text-sm text-gray-600">
          System-level provider status. Changes here affect how notifications are delivered.
        </p>
      </div>

      <div className="space-y-3">
        {configs.map((cfg) => {
          const label = providerLabels[cfg.key] || cfg.key;
          return (
            <div key={cfg.key} className="flex items-center justify-between p-3 rounded-lg border border-gray-100 hover:bg-gray-50 transition">
              <div className="flex items-center gap-3">
                <div className={`w-2 h-2 rounded-full ${cfg.enabled ? 'bg-emerald-500' : 'bg-gray-300'}`} />
                <div>
                  <p className="text-sm font-medium text-gray-900">{label}</p>
                  <p className="text-xs text-gray-500">
                    {cfg.enabled ? (cfg.is_mock ? 'Mock mode — no real messages sent' : 'Live') : 'Disabled'}
                  </p>
                </div>
              </div>
              <span className={`text-xs font-medium px-2 py-1 rounded-md ${
                cfg.enabled
                  ? cfg.is_mock ? 'bg-slate-50 text-slate-700' : 'bg-emerald-50 text-emerald-700'
                  : 'bg-gray-50 text-gray-500'
              }`}>
                {cfg.enabled ? (cfg.is_mock ? 'Mock' : 'Enabled') : 'Disabled'}
              </span>
            </div>
          );
        })}
      </div>

      <div className="bg-blue-50 rounded-lg p-4 text-sm text-blue-800">
        <p className="font-medium mb-1">{t('notifications.aboutProviderModes')}</p>
        <ul className="space-y-1 list-disc list-inside">
          <li>{t('notifications.providerEnabled')}</li>
          <li>{t('notifications.providerMock')}</li>
          <li>{t('notifications.providerDisabled')}</li>
        </ul>
      </div>
    </div>
  );
}
