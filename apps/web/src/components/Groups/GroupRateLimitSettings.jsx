import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import { toast } from 'react-hot-toast';
import { format } from 'date-fns';
import {
  Gauge,
  Save,
  Loader2,
  RefreshCw,
  TrendingUp,
  Info,
  MessageSquare,
  FileText,
  Flag,
} from 'lucide-react';
import { getGroupRateLimits, updateGroupRateLimits } from '../../api/groups';
import { getFriendlyErrorMessage } from '../../utils/errors';

/* ------------------------------------------------------------------ */
/*  GroupRateLimitSettings                                              */
/*  - Shows current per-user rate-limit usage from group_rate_limits   */
/*  - Allows group admins to configure intended max limits             */
/* ------------------------------------------------------------------ */

const ACTION_LABELS = {
  group_create: { label: 'Group Creation', icon: TrendingUp, color: 'text-blue-600' },
  group_join: { label: 'Group Joins', icon: TrendingUp, color: 'text-green-600' },
  group_post: { label: 'Posts', icon: FileText, color: 'text-purple-600' },
  group_comment: { label: 'Comments', icon: MessageSquare, color: 'text-indigo-600' },
  report_post: { label: 'Reports', icon: Flag, color: 'text-red-600' },
};

const DEFAULT_LIMITS = {
  maxPostsPerHour: 10,
  maxCommentsPerHour: 20,
  maxReportsPerDay: 10,
};

function displayName(profile) {
  if (!profile) return 'Unknown user';
  return profile.full_name || `${profile.first_name || ''} ${profile.last_name || ''}`.trim() || 'Unknown user';
}

