import React, { useState, useEffect, useCallback } from 'react';
import { getFeatureCatalog } from '../../utils/supabase';
import { usePermissions } from '../../hooks/usePermissions';
import { mockFeatureCatalog } from './previewMockData';
import FeatureFlagToggle from './FeatureFlagToggle';
import PermissionMatrixViewer from './PermissionMatrixViewer';
import toast from 'react-hot-toast';
import { toFriendlyToast } from '../../utils/errors';
import logger from '../../utils/logger';
import {
  ShieldCheckIcon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  CircleStackIcon,
  ArrowPathIcon,
  PowerIcon,
  ListBulletIcon,
  LockClosedIcon,
} from '@heroicons/react/24/outline';

// ─── Readiness badge colors ──────────────────────────────────────────────────

const READINESS_STYLES = {
  ready: { bg: 'bg-[var(--fc-success-soft)]', text: 'text-[var(--fc-success-text)]', icon: CheckCircleIcon, label: 'Ready' },
  in_progress: { bg: 'bg-[var(--fc-accent-soft)]', text: 'text-[var(--fc-accent-text)]', icon: ExclamationTriangleIcon, label: 'In Progress' },
  planned: { bg: 'bg-[var(--fc-primary-soft)]', text: 'text-[var(--fc-primary-text)]', icon: CircleStackIcon, label: 'Planned' },
  deprecated: { bg: 'bg-[var(--fc-border-soft)]', text: 'text-[var(--fc-text-body)]', icon: ExclamationTriangleIcon, label: 'Deprecated' },
  unknown: { bg: 'bg-[var(--fc-error-soft)]', text: 'text-[var(--fc-error-text)]', icon: ExclamationTriangleIcon, label: 'Unknown' },
};

function ReadinessBadge({ status }) {
  const style = READINESS_STYLES[status] || READINESS_STYLES.unknown;
  const Icon = style.icon;
  return (
    <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${style.bg} ${style.text}`}>
      <Icon className="h-3 w-3 mr-1" />
      {style.label}
    </span>
  );
}

// ─── Dependency type badge ───────────────────────────────────────────────────

const DEP_STYLES = {
  requires: 'bg-[var(--fc-error-soft)] text-[var(--fc-error-text)]',
  recommends: 'bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]',
  conflicts_with: 'bg-[var(--fc-error-soft)] text-[var(--fc-error-text)]',
  unsafe_without: 'bg-[var(--fc-accent-soft)] text-[var(--fc-accent-text)]',
};

function DependencyBadge({ type }) {
  const style = DEP_STYLES[type] || 'bg-[var(--fc-border-soft)] text-[var(--fc-text-body)]';
  return (
    <span className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-medium ${style}`}>
      {type.replace('_', ' ')}
    </span>
  );
}

// ─── Feature row ─────────────────────────────────────────────────────────────

