import React, { useState, useEffect, useCallback } from 'react';
import { toast } from 'react-hot-toast';
import { toFriendlyToast } from '../../utils/errors';
import logger from '../../utils/logger';
import {
  Power,
  RefreshCw,
  Loader2,
  AlertTriangle,
  CheckCircle2,
  XCircle,
  Search,
  Layers,
  Tag,
} from 'lucide-react';
import { getFeatureFlags, toggleFeatureFlag, getFeatureFlagDependencies } from '../../api/admin';

/* ------------------------------------------------------------------ */
/*  FeatureFlagToggle                                                  */
/*  - Lists all feature flags with enabled/disabled state              */
/*  - Toggle switch for each flag with confirmation dialog             */
/*  - Shows flag metadata + dependency warnings                        */
/*  - Restricted to platform_owner (gated by parent FeatureCoverageConsole) */
/* ------------------------------------------------------------------ */

function ToggleSwitch({ enabled, onToggle, disabled }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={enabled}
      onClick={onToggle}
      disabled={disabled}
      className={`relative inline-flex h-6 w-11 flex-shrink-0 cursor-pointer rounded-full border-2 border-transparent transition-colors duration-200 ease-in-out focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50 ${
        enabled ? 'bg-green-500' : 'bg-gray-300'
      }`}
    >
      <span
        aria-hidden="true"
        className={`pointer-events-none inline-block h-5 w-5 transform rounded-full bg-white shadow ring-0 transition duration-200 ease-in-out ${
          enabled ? 'translate-x-5' : 'translate-x-0'
        }`}
      />
    </button>
  );
}

// Mock flags for preview mode
const MOCK_FLAGS = [
  { key: 'directory_enabled', enabled: true },
  { key: 'jobs_enabled', enabled: true },
  { key: 'events_enabled', enabled: true },
  { key: 'mentorship_enabled', enabled: true },
  { key: 'groups_enabled', enabled: true },
  { key: 'alumni_giving_enabled', enabled: true },
  { key: 'group_campaigns_enabled', enabled: false },
  { key: 'event_payments_enabled', enabled: true },
  { key: 'content_reports_enabled', enabled: true },
  { key: 'placements_enabled', enabled: false },
];

