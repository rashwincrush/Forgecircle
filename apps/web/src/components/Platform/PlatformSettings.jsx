import React, { useState, useCallback, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import { usePermissions } from '../../hooks/usePermissions';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';
import {
  Cog6ToothIcon,
  EnvelopeIcon,
  CircleStackIcon,
  FlagIcon,
  CheckCircleIcon,
} from '@heroicons/react/24/outline';

/**
 * PlatformSettings — Platform-wide configuration panel.
 * Gated by platform.settings.manage (PA and PO only).
 * Tabs: General, SMTP, Storage, Feature Flags
 *
 * Eagle finding G16: No /platform/settings route existed despite PA having
 * platform.settings.manage, platform.smtp.configure, platform.storage.backup permissions.
 *
 * Created 2026-08-05: PA Deep Audit Batch 3.
 */
export default function PlatformSettings() {
  const { hasPermission } = usePermissions();
  const [activeTab, setActiveTab] = useState('general');
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [settings, setSettings] = useState({
    smtp_host: '',
    smtp_port: 587,
    smtp_username: '',
    smtp_from_email: '',
    storage_provider: 'supabase',
    storage_bucket: '',
    feature_flag_overrides: {},
  });

  const canManageSettings = hasPermission('platform.settings.manage');
  const canConfigureSmtp = hasPermission('platform.smtp.configure');
  const canManageStorage = hasPermission('platform.storage.backup');

  const fetchSettings = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase
        .from('platform_settings')
        .select('key, value')
        .eq('is_active', true);
      if (error) throw error;
      if (data) {
        const mapped = {};
        data.forEach((row) => { mapped[row.key] = row.value; });
        setSettings((prev) => ({ ...prev, ...mapped }));
      }
    } catch (err) {
      logger.error('PlatformSettings: fetch failed', err);
      // Table may not exist yet — use defaults
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { fetchSettings(); }, [fetchSettings]);

  const handleSave = async (key, value) => {
    setSaving(true);
    try {
      const { error } = await supabase
        .from('platform_settings')
        .upsert({ key, value, updated_at: new Date().toISOString() }, { onConflict: 'key' });
      if (error) throw error;
      toast.success(`${key} updated successfully.`);
    } catch (err) {
      logger.error('PlatformSettings: save failed', err);
      toast.error(`Failed to save ${key}. The platform_settings table may not exist yet.`);
    } finally {
      setSaving(false);
    }
  };

  const tabs = [
    { id: 'general', label: 'General', icon: Cog6ToothIcon, canView: canManageSettings },
    { id: 'smtp', label: 'SMTP', icon: EnvelopeIcon, canView: canConfigureSmtp },
    { id: 'storage', label: 'Storage', icon: CircleStackIcon, canView: canManageStorage },
    { id: 'flags', label: 'Feature Flags', icon: FlagIcon, canView: canManageSettings },
  ].filter((t) => t.canView);

  if (loading) {
    return (
      <div className="p-6" data-testid="platform-settings-loading">
        <div className="animate-pulse space-y-4">
          <div className="h-8 bg-slate-200 rounded w-1/4"></div>
          <div className="h-32 bg-slate-200 rounded"></div>
        </div>
      </div>
    );
  }

  return (
    <div className="p-6 space-y-6 max-w-4xl" data-testid="platform-settings">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">Platform Settings</h1>
        <p className="text-sm text-slate-600 mt-1">
          Configure platform-wide SMTP, storage, and feature flags.
        </p>
      </div>

      {/* Tab navigation */}
      <div className="border-b border-slate-200">
        <nav className="flex gap-4" role="tablist">
          {tabs.map((tab) => {
            const Icon = tab.icon;
            const isActive = activeTab === tab.id;
            return (
              <button
                key={tab.id}
                role="tab"
                aria-selected={isActive}
                onClick={() => setActiveTab(tab.id)}
                className={`flex items-center gap-2 py-3 px-1 text-sm font-medium border-b-2 transition-colors ${
                  isActive
                    ? 'border-slate-800 text-slate-900'
                    : 'border-transparent text-slate-600 hover:text-slate-800 hover:border-slate-300'
                }`}
              >
                <Icon className="w-4 h-4" />
                {tab.label}
              </button>
            );
          })}
        </nav>
      </div>

      {/* General tab */}
      {activeTab === 'general' && (
        <div className="space-y-4" data-testid="settings-general-tab">
          <SettingField
            label="Platform Name"
            value={settings.platform_name || 'ForgeCircle'}
            onChange={(v) => setSettings({ ...settings, platform_name: v })}
            onSave={() => handleSave('platform_name', settings.platform_name)}
            disabled={saving}
            canEdit={canManageSettings}
          />
          <SettingField
            label="Support Email"
            value={settings.support_email || ''}
            onChange={(v) => setSettings({ ...settings, support_email: v })}
            onSave={() => handleSave('support_email', settings.support_email)}
            disabled={saving}
            canEdit={canManageSettings}
            placeholder="support@forgecircle.com"
          />
        </div>
      )}

      {/* SMTP tab */}
      {activeTab === 'smtp' && (
        <div className="space-y-4" data-testid="settings-smtp-tab">
          <SettingField
            label="SMTP Host"
            value={settings.smtp_host || ''}
            onChange={(v) => setSettings({ ...settings, smtp_host: v })}
            onSave={() => handleSave('smtp_host', settings.smtp_host)}
            disabled={saving}
            canEdit={canConfigureSmtp}
            placeholder="smtp.gmail.com"
          />
          <SettingField
            label="SMTP Port"
            type="number"
            value={String(settings.smtp_port || 587)}
            onChange={(v) => setSettings({ ...settings, smtp_port: parseInt(v, 10) })}
            onSave={() => handleSave('smtp_port', settings.smtp_port)}
            disabled={saving}
            canEdit={canConfigureSmtp}
          />
          <SettingField
            label="SMTP Username"
            value={settings.smtp_username || ''}
            onChange={(v) => setSettings({ ...settings, smtp_username: v })}
            onSave={() => handleSave('smtp_username', settings.smtp_username)}
            disabled={saving}
            canEdit={canConfigureSmtp}
          />
          <SettingField
            label="From Email"
            value={settings.smtp_from_email || ''}
            onChange={(v) => setSettings({ ...settings, smtp_from_email: v })}
            onSave={() => handleSave('smtp_from_email', settings.smtp_from_email)}
            disabled={saving}
            canEdit={canConfigureSmtp}
            placeholder="noreply@forgecircle.com"
          />
          <p className="text-xs text-slate-500">
            SMTP password is managed via environment variables and is not editable here.
          </p>
        </div>
      )}

      {/* Storage tab */}
      {activeTab === 'storage' && (
        <div className="space-y-4" data-testid="settings-storage-tab">
          <SettingField
            label="Storage Provider"
            value={settings.storage_provider || 'supabase'}
            onChange={(v) => setSettings({ ...settings, storage_provider: v })}
            onSave={() => handleSave('storage_provider', settings.storage_provider)}
            disabled={saving}
            canEdit={canManageStorage}
          />
          <SettingField
            label="Storage Bucket"
            value={settings.storage_bucket || ''}
            onChange={(v) => setSettings({ ...settings, storage_bucket: v })}
            onSave={() => handleSave('storage_bucket', settings.storage_bucket)}
            disabled={saving}
            canEdit={canManageStorage}
            placeholder="forgecircle-assets"
          />
          <div className="bg-slate-50 rounded-lg p-4">
            <div className="flex items-center gap-2 text-sm text-slate-700">
              <CheckCircleIcon className="w-5 h-5 text-green-600" />
              <span>Storage is managed by Supabase. Configuration here overrides defaults for file uploads.</span>
            </div>
          </div>
        </div>
      )}

      {/* Feature Flags tab */}
      {activeTab === 'flags' && (
        <div className="space-y-4" data-testid="settings-flags-tab">
          <p className="text-sm text-slate-600">
            Feature flags control which features are enabled for tenants. Override tenant-level flags here for platform-wide enforcement.
          </p>
          <div className="bg-amber-50 border border-amber-200 rounded-lg p-4">
            <p className="text-sm text-amber-800">
              Feature flag management is handled via the SuperAdminPanel. This tab provides a read-only overview.
            </p>
          </div>
          <a
            href="/platform/access-control"
            className="inline-flex items-center gap-2 text-sm text-slate-800 hover:text-slate-900 font-medium"
          >
            Go to Access Control →
          </a>
        </div>
      )}
    </div>
  );
}

// ─── Reusable setting field ─────────────────────────────────
function SettingField({ label, value, onChange, onSave, disabled, canEdit, type = 'text', placeholder = '' }) {
  const [localValue, setLocalValue] = useState(value);

  useEffect(() => { setLocalValue(value); }, [value]);

  return (
    <div className="flex items-center justify-between gap-4 py-3 border-b border-slate-100">
      <div className="flex-1">
        <label className="block text-sm font-medium text-slate-800">{label}</label>
      </div>
      <div className="flex items-center gap-2">
        <input
          type={type}
          value={localValue}
          onChange={(e) => setLocalValue(e.target.value)}
          onBlur={() => onChange(localValue)}
          disabled={!canEdit || disabled}
          placeholder={placeholder}
          className="px-3 py-1.5 text-sm border border-slate-300 rounded-md focus:ring-2 focus:ring-slate-400 focus:border-transparent disabled:bg-slate-50 disabled:text-slate-500"
        />
        {canEdit && (
          <button
            onClick={onSave}
            disabled={disabled || localValue === value}
            className="px-3 py-1.5 text-sm font-medium text-white bg-slate-800 rounded-md hover:bg-slate-900 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            Save
          </button>
        )}
      </div>
    </div>
  );
}
