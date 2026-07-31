/**
 * TemplateStudio — 4-tab UI for platform owners to manage industry templates.
 *
 * Tabs:
 *  1. Disciplines — manage discipline catalog (keys, labels, colors, icons)
 *  2. Template Packs — manage industry bundles (pack → discipline mapping)
 *  3. Module Templates — manage module configs per discipline
 *  4. Profile Fields — manage profile field templates per discipline
 *
 * Access: platform_owner / platform_admin (platform.tenants.manage permission)
 * Route: /platform/template-studio
 */

import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import {
  CubeIcon,
  AcademicCapIcon,
  Squares2X2Icon,
  IdentificationIcon,
  ArrowPathIcon,
} from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import { usePermissions } from '../../hooks/usePermissions';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';

const TABS = [
  { key: 'disciplines', label: 'Disciplines', icon: AcademicCapIcon },
  { key: 'packs', label: 'Template Packs', icon: CubeIcon },
  { key: 'modules', label: 'Module Templates', icon: Squares2X2Icon },
  { key: 'fields', label: 'Profile Fields', icon: IdentificationIcon },
];

const STATUS_BADGE = {
  published: 'bg-emerald-50 text-emerald-700',
  draft: 'bg-amber-50 text-amber-700',
  archived: 'bg-slate-100 text-slate-600',
};

export default function TemplateStudio() {
  const { hasPermission } = usePermissions();
  const canManage = hasPermission('platform.tenants.manage');
  const [activeTab, setActiveTab] = useState('disciplines');

  if (!canManage) {
    return (
      <div className="p-6">
        <h1 className="text-2xl font-bold text-slate-900">Template Studio</h1>
        <p className="mt-2 text-sm text-red-700">
          Template Studio requires platform admin access.
        </p>
      </div>
    );
  }

  return (
    <div className="p-4 md:p-6 max-w-7xl mx-auto">
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-slate-900">Template Studio</h1>
        <p className="mt-1 text-sm text-slate-600">
          Manage industry templates, disciplines, module configs, and profile fields.
        </p>
      </div>

      {/* Tab navigation */}
      <div className="border-b border-slate-200 mb-6">
        <nav className="flex gap-1" aria-label="Template Studio tabs">
          {TABS.map((tab) => {
            const Icon = tab.icon;
            const isActive = activeTab === tab.key;
            return (
              <button
                key={tab.key}
                onClick={() => setActiveTab(tab.key)}
                className={`flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
                  isActive
                    ? 'border-blue-500 text-blue-600'
                    : 'border-transparent text-slate-500 hover:text-slate-700 hover:border-slate-300'
                }`}
              >
                <Icon className="w-4 h-4" />
                {tab.label}
              </button>
            );
          })}
        </nav>
      </div>

      {/* Tab content */}
      {activeTab === 'disciplines' && <DisciplinesTab canManage={canManage} />}
      {activeTab === 'packs' && <PacksTab canManage={canManage} />}
      {activeTab === 'modules' && <ModulesTab canManage={canManage} />}
      {activeTab === 'fields' && <FieldsTab canManage={canManage} />}
    </div>
  );
}