export default function FeatureFlagToggle({ preview = false }) {
  const [flags, setFlags] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [search, setSearch] = useState('');
  const [toggling, setToggling] = useState(null); // flagKey being toggled
  const [confirmToggle, setConfirmToggle] = useState(null); // { flag, newEnabled, deps }

  const fetchFlags = useCallback(async () => {
    if (preview) {
      setFlags(MOCK_FLAGS);
      setLoading(false);
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const data = await getFeatureFlags();
      setFlags(data);
    } catch (err) {
      logger.error('Error fetching feature flags:', err);
      setError(err.message || 'Failed to load feature flags');
      toFriendlyToast(toast, err, 'Could not load feature flags.');
    } finally {
      setLoading(false);
    }
  }, [preview]);

  useEffect(() => {
    fetchFlags();
  }, [fetchFlags]);

  const handleToggleClick = useCallback(async (flag) => {
    const newEnabled = !flag.enabled;
    setToggling(flag.key);

    // Fetch dependencies for warning before confirming
    let deps = [];
    if (!newEnabled) {
      // Disabling — check what depends on this flag
      try {
        deps = await getFeatureFlagDependencies(flag.key);
      } catch (err) {
        logger.warn('[FeatureFlagToggle] could not fetch deps', err?.message);
      }
    }

    setConfirmToggle({ flag, newEnabled, deps });
    setToggling(null);
  }, []);

  const handleConfirmToggle = useCallback(async () => {
    if (!confirmToggle) return;
    const { flag, newEnabled } = confirmToggle;
    setToggling(flag.key);
    try {
      if (preview) {
        setFlags((prev) =>
          prev.map((f) => (f.key === flag.key ? { ...f, enabled: newEnabled } : f))
        );
        toast.success(`Feature "${flag.key}" ${newEnabled ? 'enabled' : 'disabled'}`);
      } else {
        await toggleFeatureFlag(flag.key, newEnabled);
        setFlags((prev) =>
          prev.map((f) => (f.key === flag.key ? { ...f, enabled: newEnabled } : f))
        );
        toast.success(`Feature "${flag.key}" ${newEnabled ? 'enabled' : 'disabled'}`);
      }
      setConfirmToggle(null);
    } catch (err) {
      toFriendlyToast(toast, err, `Failed to toggle "${flag.key}".`);
    } finally {
      setToggling(null);
    }
  }, [confirmToggle, preview]);

  const filtered = flags.filter((f) =>
    f.key.toLowerCase().includes(search.toLowerCase())
  );

  const enabledCount = flags.filter((f) => f.enabled).length;
  const disabledCount = flags.length - enabledCount;

  return (
    <div className="space-y-4">
      {/* Header */}
      <div className="bg-white p-5 rounded-lg shadow-md border border-gray-200">
        <div className="flex items-center justify-between">
          <div className="flex items-center">
            <div className="p-2.5 bg-indigo-100 rounded-full mr-3">
              <Power className="h-6 w-6 text-indigo-600" />
            </div>
            <div>
              <h3 className="text-xl font-bold text-gray-800">Feature Flag Toggles</h3>
              <p className="text-sm text-gray-600 mt-0.5">
                Enable or disable product features. Changes affect all users immediately.
              </p>
            </div>
          </div>
          <button
            onClick={fetchFlags}
            disabled={loading}
            className="inline-flex items-center px-3 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-md hover:bg-gray-50 disabled:opacity-50"
          >
            <RefreshCw className={`h-4 w-4 mr-1 ${loading ? 'animate-spin' : ''}`} />
            Refresh
          </button>
        </div>
      </div>

      {/* Summary */}
      <div className="grid grid-cols-3 gap-4">
        <div className="bg-white p-4 rounded-lg shadow-md border border-gray-200">
          <div className="text-2xl font-bold text-gray-800">{flags.length}</div>
          <div className="text-sm text-gray-500">Total Flags</div>
        </div>
        <div className="bg-white p-4 rounded-lg shadow-md border border-gray-200">
          <div className="text-2xl font-bold text-green-600">{enabledCount}</div>
          <div className="text-sm text-gray-500">Enabled</div>
        </div>
        <div className="bg-white p-4 rounded-lg shadow-md border border-gray-200">
          <div className="text-2xl font-bold text-gray-400">{disabledCount}</div>
          <div className="text-sm text-gray-500">Disabled</div>
        </div>
      </div>

      {/* Error */}
      {error && (
        <div className="bg-red-50 border-l-4 border-red-500 p-4 rounded-md">
          <div className="flex">
            <AlertTriangle className="h-5 w-5 text-red-500 mr-2 flex-shrink-0" />
            <div>
              <p className="text-sm text-red-700 font-medium">Failed to load feature flags</p>
              <p className="text-sm text-red-600 mt-1">{error}</p>
            </div>
          </div>
        </div>
      )}

      {/* Search + List */}
      {!error && (
        <div className="bg-white rounded-lg shadow-md border border-gray-200 overflow-hidden">
          {/* Search bar */}
          <div className="flex items-center gap-3 px-4 py-3 border-b border-gray-200 bg-gray-50">
            <div className="relative flex-1 max-w-sm">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-gray-400" />
              <input
                type="text"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search flags..."
                className="w-full pl-9 pr-3 py-1.5 text-sm border border-gray-300 rounded-md focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
              />
            </div>
            <div className="ml-auto text-sm text-gray-400">
              {filtered.length} of {flags.length} flags
            </div>
          </div>

          {/* Flag list */}
          {loading ? (
            <div className="p-8 text-center text-gray-500">
              <Loader2 className="h-6 w-6 animate-spin mx-auto mb-2" />
              Loading feature flags...
            </div>
          ) : filtered.length === 0 ? (
            <div className="p-8 text-center text-gray-500">
              <Power className="h-10 w-10 text-gray-300 mx-auto mb-3" />
              <p className="font-medium text-gray-600">No feature flags found</p>
              <p className="text-sm text-gray-400 mt-1">
                {search ? 'Try a different search term.' : 'Feature flags will appear here once seeded.'}
              </p>
            </div>
          ) : (
            <div className="divide-y divide-gray-100">
              {filtered.map((flag) => (
                <div
                  key={flag.key}
                  className="px-4 py-3 flex items-center justify-between gap-4 hover:bg-gray-50 transition-colors"
                >
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-2">
                      <code className="text-sm font-medium text-gray-900">{flag.key}</code>
                      <span
                        className={`inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium ${
                          flag.enabled
                            ? 'bg-green-100 text-green-700'
                            : 'bg-gray-100 text-gray-500'
                        }`}
                      >
                        {flag.enabled ? (
                          <><CheckCircle2 className="w-3 h-3 mr-1" />Enabled</>
                        ) : (
                          <><XCircle className="w-3 h-3 mr-1" />Disabled</>
                        )}
                      </span>
                    </div>
                    <p className="text-xs text-gray-400 mt-0.5">
                      Flag key — controls feature availability for all users
                    </p>
                  </div>
                  <div className="flex items-center gap-3">
                    {toggling === flag.key && (
                      <Loader2 className="w-4 h-4 text-gray-400 animate-spin" />
                    )}
                    <ToggleSwitch
                      enabled={flag.enabled}
                      onToggle={() => handleToggleClick(flag)}
                      disabled={toggling === flag.key}
                    />
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* Confirmation dialog */}
      {confirmToggle && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-50 p-4">
          <div className="bg-white rounded-lg shadow-xl max-w-lg w-full p-6">
            <div className="flex items-start gap-3 mb-4">
              <div className={`flex-shrink-0 p-2 rounded-full ${
                confirmToggle.newEnabled ? 'bg-green-50' : 'bg-red-50'
              }`}>
                {confirmToggle.newEnabled ? (
                  <CheckCircle2 className="w-5 h-5 text-green-600" />
                ) : (
                  <AlertTriangle className="w-5 h-5 text-red-600" />
                )}
              </div>
              <div className="flex-1">
                <h3 className="text-lg font-semibold text-gray-900">
                  {confirmToggle.newEnabled ? 'Enable' : 'Disable'} feature flag
                </h3>
                <p className="text-sm text-gray-600 mt-1">
                  You are about to <strong>{confirmToggle.newEnabled ? 'enable' : 'disable'}</strong>{' '}
                  <code className="px-1 py-0.5 bg-gray-100 rounded text-sm">{confirmToggle.flag.key}</code>.
                  {confirmToggle.newEnabled
                    ? ' This will make the feature available to all users.'
                    : ' This will disable the feature for all users immediately.'}
                </p>
              </div>
            </div>

            {/* Dependency warning */}
            {!confirmToggle.newEnabled && confirmToggle.deps.length > 0 && (
              <div className="bg-red-50 border border-red-200 rounded-md p-3 mb-4">
                <div className="flex items-center gap-2 mb-2">
                  <Layers className="w-4 h-4 text-red-600" />
                  <p className="text-sm font-medium text-red-800">
                    {confirmToggle.deps.length} feature(s) depend on this flag:
                  </p>
                </div>
                <div className="space-y-1.5">
                  {confirmToggle.deps.map((dep, i) => (
                    <div key={i} className="flex items-center gap-2 text-xs">
                      <Tag className="w-3 h-3 text-red-500 flex-shrink-0" />
                      <code className="text-red-700 font-medium">{dep.feature_key}</code>
                      <span className="px-1.5 py-0.5 bg-red-100 text-red-700 rounded text-xs">
                        {dep.dependency_type.replace('_', ' ')}
                      </span>
                      {dep.notes && <span className="text-red-500">— {dep.notes}</span>}
                    </div>
                  ))}
                </div>
                <p className="text-xs text-red-600 mt-2">
                  Disabling this flag may break dependent features. Proceed with caution.
                </p>
              </div>
            )}

            <div className="flex justify-end gap-2">
              <button
                onClick={() => setConfirmToggle(null)}
                className="px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-md hover:bg-gray-50"
              >
                Cancel
              </button>
              <button
                onClick={handleConfirmToggle}
                disabled={toggling === confirmToggle.flag.key}
                className={`px-4 py-2 text-sm font-medium text-white rounded-md disabled:opacity-50 ${
                  confirmToggle.newEnabled ? 'bg-green-600 hover:bg-green-700' : 'bg-red-600 hover:bg-red-700'
                }`}
              >
                {toggling === confirmToggle.flag.key ? (
                  <Loader2 className="w-4 h-4 animate-spin" />
                ) : (
                  `Confirm ${confirmToggle.newEnabled ? 'Enable' : 'Disable'}`
                )}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