function FeatureRow({ feature }) {
  const [expanded, setExpanded] = useState(false);
  const deps = feature.feature_dependencies || [];
  const perms = feature.feature_role_permissions || [];
  const routes = feature.routes || [];

  return (
    <>
      <tr
        className="hover:bg-[var(--fc-surface-soft)] cursor-pointer"
        role="button"
        tabIndex={0}
        onClick={() => setExpanded(!expanded)}
        onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); setExpanded(!expanded); } }}
      >
        <td className="px-6 py-4 whitespace-nowrap text-sm font-medium text-[var(--fc-text-heading)]">
          {feature.feature_key}
        </td>
        <td className="px-6 py-4 whitespace-nowrap text-sm text-[var(--fc-text-muted)]">
          {feature.module}
        </td>
        <td className="px-6 py-4 whitespace-nowrap text-sm text-[var(--fc-text-heading)]">
          {feature.display_name}
        </td>
        <td className="px-6 py-4 whitespace-nowrap">
          <ReadinessBadge status={feature.readiness_status} />
        </td>
        <td className="px-6 py-4 whitespace-nowrap text-sm text-[var(--fc-text-muted)]">
          {routes.length}
        </td>
        <td className="px-6 py-4 whitespace-nowrap text-sm text-[var(--fc-text-muted)]">
          {deps.length}
        </td>
        <td className="px-6 py-4 whitespace-nowrap text-sm text-[var(--fc-text-muted)]">
          {perms.length}
        </td>
        <td className="px-6 py-4 whitespace-nowrap text-sm text-[var(--fc-text-muted)]">
          {expanded ? '▲' : '▼'}
        </td>
      </tr>
      {expanded && (
        <tr className="bg-[var(--fc-surface-soft)]">
          <td colSpan={8} className="px-6 py-4">
            <div className="space-y-4">
              {/* Description */}
              {feature.description && (
                <div>
                  <h4 className="text-xs font-semibold text-[var(--fc-text-muted)] uppercase mb-1">Description</h4>
                  <p className="text-sm text-[var(--fc-text-body)]">{feature.description}</p>
                </div>
              )}

              {/* Routes */}
              <div>
                <h4 className="text-xs font-semibold text-[var(--fc-text-muted)] uppercase mb-1">Routes ({routes.length})</h4>
                <div className="flex flex-wrap gap-1">
                  {routes.map((r, i) => (
                    <code key={i} className="text-xs bg-[var(--fc-surface)] px-2 py-0.5 rounded border border-[var(--fc-border)] text-[var(--fc-text-body)]">
                      {r}
                    </code>
                  ))}
                </div>
              </div>

              {/* Dependencies */}
              <div>
                <h4 className="text-xs font-semibold text-[var(--fc-text-muted)] uppercase mb-1">Dependencies ({deps.length})</h4>
                {deps.length === 0 ? (
                  <p className="text-sm text-[var(--fc-text-muted)]">No dependencies declared.</p>
                ) : (
                  <div className="space-y-1">
                    {deps.map((d, i) => (
                      <div key={i} className="flex items-center gap-2">
                        <DependencyBadge type={d.dependency_type} />
                        <code className="text-sm text-[var(--fc-text-body)]">{d.depends_on_feature_key}</code>
                        {d.notes && <span className="text-xs text-[var(--fc-text-muted)]">— {d.notes}</span>}
                      </div>
                    ))}
                  </div>
                )}
              </div>

              {/* Role Permissions */}
              <div>
                <h4 className="text-xs font-semibold text-[var(--fc-text-muted)] uppercase mb-1">Role Permissions ({perms.length})</h4>
                {perms.length === 0 ? (
                  <p className="text-sm text-[var(--fc-text-muted)]">No role permissions declared.</p>
                ) : (
                  <div className="flex flex-wrap gap-2">
                    {perms.map((p, i) => (
                      <span key={i} className="text-xs bg-[var(--fc-surface)] px-2 py-1 rounded border border-[var(--fc-border)]">
                        <span className="font-medium text-[var(--fc-text-body)]">{p.role}</span>
                        <span className="text-[var(--fc-text-muted)] mx-1">→</span>
                        <code className="text-[var(--fc-text-body)]">{p.permission_key}</code>
                      </span>
                    ))}
                  </div>
                )}
              </div>

              {/* Backend bindings */}
              {feature.backend_bindings && (
                <div>
                  <h4 className="text-xs font-semibold text-[var(--fc-text-muted)] uppercase mb-1">Backend Bindings</h4>
                  <div className="text-sm text-[var(--fc-text-body)] space-y-1">
                    {Array.isArray(feature.backend_bindings.tables) && feature.backend_bindings.tables.length > 0 && (
                      <div>Tables: {feature.backend_bindings.tables.join(', ')}</div>
                    )}
                    {Array.isArray(feature.backend_bindings.rpcs) && feature.backend_bindings.rpcs.length > 0 && (
                      <div>RPCs: {feature.backend_bindings.rpcs.join(', ')}</div>
                    )}
                    <div>RLS verified: {feature.backend_bindings.rls_verified ? '✅ Yes' : '❌ No'}</div>
                  </div>
                </div>
              )}

              {/* Manifest source */}
              <div>
                <h4 className="text-xs font-semibold text-[var(--fc-text-muted)] uppercase mb-1">Manifest Source</h4>
                <code className="text-xs text-[var(--fc-text-muted)]">{feature.source_manifest_path}</code>
                {feature.manifest_checksum && (
                  <span className="text-xs text-[var(--fc-text-muted)] ml-2">checksum: {feature.manifest_checksum}</span>
                )}
              </div>
            </div>
          </td>
        </tr>
      )}
    </>
  );
}

// ─── Main component ──────────────────────────────────────────────────────────

