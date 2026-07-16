import React, { useEffect, useState, useCallback } from 'react';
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
    label: 'Account & Security',
    description: 'Profile approvals, security alerts, system notifications',
    icon: ShieldCheckIcon,
    defaultPriority: 'critical',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: false,
  },
  {
    id: 'messages',
    label: 'Messages',
    description: 'Direct messages and chat notifications',
    icon: ChatBubbleLeftRightIcon,
    defaultPriority: 'normal',
    defaultEmail: false,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'connections',
    label: 'Connections',
    description: 'Connection requests, group invites, memberships',
    icon: UserGroupIcon,
    defaultPriority: 'normal',
    defaultEmail: false,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'jobs_applications',
    label: 'Jobs & Applications',
    description: 'Job postings, applications, offer letters',
    icon: BriefcaseIcon,
    defaultPriority: 'important',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'mentorship',
    label: 'Mentorship',
    description: 'Mentorship requests, session reminders, status changes',
    icon: AcademicCapIcon,
    defaultPriority: 'important',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'events',
    label: 'Events',
    description: 'Event invites, reminders, RSVPs, updates',
    icon: CalendarIcon,
    defaultPriority: 'normal',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'groups',
    label: 'Groups',
    description: 'Group join requests, admin alerts, approvals',
    icon: UserGroupIcon,
    defaultPriority: 'low',
    defaultEmail: false,
    defaultWhatsapp: false,
    canDisableInApp: true,
  },
  {
    id: 'admin_system',
    label: 'Admin & System',
    description: 'Content moderation, admin alerts (admin-only)',
    icon: ExclamationTriangleIcon,
    defaultPriority: 'critical',
    defaultEmail: true,
    defaultWhatsapp: false,
    canDisableInApp: false,
  },
];

const FREQUENCY_OPTIONS = [
  { value: 'immediate', label: 'Immediately' },
  { value: 'daily_digest', label: 'Daily Digest' },
  { value: 'weekly_digest', label: 'Weekly Digest' },
  { value: 'off', label: 'Off' },
];

// ============================================================================
// MAIN COMPONENT
// ============================================================================