export default function GroupRateLimitSettings({ groupId, isAdmin }) {
  const [usage, setUsage] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [settings, setSettings] = useState(DEFAULT_LIMITS);

  const fetchUsage = useCallback(async () => {
    setLoading(true);
    try {
      const data = await getGroupRateLimits(groupId);
      setUsage(data || []);
    } catch (err) {
      toast.error(getFriendlyErrorMessage(err, 'Failed to load rate limit data'));
    } finally {
      setLoading(false);
    }
  }, [groupId]);

  useEffect(() => {
    fetchUsage();
  }, [fetchUsage]);

  const handleSave = useCallback(async () => {
    setSaving(true);
    try {
      await updateGroupRateLimits(groupId, settings);
      toast.success('Rate limit settings saved');
    } catch (err) {
      toast.error(getFriendlyErrorMessage(err, 'Failed to save rate limit settings'));
    } finally {
      setSaving(false);
    }
  }, [groupId, settings]);

  if (!isAdmin) {
    return (
      <div className="bg-white rounded-lg shadow-md p-8 text-center">
        <Gauge className="h-10 w-10 text-gray-300 mx-auto mb-3" />
        <p className="text-gray-600">Only group admins can configure rate limits.</p>
      </div>
    );
  }

  return (
    <div className="space-y-5">
      {/* Settings card */}
      <div className="bg-white rounded-lg shadow-md border border-gray-200 p-5">
        <div className="flex items-center gap-2 mb-4">
          <Gauge className="w-5 h-5 text-blue-600" />
          <h3 className="text-lg font-semibold text-gray-900">Rate Limit Settings</h3>
        </div>

        <div className="bg-blue-50 border border-blue-200 rounded-md p-3 mb-4 flex items-start gap-2">
          <Info className="w-4 h-4 text-blue-600 flex-shrink-0 mt-0.5" />
          <p className="text-xs text-blue-800">
            Set the maximum number of actions a member can perform within a time window.
            These limits help prevent spam and maintain group quality.
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Max Posts / Hour
            </label>
            <input
              type="number"
              min="1"
              max="100"
              value={settings.maxPostsPerHour}
              onChange={(e) => setSettings((s) => ({ ...s, maxPostsPerHour: Number(e.target.value) }))}
              className="w-full px-3 py-2 border border-gray-300 rounded-md text-sm focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Max Comments / Hour
            </label>
            <input
              type="number"
              min="1"
              max="100"
              value={settings.maxCommentsPerHour}
              onChange={(e) => setSettings((s) => ({ ...s, maxCommentsPerHour: Number(e.target.value) }))}
              className="w-full px-3 py-2 border border-gray-300 rounded-md text-sm focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Max Reports / Day
            </label>
            <input
              type="number"
              min="1"
              max="50"
              value={settings.maxReportsPerDay}
              onChange={(e) => setSettings((s) => ({ ...s, maxReportsPerDay: Number(e.target.value) }))}
              className="w-full px-3 py-2 border border-gray-300 rounded-md text-sm focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
        </div>

        <div className="flex justify-end mt-4">
          <button
            onClick={handleSave}
            disabled={saving}
            className="inline-flex items-center px-4 py-2 text-sm font-medium text-white bg-blue-600 rounded-md hover:bg-blue-700 disabled:opacity-50"
          >
            {saving ? <Loader2 className="w-4 h-4 mr-1.5 animate-spin" /> : <Save className="w-4 h-4 mr-1.5" />}
            Save Settings
          </button>
        </div>
      </div>

      {/* Current usage card */}
      <div className="bg-white rounded-lg shadow-md border border-gray-200 overflow-hidden">
        <div className="flex items-center justify-between px-5 py-3 border-b border-gray-200 bg-gray-50">
          <div className="flex items-center gap-2">
            <TrendingUp className="w-5 h-5 text-gray-600" />
            <h3 className="text-lg font-semibold text-gray-900">Current Rate Limit Usage</h3>
          </div>
          <button
            onClick={fetchUsage}
            className="inline-flex items-center px-3 py-1.5 text-sm text-gray-600 bg-white border border-gray-300 rounded-md hover:bg-gray-50"
          >
            <RefreshCw className={`w-4 h-4 mr-1 ${loading ? 'animate-spin' : ''}`} />
            Refresh
          </button>
        </div>

        {loading ? (
          <div className="p-8 text-center text-gray-500">
            <Loader2 className="h-6 w-6 animate-spin mx-auto mb-2" />
            Loading usage data...
          </div>
        ) : usage.length === 0 ? (
          <div className="p-8 text-center">
            <Gauge className="h-10 w-10 text-gray-300 mx-auto mb-3" />
            <p className="text-gray-600 font-medium">No rate limit activity yet</p>
            <p className="text-sm text-gray-400 mt-1">Member actions will appear here as they use the group.</p>
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-5 py-2 text-left text-xs font-medium text-gray-500 uppercase">Member</th>
                  <th className="px-5 py-2 text-left text-xs font-medium text-gray-500 uppercase">Action</th>
                  <th className="px-5 py-2 text-left text-xs font-medium text-gray-500 uppercase">Count</th>
                  <th className="px-5 py-2 text-left text-xs font-medium text-gray-500 uppercase">Window Start</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-100">
                {usage.map((row) => {
                  const actionInfo = ACTION_LABELS[row.action_type] || { label: row.action_type, icon: Flag, color: 'text-gray-600' };
                  const Icon = actionInfo.icon;
                  return (
                    <tr key={row.id} className="hover:bg-gray-50">
                      <td className="px-5 py-2 text-sm text-gray-800">{displayName(row.profile)}</td>
                      <td className="px-5 py-2 text-sm">
                        <span className={`inline-flex items-center ${actionInfo.color}`}>
                          <Icon className="w-3.5 h-3.5 mr-1" />
                          {actionInfo.label}
                        </span>
                      </td>
                      <td className="px-5 py-2 text-sm text-gray-700">
                        <span className="font-medium">{row.count}</span>
                      </td>
                      <td className="px-5 py-2 text-sm text-gray-500">
                        {format(new Date(row.window_start), 'MMM d, yyyy h:mm a')}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}

GroupRateLimitSettings.propTypes = {
  groupId: PropTypes.string.isRequired,
  isAdmin: PropTypes.bool,
};