// ─── Tab 1: Disciplines ───────────────────────────────────────────
const DisciplinesTab = React.memo(function DisciplinesTab({ canManage }) {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);

  const fetch = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase
        .from('disciplines')
        .select('*')
        .order('sort_order', { ascending: true });
      if (error) throw error;
      setRows(data || []);
    } catch (err) {
      logger.error('TemplateStudio: disciplines fetch failed', err);
      toast.error('Failed to load disciplines.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { fetch(); }, [fetch]);

  if (loading) {
    return (
      <div className="p-6 space-y-3">
        <div className="h-6 w-48 bg-slate-200 rounded animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
      </div>
    );
  }

  return (
    <div>
      <div className="flex items-center justify-between mb-4">
        <h2 className="text-lg font-semibold text-slate-800">Disciplines ({rows.length})</h2>
        <button
          onClick={fetch}
          aria-label="Refresh Disciplines"
          className="flex items-center gap-1 text-sm text-slate-500 hover:text-slate-700"
        >
          <ArrowPathIcon className="w-4 h-4" /> Refresh
        </button>
      </div>
      <div className="overflow-x-auto rounded-lg border border-slate-200">
        <table className="min-w-full divide-y divide-slate-200">
          <caption className="sr-only">Disciplines catalog</caption>
          <caption className="sr-only">Template data</caption>
          <thead className="bg-slate-50">
            <tr>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Icon</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Display Name</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Color</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Order</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Active</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((d) => (
              <tr key={d.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 text-lg">{d.icon}</td>
                <td className="px-4 py-2 font-mono text-sm text-slate-700">{d.discipline_key}</td>
                <td className="px-4 py-2 text-sm text-slate-700">{d.display_name}</td>
                <td className="px-4 py-2">
                  <div className="flex items-center gap-2">
                    <div className="w-5 h-5 rounded border border-slate-300" style={{ backgroundColor: d.primary_color }} />
                    <span className="text-xs text-slate-500 font-mono">{d.primary_color}</span>
                  </div>
                </td>
                <td className="px-4 py-2 text-sm text-slate-600">{d.sort_order}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${d.is_active ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-500'}`}>
                    {d.is_active ? 'Active' : 'Inactive'}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {rows.length === 0 && !loading && (
        <div className="text-center py-8">
          <p className="text-slate-500 mb-1">No disciplines found.</p>
          <p className="text-sm text-slate-400">Disciplines will appear here once configured.</p>
        </div>
      )}
    </div>
  );
});

// ─── Tab 2: Template Packs ────────────────────────────────────────
const PacksTab = React.memo(function PacksTab({ canManage }) {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);

  const fetch = useCallback(async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase
        .from('template_packs')
        .select('id, pack_key, discipline, display_name, status, is_active, version, created_at')
        .order('discipline', { ascending: true });
      if (error) throw error;
      setRows(data || []);
    } catch (err) {
      logger.error('TemplateStudio: packs fetch failed', err);
      toast.error('Failed to load template packs.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { fetch(); }, [fetch]);

  if (loading) {
    return (
      <div className="p-6 space-y-3">
        <div className="h-6 w-48 bg-slate-200 rounded animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
      </div>
    );
  }

  return (
    <div>
      <div className="flex items-center justify-between mb-4">
        <h2 className="text-lg font-semibold text-slate-800">Template Packs ({rows.length})</h2>
        <button
          onClick={fetch}
          aria-label="Refresh Template Packs"
          className="flex items-center gap-1 text-sm text-slate-500 hover:text-slate-700"
        >
          <ArrowPathIcon className="w-4 h-4" /> Refresh
        </button>
      </div>
      <div className="overflow-x-auto rounded-lg border border-slate-200">
        <table className="min-w-full divide-y divide-slate-200">
          <caption className="sr-only">Template packs</caption>
          <caption className="sr-only">Template data</caption>
          <thead className="bg-slate-50">
            <tr>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Pack Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Discipline</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Display Name</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Version</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Status</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Active</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((p) => (
              <tr key={p.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 font-mono text-sm text-slate-700">{p.pack_key}</td>
                <td className="px-4 py-2 text-sm text-slate-600">{p.discipline}</td>
                <td className="px-4 py-2 text-sm text-slate-700">{p.display_name}</td>
                <td className="px-4 py-2 text-sm text-slate-600">v{p.version}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${STATUS_BADGE[p.status] || 'bg-slate-100 text-slate-600'}`}>
                    {p.status}
                  </span>
                </td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${p.is_active ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-500'}`}>
                    {p.is_active ? 'Yes' : 'No'}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {rows.length === 0 && !loading && (
        <div className="text-center py-8">
          <p className="text-slate-500 mb-1">No template packs found.</p>
          <p className="text-sm text-slate-400">Template packs will appear here once configured.</p>
        </div>
      )}
    </div>
  );
});

// ─── Tab 3: Module Templates ──────────────────────────────────────
const ModulesTab = React.memo(function ModulesTab({ canManage }) {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [disciplineFilter, setDisciplineFilter] = useState('');

  const fetch = useCallback(async () => {
    setLoading(true);
    try {
      let query = supabase
        .from('module_templates')
        .select('id, template_key, discipline, module, is_active, version, status, module_scope')
        .order('discipline', { ascending: true })
        .order('module', { ascending: true });
      if (disciplineFilter) query = query.eq('discipline', disciplineFilter);
      const { data, error } = await query;
      if (error) throw error;
      setRows(data || []);
    } catch (err) {
      logger.error('TemplateStudio: module templates fetch failed', err);
      toast.error('Failed to load module templates.');
    } finally {
      setLoading(false);
    }
  }, [disciplineFilter]);

  useEffect(() => { fetch(); }, [fetch]);

  if (loading) {
    return (
      <div className="p-6 space-y-3">
        <div className="h-6 w-48 bg-slate-200 rounded animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
      </div>
    );
  }

  return (
    <div>
      <div className="flex items-center justify-between mb-4">
        <h2 className="text-lg font-semibold text-slate-800">Module Templates ({rows.length})</h2>
        <div className="flex items-center gap-3">
          <select
            value={disciplineFilter}
            onChange={(e) => setDisciplineFilter(e.target.value)}
            aria-label="Filter by discipline"
            className="rounded-lg border border-slate-300 px-3 py-1.5 text-sm"
          >
            <option value="">All disciplines</option>
            <option value="generic">Generic</option>
            <option value="engineering">Engineering</option>
            <option value="management">Management</option>
            <option value="medical">Medical</option>
            <option value="law">Law</option>
            <option value="marine">Marine</option>
          </select>
          <button
            onClick={fetch}
            aria-label="Refresh Module Templates"
            className="flex items-center gap-1 text-sm text-slate-500 hover:text-slate-700"
          >
            <ArrowPathIcon className="w-4 h-4" /> Refresh
          </button>
        </div>
      </div>
      <div className="overflow-x-auto rounded-lg border border-slate-200">
        <table className="min-w-full divide-y divide-slate-200">
          <caption className="sr-only">Module templates</caption>
          <caption className="sr-only">Template data</caption>
          <thead className="bg-slate-50">
            <tr>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Template Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Discipline</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Module</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Scope</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Version</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Status</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Active</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((m) => (
              <tr key={m.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 font-mono text-sm text-slate-700">{m.template_key}</td>
                <td className="px-4 py-2 text-sm text-slate-600">{m.discipline}</td>
                <td className="px-4 py-2 text-sm text-slate-700">{m.module}</td>
                <td className="px-4 py-2">
                  <div className="flex flex-wrap gap-1">
                    {(m.module_scope || ['all']).map((s) => (
                      <span key={s} className="inline-flex px-1.5 py-0.5 rounded text-xs bg-blue-50 text-blue-700 font-mono">
                        {s}
                      </span>
                    ))}
                  </div>
                </td>
                <td className="px-4 py-2 text-sm text-slate-600">v{m.version}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${STATUS_BADGE[m.status] || 'bg-slate-100 text-slate-600'}`}>
                    {m.status}
                  </span>
                </td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${m.is_active ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-500'}`}>
                    {m.is_active ? 'Yes' : 'No'}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {rows.length === 0 && !loading && (
        <div className="text-center py-8">
          <p className="text-slate-500 mb-1">No module templates found.</p>
          <p className="text-sm text-slate-400">Module templates will appear here once configured.</p>
        </div>
      )}
    </div>
  );
});

// ─── Tab 4: Profile Field Templates ───────────────────────────────
const FieldsTab = React.memo(function FieldsTab({ canManage }) {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [disciplineFilter, setDisciplineFilter] = useState('');

  const fetch = useCallback(async () => {
    setLoading(true);
    try {
      let query = supabase
        .from('profile_field_templates')
        .select('id, template_key, discipline, field_key, field_type, label, is_required, display_order, is_active')
        .order('discipline', { ascending: true })
        .order('display_order', { ascending: true });
      if (disciplineFilter) query = query.eq('discipline', disciplineFilter);
      const { data, error } = await query;
      if (error) throw error;
      setRows(data || []);
    } catch (err) {
      logger.error('TemplateStudio: profile field templates fetch failed', err);
      toast.error('Failed to load profile field templates.');
    } finally {
      setLoading(false);
    }
  }, [disciplineFilter]);

  useEffect(() => { fetch(); }, [fetch]);

  if (loading) {
    return (
      <div className="p-6 space-y-3">
        <div className="h-6 w-48 bg-slate-200 rounded animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
        <div className="h-32 bg-slate-100 rounded-xl animate-pulse" />
      </div>
    );
  }

  return (
    <div>
      <div className="flex items-center justify-between mb-4">
        <h2 className="text-lg font-semibold text-slate-800">Profile Field Templates ({rows.length})</h2>
        <div className="flex items-center gap-3">
          <select
            value={disciplineFilter}
            onChange={(e) => setDisciplineFilter(e.target.value)}
            aria-label="Filter by discipline"
            className="rounded-lg border border-slate-300 px-3 py-1.5 text-sm"
          >
            <option value="">All disciplines</option>
            <option value="generic">Generic</option>
            <option value="engineering">Engineering</option>
            <option value="management">Management</option>
            <option value="medical">Medical</option>
            <option value="law">Law</option>
            <option value="marine">Marine</option>
          </select>
          <button
            onClick={fetch}
            aria-label="Refresh Profile Fields"
            className="flex items-center gap-1 text-sm text-slate-500 hover:text-slate-700"
          >
            <ArrowPathIcon className="w-4 h-4" /> Refresh
          </button>
        </div>
      </div>
      <div className="overflow-x-auto rounded-lg border border-slate-200">
        <table className="min-w-full divide-y divide-slate-200">
          <caption className="sr-only">Profile field templates</caption>
          <caption className="sr-only">Template data</caption>
          <thead className="bg-slate-50">
            <tr>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Field Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Discipline</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Label</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Type</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Required</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Order</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-500 uppercase">Active</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((f) => (
              <tr key={f.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 font-mono text-sm text-slate-700">{f.field_key}</td>
                <td className="px-4 py-2 text-sm text-slate-600">{f.discipline}</td>
                <td className="px-4 py-2 text-sm text-slate-700">{f.label}</td>
                <td className="px-4 py-2 text-sm text-slate-600">{f.field_type}</td>
                <td className="px-4 py-2">
                  {f.is_required ? (
                    <span className="inline-flex px-2 py-0.5 rounded-full text-xs bg-red-50 text-red-700">Required</span>
                  ) : (
                    <span className="text-xs text-slate-400">—</span>
                  )}
                </td>
                <td className="px-4 py-2 text-sm text-slate-600">{f.display_order}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${f.is_active ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-500'}`}>
                    {f.is_active ? 'Yes' : 'No'}
                  </span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {rows.length === 0 && !loading && (
        <div className="text-center py-8">
          <p className="text-slate-500 mb-1">No profile field templates found.</p>
          <p className="text-sm text-slate-400">Profile field templates will appear here once configured.</p>
        </div>
      )}
    </div>
  );
});

DisciplinesTab.propTypes = {
  canManage: PropTypes.bool,
};

PacksTab.propTypes = {
  canManage: PropTypes.bool,
};

ModulesTab.propTypes = {
  canManage: PropTypes.bool,
};

FieldsTab.propTypes = {
  canManage: PropTypes.bool,
};

TemplateStudio.propTypes = {};