export default function NotificationSettings() {
  const { user, profile } = useAuth();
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

  const isAdmin = profile?.role === 'admin' || profile?.role === 'super_admin';
  const visibleCategories = isAdmin ? CATEGORIES : CATEGORIES.filter((c) => c.id !== 'admin_system');

  return (
    <div className="max-w-3xl mx-auto p-6">
      <h1 className="text-2xl font-semibold mb-1">Notification Settings</h1>
      <p className="text-sm text-gray-600 mb-6">
        Control which notifications you receive and how they are delivered. In-app remains the primary source.
      </p>

      {/* Channel status bar */}
      <div className="flex flex-wrap gap-2 mb-4">
        <ChannelBadge label="Email" status="active" />
        <ChannelBadge label="In-App" status="active" />
        <ChannelBadge label="WhatsApp" status={whatsapp.connected ? 'active' : 'disabled'} />
        <ChannelBadge label="Push" status="coming_soon" />
        <ChannelBadge label="WhatsApp" status="coming_soon" />
        <ChannelBadge label="SMS" status="coming_soon" />
      </div>

      {/* Tabs */}
      <div className="flex gap-1 mb-6 bg-gray-100 p-1 rounded-lg">
        {[
          { id: 'channels', label: 'Channels & Categories' },
          { id: 'quiet', label: 'Quiet Hours' },
          { id: 'whatsapp', label: 'WhatsApp' },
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
            <div className="col-span-4">Category</div>
            <div className="col-span-2 text-center">In-App</div>
            <div className="col-span-2 text-center">Email</div>
            <div className="col-span-2 text-center">WhatsApp</div>
            <div className="col-span-2 text-center">Frequency</div>
          </div>

          {visibleCategories.map((cat) => {
            const p = getCategoryPref(cat.id);
            const Icon = cat.icon;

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
                      <p className="font-medium text-gray-900">{cat.label}</p>
                      <p className="text-xs text-gray-500">{cat.description}</p>
                    </div>
                  </div>
                </div>

                {/* Desktop: grid layout */}
                <div className="grid grid-cols-1 md:grid-cols-12 gap-4 items-center">
                  {/* Category info */}
                  <div className="hidden md:flex md:col-span-4 items-center gap-3">
                    <Icon className="w-5 h-5 text-gray-600 shrink-0" />
                    <div>
                      <p className="font-medium text-gray-900">{cat.label}</p>
                      <p className="text-xs text-gray-500">{cat.description}</p>
                    </div>
                  </div>

                  {/* In-App toggle */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">In-App</span>
                    <Toggle
                      checked={p.in_app_enabled}
                      onChange={() => {
                        if (cat.canDisableInApp) {
                          saveCategoryPref(cat.id, { in_app_enabled: !p.in_app_enabled });
                        }
                      }}
                      disabled={!cat.canDisableInApp || saving}
                      aria-label={`In-App notifications for ${cat.label}`}
                    />
                  </div>

                  {/* Email toggle */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">Email</span>
                    <Toggle
                      checked={p.email_enabled}
                      onChange={() => saveCategoryPref(cat.id, { email_enabled: !p.email_enabled })}
                      disabled={saving}
                      aria-label={`Email notifications for ${cat.label}`}
                    />
                  </div>

                  {/* WhatsApp toggle */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">WhatsApp</span>
                    <Toggle
                      checked={p.whatsapp_enabled && whatsapp.connected}
                      onChange={() => {
                        if (whatsapp.connected) {
                          saveCategoryPref(cat.id, { whatsapp_enabled: !p.whatsapp_enabled });
                        }
                      }}
                      disabled={!whatsapp.connected || saving}
                      aria-label={`WhatsApp notifications for ${cat.label}`}
                    />
                  </div>

                  {/* Frequency selector */}
                  <div className="md:col-span-2 flex md:justify-center items-center justify-between">
                    <span className="md:hidden text-sm text-gray-600">Frequency</span>
                    <select
                      value={p.frequency}
                      onChange={(e) => saveCategoryPref(cat.id, { frequency: e.target.value })}
                      disabled={saving}
                      className="text-sm border rounded-md px-2 py-1 bg-white"
                      aria-label={`Frequency for ${cat.label}`}
                    >
                      {FREQUENCY_OPTIONS.map((opt) => (
                        <option key={opt.value} value={opt.value}>
                          {opt.label}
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
              Restore Defaults
            </button>
            {saving && <span className="text-sm text-gray-500">Saving...</span>}
          </div>
        </div>
      )}

      {/* QUIET HOURS TAB */}
      {activeTab === 'quiet' && (
        <div className="bg-white rounded-lg border shadow-sm p-6 space-y-6">
          <div>
            <h3 className="font-semibold text-gray-900 mb-1">Quiet Hours</h3>
            <p className="text-sm text-gray-600">
              During quiet hours, non-critical email notifications will be held and delivered when quiet hours end.
            </p>
          </div>

          <div className="flex items-center gap-4">
            <Toggle
              checked={quietHours.enabled}
              onChange={() => saveQuietHours({ enabled: !quietHours.enabled })}
              disabled={saving}
              aria-label="Enable quiet hours"
            />
            <span className="text-sm text-gray-700">
              {quietHours.enabled ? 'Quiet hours enabled' : 'Quiet hours disabled'}
            </span>
          </div>

          {quietHours.enabled && (
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="quiet-hours-start">Start</label>
                <input
                  type="time"
                  id="quiet-hours-start"
                  value={quietHours.start}
                  onChange={(e) => saveQuietHours({ start: e.target.value })}
                  className="w-full border rounded-md px-3 py-2 text-sm"
                  aria-label="Quiet hours start time"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="quiet-hours-end">End</label>
                <input
                  type="time"
                  id="quiet-hours-end"
                  value={quietHours.end}
                  onChange={(e) => saveQuietHours({ end: e.target.value })}
                  className="w-full border rounded-md px-3 py-2 text-sm"
                  aria-label="Quiet hours end time"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1" htmlFor="quiet-hours-timezone">Timezone</label>
                <select
                  id="quiet-hours-timezone"
                  value={quietHours.timezone}
                  onChange={(e) => saveQuietHours({ timezone: e.target.value })}
                  className="w-full border rounded-md px-3 py-2 text-sm"
                  aria-label="Quiet hours timezone"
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
        <h3 className="font-semibold text-gray-900 mb-1">WhatsApp Notifications</h3>
        <p className="text-sm text-gray-600">
          Connect your WhatsApp number to receive notifications via WhatsApp. WhatsApp is opt-in only.
        </p>
      </div>

      {whatsapp.connected ? (
        <div className="bg-green-50 border border-green-200 rounded-lg p-4">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-full bg-green-100 flex items-center justify-center">
              <PaperAirplaneIcon className="w-5 h-5 text-green-600" />
            </div>
            <div>
              <p className="font-medium text-green-900">Connected to WhatsApp</p>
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
            Disconnect WhatsApp
          </button>
        </div>
      ) : (
        <div className="bg-blue-50 border border-blue-200 rounded-lg p-4">
          <div className="flex items-center gap-3 mb-3">
            <div className="w-10 h-10 rounded-full bg-blue-100 flex items-center justify-center">
              <PaperAirplaneIcon className="w-5 h-5 text-blue-600" />
            </div>
            <div>
              <p className="font-medium text-blue-900">Connect WhatsApp</p>
              <p className="text-sm text-blue-700">Receive notifications in WhatsApp</p>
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
              Connect WhatsApp
            </button>
          </div>
          <p className="text-xs text-blue-600 mt-2">
            Enter your WhatsApp number in E.164 format (e.g. +919876543210) to link your account.
          </p>
        </div>
      )}

      <div className="bg-amber-50 border border-amber-200 rounded-lg p-3">
        <p className="text-xs text-amber-800 text-center">
          WhatsApp Business API integration coming soon. You&apos;ll be able to connect your WhatsApp number to receive notifications.
        </p>
      </div>

      <div className="bg-gray-50 rounded-lg p-4 text-sm text-gray-600">
        <p className="font-medium text-gray-900 mb-2">How it works</p>
        <ul className="space-y-1 list-disc list-inside">
          <li>Enter your WhatsApp phone number and click "Connect WhatsApp"</li>
          <li>Your number will be saved for future notification delivery</li>
          <li>Use the Channels tab to choose which categories go to WhatsApp</li>
          <li>Critical notifications (security, admin) always go to in-app</li>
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
    coming_soon: 'bg-amber-50 text-amber-700 border-amber-200',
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
    return <div className="bg-white rounded-lg border shadow-sm p-6 text-sm text-gray-500">Loading...</div>;
  }

  const providerLabels = {
    email_resend: 'Email (Resend)',
    push_fcm: 'Push Notifications (FCM)',
    whatsapp: 'WhatsApp',
    sms: 'SMS',
  };

  return (
    <div className="bg-white rounded-lg border shadow-sm p-6 space-y-6">
      <div>
        <h3 className="font-semibold text-gray-900 mb-1">Notification Providers</h3>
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
                  ? cfg.is_mock ? 'bg-amber-50 text-amber-700' : 'bg-emerald-50 text-emerald-700'
                  : 'bg-gray-50 text-gray-500'
              }`}>
                {cfg.enabled ? (cfg.is_mock ? 'Mock' : 'Enabled') : 'Disabled'}
              </span>
            </div>
          );
        })}
      </div>

      <div className="bg-blue-50 rounded-lg p-4 text-sm text-blue-800">
        <p className="font-medium mb-1">About provider modes</p>
        <ul className="space-y-1 list-disc list-inside">
          <li><strong>Enabled:</strong> Notifications are actively sent through this channel.</li>
          <li><strong>Mock:</strong> Messages are logged but never sent externally. Safe for testing.</li>
          <li><strong>Disabled:</strong> This channel is completely inactive.</li>
        </ul>
      </div>
    </div>
  );
}