const FeatureCoverageConsole = ({ preview = false }) => {
  const { isSuperAdmin: isSuperAdminUser } = usePermissions();
  const isSuperAdmin = preview || isSuperAdminUser;

  const [features, setFeatures] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [filterModule, setFilterModule] = useState('all');
  const [filterReadiness, setFilterReadiness] = useState('all');
  const [activeTab, setActiveTab] = useState('coverage'); // 'coverage' | 'flags' | 'permissions'

  const fetchFeatures = useCallback(async () => {
    if (!isSuperAdmin) return;
    setLoading(true);
    setError(null);
    try {
      if (preview) {
        setFeatures(mockFeatureCatalog);
        return;
      }
      const { data, error: fetchError } = await getFeatureCatalog();
      if (fetchError) throw fetchError;
      setFeatures(data || []);
    } catch (err) {
      logger.error('Error fetching feature catalog:', err);
      setError(err.message || 'Failed to load feature catalog');
      toFriendlyToast(toast, err, 'Could not load feature catalog. Please try again.');
    } finally {
      setLoading(false);
    }
  }, [isSuperAdmin, preview]);

  useEffect(() => {
    if (isSuperAdmin) {
      fetchFeatures();
    }
  }, [fetchFeatures, isSuperAdmin]);

  // Access control: platform_owner only (matching SuperAdminPanel pattern)
  if (!isSuperAdmin) {
    return (
      <div className="bg-[var(--fc-error-soft)] border-l-4 border-[var(--fc-error)] text-[var(--fc-error-text)] p-6 rounded-md shadow-md mx-auto max-w-2xl my-10">
        <div className="flex items-center">
          <ExclamationTriangleIcon className="h-8 w-8 mr-3" />
          <div>
            <h3 className="text-xl font-semibold">Access Denied</h3>
            <p className="mt-1">This console is restricted to Super Administrators only.</p>
          </div>
        </div>
      </div>
    );
  }

  // Derive filter options
  const modules = [...new Set(features.map(f => f.module))].sort();
  const readinessLevels = ['ready', 'in_progress', 'planned', 'deprecated', 'unknown'];

  // Apply filters
  const filtered = features.filter(f => {
    if (filterModule !== 'all' && f.module !== filterModule) return false;
    if (filterReadiness !== 'all' && f.readiness_status !== filterReadiness) return false;
    return true;
  });

  // Summary stats
  const stats = {
    total: features.length,
    ready: features.filter(f => f.readiness_status === 'ready').length,
    inProgress: features.filter(f => f.readiness_status === 'in_progress').length,
    planned: features.filter(f => f.readiness_status === 'planned').length,
    withDeps: features.filter(f => (f.feature_dependencies || []).length > 0).length,
  };

  return (
    <div className="space-y-6 p-4 md:p-6 bg-[var(--fc-surface-soft)] min-h-screen">
      {/* Header */}
      <div className="bg-[var(--fc-surface)] p-6 rounded-lg shadow-lg border border-[var(--fc-border)]">
        <div className="flex items-center justify-between">
          <div className="flex items-center">
            <div className="p-3 bg-[var(--fc-primary-soft)] rounded-full mr-4">
              <ShieldCheckIcon className="h-8 w-8 text-[var(--fc-primary)]" />
            </div>
            <div>
              <h1 className="text-3xl font-bold text-[var(--fc-text-body)]">Feature Coverage Console</h1>
              <p className="text-md text-[var(--fc-text-body)] mt-1">
                Registry of all product features and feature flag controls.
              </p>
            </div>
          </div>
          <button
            onClick={fetchFeatures}
            disabled={loading}
            className="inline-flex items-center px-3 py-2 text-sm font-medium text-[var(--fc-text-body)] bg-[var(--fc-surface)] border border-[var(--fc-border-strong)] rounded-md hover:bg-[var(--fc-surface-soft)] disabled:opacity-50"
          >
            <ArrowPathIcon className={`h-4 w-4 mr-1 ${loading ? 'animate-spin' : ''}`} />
            Refresh
          </button>
        </div>

        {/* Tab switcher */}
        <div className="flex gap-2 mt-4 border-b border-[var(--fc-border)]">
          <button
            onClick={() => setActiveTab('coverage')}
            className={`inline-flex items-center px-4 py-2 text-sm font-medium border-b-2 transition-colors ${
              activeTab === 'coverage'
                ? 'border-[var(--fc-primary)] text-[var(--fc-primary)]'
                : 'border-transparent text-[var(--fc-text-body)] hover:text-[var(--fc-text-heading)]'
            }`}
          >
            <ListBulletIcon className="h-4 w-4 mr-1.5" />
            Coverage Registry
          </button>
          <button
            onClick={() => setActiveTab('flags')}
            className={`inline-flex items-center px-4 py-2 text-sm font-medium border-b-2 transition-colors ${
              activeTab === 'flags'
                ? 'border-[var(--fc-primary)] text-[var(--fc-primary)]'
                : 'border-transparent text-[var(--fc-text-body)] hover:text-[var(--fc-text-heading)]'
            }`}
          >
            <PowerIcon className="h-4 w-4 mr-1.5" />
            Flag Toggles
          </button>
          {isSuperAdmin && (
            <button
              onClick={() => setActiveTab('permissions')}
              className={`inline-flex items-center px-4 py-2 text-sm font-medium border-b-2 transition-colors ${
                activeTab === 'permissions'
                  ? 'border-[var(--fc-primary)] text-[var(--fc-primary)]'
                  : 'border-transparent text-[var(--fc-text-body)] hover:text-[var(--fc-text-heading)]'
              }`}
            >
              <LockClosedIcon className="h-4 w-4 mr-1.5" />
              Permission Matrix
            </button>
          )}
        </div>
      </div>

      {/* Flag Toggles tab */}
      {activeTab === 'flags' && (
        <FeatureFlagToggle preview={preview} />
      )}

      {/* Permission Matrix tab */}
      {activeTab === 'permissions' && isSuperAdmin && (
        <PermissionMatrixViewer />
      )}

      {/* Coverage Registry tab */}
      {activeTab === 'coverage' && (
        <div className="space-y-6">

      {/* Summary Stats */}
      <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
        <div className="bg-[var(--fc-surface)] p-4 rounded-lg shadow-md border border-[var(--fc-border)]">
          <div className="text-2xl font-bold text-[var(--fc-text-body)]">{stats.total}</div>
          <div className="text-sm text-[var(--fc-text-muted)]">Total Features</div>
        </div>
        <div className="bg-[var(--fc-surface)] p-4 rounded-lg shadow-md border border-[var(--fc-border)]">
          <div className="text-2xl font-bold text-[var(--fc-success)]">{stats.ready}</div>
          <div className="text-sm text-[var(--fc-text-muted)]">Ready</div>
        </div>
        <div className="bg-[var(--fc-surface)] p-4 rounded-lg shadow-md border border-[var(--fc-border)]">
          <div className="text-2xl font-bold text-[var(--fc-accent-text)]">{stats.inProgress}</div>
          <div className="text-sm text-[var(--fc-text-muted)]">In Progress</div>
        </div>
        <div className="bg-[var(--fc-surface)] p-4 rounded-lg shadow-md border border-[var(--fc-border)]">
          <div className="text-2xl font-bold text-[var(--fc-primary)]">{stats.planned}</div>
          <div className="text-sm text-[var(--fc-text-muted)]">Planned</div>
        </div>
        <div className="bg-[var(--fc-surface)] p-4 rounded-lg shadow-md border border-[var(--fc-border)]">
          <div className="text-2xl font-bold text-[var(--fc-primary)]">{stats.withDeps}</div>
          <div className="text-sm text-[var(--fc-text-muted)]">With Dependencies</div>
        </div>
      </div>

      {/* Error state */}
      {error && (
        <div className="bg-[var(--fc-error-soft)] border-l-4 border-[var(--fc-error)] p-4 rounded-md">
          <div className="flex">
            <ExclamationTriangleIcon className="h-5 w-5 text-[var(--fc-error)] mr-2 flex-shrink-0" />
            <div>
              <p className="text-sm text-[var(--fc-error-text)] font-medium">Failed to load feature catalog</p>
              <p className="text-sm text-[var(--fc-error)] mt-1">{error}</p>
              <p className="text-xs text-[var(--fc-error)] mt-2">
                Ensure the migration <code>20260710_000001_fc_p1_feature_registry.sql</code> has been applied
                and run <code>pnpm features:sync</code> to populate the registry.
              </p>
            </div>
          </div>
        </div>
      )}

      {/* Empty state */}
      {!loading && !error && features.length === 0 && (
        <div className="bg-[var(--fc-surface)] p-8 rounded-lg shadow-md border border-[var(--fc-border)] text-center">
          <CircleStackIcon className="h-12 w-12 text-[var(--fc-text-muted)] mx-auto mb-4" />
          <h3 className="text-lg font-semibold text-[var(--fc-text-body)] mb-2">No features registered yet</h3>
          <p className="text-sm text-[var(--fc-text-muted)] mb-4">
            The feature catalog is empty. Run the sync script to populate it from manifest files.
          </p>
          <code className="text-sm bg-[var(--fc-border-soft)] px-3 py-2 rounded">
            pnpm features:sync
          </code>
        </div>
      )}

      {/* Filters + Table */}
      {!error && features.length > 0 && (
        <div className="bg-[var(--fc-surface)] rounded-lg shadow-md border border-[var(--fc-border)] overflow-hidden">
          {/* Filter bar */}
          <div className="flex items-center gap-4 px-4 py-3 border-b border-[var(--fc-border)] bg-[var(--fc-surface-soft)]">
            <div className="flex items-center gap-2">
              <label className="text-sm font-medium text-[var(--fc-text-body)]">Module:</label>
              <select
                value={filterModule}
                onChange={(e) => setFilterModule(e.target.value)}
                className="text-sm border border-[var(--fc-border-strong)] rounded-md px-2 py-1 focus:ring-2 focus:ring-[var(--fc-primary)]"
              >
                <option value="all">All</option>
                {modules.map(m => <option key={m} value={m}>{m}</option>)}
              </select>
            </div>
            <div className="flex items-center gap-2">
              <label className="text-sm font-medium text-[var(--fc-text-body)]">Readiness:</label>
              <select
                value={filterReadiness}
                onChange={(e) => setFilterReadiness(e.target.value)}
                className="text-sm border border-[var(--fc-border-strong)] rounded-md px-2 py-1 focus:ring-2 focus:ring-[var(--fc-primary)]"
              >
                <option value="all">All</option>
                {readinessLevels.map(r => <option key={r} value={r}>{r.replace('_', ' ')}</option>)}
              </select>
            </div>
            <div className="ml-auto text-sm text-[var(--fc-text-muted)]">
              {filtered.length} of {features.length} features
            </div>
          </div>

          {/* Table */}
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-[var(--fc-border)]">
              <thead className="bg-[var(--fc-surface-soft)]">
                <tr>
                  <th className="px-6 py-3 text-left text-xs font-medium text-[var(--fc-text-muted)] uppercase tracking-wider">Feature Key</th>
                  <th className="px-6 py-3 text-left text-xs font-medium text-[var(--fc-text-muted)] uppercase tracking-wider">Module</th>
                  <th className="px-6 py-3 text-left text-xs font-medium text-[var(--fc-text-muted)] uppercase tracking-wider">Name</th>
                  <th className="px-6 py-3 text-left text-xs font-medium text-[var(--fc-text-muted)] uppercase tracking-wider">Readiness</th>
                  <th className="px-6 py-3 text-left text-xs font-medium text-[var(--fc-text-muted)] uppercase tracking-wider">Routes</th>
                  <th className="px-6 py-3 text-left text-xs font-medium text-[var(--fc-text-muted)] uppercase tracking-wider">Deps</th>
                  <th className="px-6 py-3 text-left text-xs font-medium text-[var(--fc-text-muted)] uppercase tracking-wider">Perms</th>
                  <th className="px-6 py-3"></th>
                </tr>
              </thead>
              <tbody className="bg-[var(--fc-surface)] divide-y divide-[var(--fc-border)]">
                {loading ? (
                  <tr>
                    <td colSpan={8} className="px-6 py-12 text-center text-[var(--fc-text-muted)]">
                      <ArrowPathIcon className="h-6 w-6 animate-spin mx-auto mb-2" />
                      Loading feature catalog...
                    </td>
                  </tr>
                ) : (
                  filtered.map(feature => (
                    <FeatureRow key={feature.feature_key} feature={feature} />
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Footer note */}
      <div className="text-xs text-[var(--fc-text-muted)] text-center">
        Feature Coverage Console — Phase 1. Features are synced from
        <code className="mx-1">src/features/*/manifest.json</code>
        via
        <code className="mx-1">pnpm features:sync</code>.
      </div>
        </div>
      )}
    </div>
  );
};

export default FeatureCoverageConsole;
