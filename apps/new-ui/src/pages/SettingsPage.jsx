import { useState, useEffect } from 'react';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/contexts/AuthContext';
import { useToast } from '@/components/Toast';
import ConfirmDialog from '@/components/ConfirmDialog';
import { Bell, Shield, Mail, Lock } from 'lucide-react';

export default function SettingsPage() {
  const { user } = useAuth();
  const toast = useToast();
  const [activeTab, setActiveTab] = useState('notifications');
  const [resetDialogOpen, setResetDialogOpen] = useState(false);
  const [resetLoading, setResetLoading] = useState(false);
  const [prefs, setPrefs] = useState(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState(null);
  const [success, setSuccess] = useState(false);

  useEffect(() => {
    const fetchPrefs = async () => {
      if (!user) return;
      try {
        const { data, err } = await supabase
          .from('notification_preferences')
          .select('*')
          .eq('user_id', user.id)
          .single();
        if (err && err.code !== 'PGRST116') throw err;
        setPrefs(data || {
          email_notifications: true,
          push_notifications: true,
          event_reminders: true,
          job_alerts: true,
          mentorship_updates: true,
          weekly_digest: false,
        });
      } catch (e) {
        setError(e.message);
      } finally {
        setLoading(false);
      }
    };
    fetchPrefs();
  }, [user]);

  const handleToggle = (key) => {
    setPrefs({ ...prefs, [key]: !prefs[key] });
  };

  const handleSave = async () => {
    setSaving(true);
    setError(null);
    setSuccess(false);
    const prevPrefs = { ...prefs };
    try {
      setSuccess(true);
      const { err } = await supabase
        .from('notification_preferences')
        .upsert({ ...prefs, user_id: user.id });
      if (err) {
        setPrefs(prevPrefs);
        throw err;
      }
      setTimeout(() => setSuccess(false), 3000);
      toast.success('Settings saved!');
    } catch (e) {
      setSuccess(false);
      setError(e.message || 'Failed to save settings');
      toast.error('Failed to save settings');
    } finally {
      setSaving(false);
    }
  };

  const tabs = [
    { id: 'notifications', label: 'Notifications', icon: Bell },
    { id: 'security', label: 'Security', icon: Shield },
  ];

  const notifFields = [
    { key: 'email_notifications', label: 'Email Notifications', desc: 'Receive notifications via email' },
    { key: 'push_notifications', label: 'Push Notifications', desc: 'Receive push notifications in browser' },
    { key: 'event_reminders', label: 'Event Reminders', desc: 'Get reminded about upcoming events' },
    { key: 'job_alerts', label: 'Job Alerts', desc: 'New job postings matching your interests' },
    { key: 'mentorship_updates', label: 'Mentorship Updates', desc: 'Updates on your mentorship sessions' },
    { key: 'weekly_digest', label: 'Weekly Digest', desc: 'A weekly summary of activity' },
  ];

  return (
    <div>
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Settings</h1>
        <p className="mt-1 text-sm text-gray-600">Manage your account preferences</p>
      </div>

      {/* Tabs */}
      <div className="mb-6 flex gap-2 border-b border-gray-200">
        {tabs.map(({ id, label, icon: Icon }) => (
          <button
            key={id}
            onClick={() => setActiveTab(id)}
            className={`flex items-center gap-2 border-b-2 px-4 py-2.5 text-sm font-medium transition ${
              activeTab === id
                ? 'border-brand-600 text-brand-600'
                : 'border-transparent text-gray-500 hover:text-gray-700'
            }`}
          >
            <Icon className="h-4 w-4" />
            {label}
          </button>
        ))}
      </div>

      {error && <div className="mb-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">{error}</div>}
      {success && <div className="mb-4 rounded-lg bg-green-50 p-3 text-sm text-green-700">Settings saved!</div>}

      {activeTab === 'notifications' && (
        <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
          {loading ? (
            <div className="flex justify-center py-8">
              <div className="h-8 w-8 animate-spin rounded-full border-4 border-brand-200 border-t-brand-600" />
            </div>
          ) : (
            <>
              <div className="space-y-4">
                {notifFields.map(({ key, label, desc }) => (
                  <div key={key} className="flex items-center justify-between border-b border-gray-100 pb-4 last:border-0">
                    <div>
                      <p className="text-sm font-medium text-gray-900">{label}</p>
                      <p className="text-xs text-gray-500">{desc}</p>
                    </div>
                    <button
                      onClick={() => handleToggle(key)}
                      className={`relative inline-flex h-6 w-11 items-center rounded-full transition ${
                        prefs?.[key] ? 'bg-brand-600' : 'bg-gray-200'
                      }`}
                    >
                      <span
                        className={`inline-block h-4 w-4 transform rounded-full bg-white transition ${
                          prefs?.[key] ? 'translate-x-6' : 'translate-x-1'
                        }`}
                      />
                    </button>
                  </div>
                ))}
              </div>
              <div className="mt-6">
                <button
                  onClick={handleSave}
                  disabled={saving}
                  className="rounded-lg bg-brand-600 px-6 py-2 text-sm font-semibold text-white transition hover:bg-brand-700 disabled:opacity-60"
                >
                  {saving ? 'Saving...' : 'Save Preferences'}
                </button>
              </div>
            </>
          )}
        </div>
      )}

      {activeTab === 'security' && (
        <div className="space-y-6">
          <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
            <div className="mb-4 flex items-center gap-3">
              <Mail className="h-5 w-5 text-gray-400" />
              <div>
                <p className="text-sm font-medium text-gray-900">Email Address</p>
                <p className="text-sm text-gray-500">{user?.email}</p>
              </div>
            </div>
          </div>

          <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
            <div className="mb-4 flex items-center gap-3">
              <Lock className="h-5 w-5 text-gray-400" />
              <h3 className="text-sm font-medium text-gray-900">Password</h3>
            </div>
            <button
              onClick={() => setResetDialogOpen(true)}
              className="rounded-lg border border-gray-300 px-4 py-2 text-sm font-medium text-gray-600 transition hover:bg-gray-50"
            >
              Send Reset Link
            </button>
          </div>

          <ConfirmDialog
            open={resetDialogOpen}
            title="Send Password Reset Link"
            message={`A password reset link will be sent to ${user?.email}. Continue?`}
            confirmLabel="Send Link"
            loading={resetLoading}
            onConfirm={async () => {
              setResetLoading(true);
              try {
                const { err } = await supabase.auth.resetPasswordForEmail(user?.email, {
                  redirectTo: `${window.location.origin}/login`,
                });
                if (err) {
                  toast.error('Failed to send reset link');
                } else {
                  toast.success('Password reset link sent to your email');
                }
              } catch {
                toast.error('Failed to send reset link');
              } finally {
                setResetLoading(false);
                setResetDialogOpen(false);
              }
            }}
            onCancel={() => setResetDialogOpen(false)}
          />

          <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
            <div className="mb-4 flex items-center gap-3">
              <Shield className="h-5 w-5 text-gray-400" />
              <h3 className="text-sm font-medium text-gray-900">Account Security</h3>
            </div>
            <div className="space-y-2 text-sm text-gray-600">
              <p>Two-factor authentication: Not enabled</p>
              <p>Last sign-in: {user?.last_sign_in_at ? new Date(user.last_sign_in_at).toLocaleString() : 'N/A'}</p>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
