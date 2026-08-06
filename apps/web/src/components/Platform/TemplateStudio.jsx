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
  PlusIcon,
  PencilIcon,
  TrashIcon,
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
  published: 'bg-slate-100 text-slate-800',
  draft: 'bg-slate-100 text-slate-800',
  archived: 'bg-slate-100 text-slate-800',
};

export default function TemplateStudio() {
  const { hasPermission } = usePermissions();
  const canManage = hasPermission('platform.tenants.manage');
  const [activeTab, setActiveTab] = useState('disciplines');

  if (!canManage) {
    return (
      <div className="p-6">
        <h1 className="text-2xl font-bold text-slate-900">Template Studio</h1>
        <p className="mt-2 text-sm text-slate-900">
          Template Studio requires platform admin access.
        </p>
      </div>
    );
  }

  return (
    <div className="p-4 md:p-6 max-w-7xl mx-auto">
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-slate-900">Template Studio</h1>
        <p className="mt-1 text-sm text-slate-800">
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
                    ? 'border-slate-800 text-slate-900'
                    : 'border-transparent text-slate-800 hover:text-slate-800 hover:border-slate-300'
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

// ─── Tab 1: Disciplines (with CRUD) ───────────────────────────────
const DisciplinesTab = React.memo(function DisciplinesTab({ canManage }) {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [modalOpen, setModalOpen] = useState(false);
  const [editingRow, setEditingRow] = useState(null);
  const [deleteTarget, setDeleteTarget] = useState(null);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const [form, setForm] = useState({
    discipline_key: '',
    display_name: '',
    icon: '',
    primary_color: '#475569',
    sort_order: 0,
    is_active: true,
  });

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

  const handleOpenNew = () => {
    setEditingRow(null);
    setForm({ discipline_key: '', display_name: '', icon: '', primary_color: '#475569', sort_order: 0, is_active: true });
    setModalOpen(true);
  };

  const handleOpenEdit = (row) => {
    setEditingRow(row);
    setForm({
      discipline_key: row.discipline_key,
      display_name: row.display_name,
      icon: row.icon || '',
      primary_color: row.primary_color || '#475569',
      sort_order: row.sort_order || 0,
      is_active: row.is_active,
    });
    setModalOpen(true);
  };

  const handleSave = async () => {
    if (!form.discipline_key || !form.display_name) {
      toast.error('Discipline key and display name are required.');
      return;
    }
    setSaving(true);
    try {
      if (editingRow) {
        const { error } = await supabase
          .from('disciplines')
          .update({
            display_name: form.display_name,
            icon: form.icon,
            primary_color: form.primary_color,
            sort_order: form.sort_order,
            is_active: form.is_active,
          })
          .eq('id', editingRow.id);
        if (error) throw error;
        toast.success('Discipline updated.');
      } else {
        const { error } = await supabase
          .from('disciplines')
          .insert({
            discipline_key: form.discipline_key.toLowerCase().replace(/\s+/g, '_'),
            display_name: form.display_name,
            icon: form.icon,
            primary_color: form.primary_color,
            sort_order: form.sort_order,
            is_active: form.is_active,
          });
        if (error) throw error;
        toast.success('Discipline created.');
      }
      setModalOpen(false);
      fetch();
    } catch (err) {
      logger.error('TemplateStudio: discipline save failed', err);
      toast.error(err.message || 'Failed to save discipline.');
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async () => {
    if (!deleteTarget) return;
    // T2-F005: disciplines table has RLS with platform-only write policy.
    // Client-side guard is defense-in-depth — server enforces via RLS.
    if (!canManage) {
      toast.error('You do not have permission to delete disciplines.');
      return;
    }
    setDeleting(true);
    try {
      const { error } = await supabase.from('disciplines').delete().eq('id', deleteTarget.id);
      if (error) throw error;
      toast.success('Discipline deleted.');
      setDeleteTarget(null);
      fetch();
    } catch (err) {
      logger.error('TemplateStudio: discipline delete failed', err);
      toast.error(err.message || 'Failed to delete discipline.');
    } finally {
      setDeleting(false);
    }
  };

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
        <div className="flex items-center gap-3">
          {canManage && (
            <button
              onClick={handleOpenNew}
              data-testid="new-discipline-button"
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900"
            >
              <PlusIcon className="w-4 h-4" /> New Discipline
            </button>
          )}
          <button
            onClick={fetch}
            aria-label="Refresh Disciplines"
            className="flex items-center gap-1 text-sm text-slate-800 hover:text-slate-800"
          >
            <ArrowPathIcon className="w-4 h-4" /> Refresh
          </button>
        </div>
      </div>
      <div className="overflow-x-auto rounded-lg border border-slate-200">
        <table className="min-w-full divide-y divide-slate-200">
          <caption className="sr-only">Disciplines catalog</caption>
          <thead className="bg-slate-50">
            <tr>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Icon</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Display Name</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Color</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Order</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Active</th>
              {canManage && <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Actions</th>}
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((d) => (
              <tr key={d.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 text-lg">{d.icon}</td>
                <td className="px-4 py-2 font-mono text-sm text-slate-800">{d.discipline_key}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{d.display_name}</td>
                <td className="px-4 py-2">
                  <div className="flex items-center gap-2">
                    <div className="w-5 h-5 rounded border border-slate-300" style={{ backgroundColor: d.primary_color }} />
                    <span className="text-xs text-slate-800 font-mono">{d.primary_color}</span>
                  </div>
                </td>
                <td className="px-4 py-2 text-sm text-slate-800">{d.sort_order}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${d.is_active ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>
                    {d.is_active ? 'Active' : 'Inactive'}
                  </span>
                </td>
                {canManage && (
                  <td className="px-4 py-2">
                    <div className="flex items-center gap-2">
                      <button
                        onClick={() => handleOpenEdit(d)}
                        aria-label={`Edit ${d.display_name}`}
                        className="text-slate-400 hover:text-slate-800"
                      >
                        <PencilIcon className="w-4 h-4" />
                      </button>
                      <button
                        onClick={() => setDeleteTarget(d)}
                        aria-label={`Delete ${d.display_name}`}
                        className="text-slate-400 hover:text-slate-800"
                      >
                        <TrashIcon className="w-4 h-4" />
                      </button>
                    </div>
                  </td>
                )}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {rows.length === 0 && !loading && (
        <div className="text-center py-8">
          <p className="text-slate-800 mb-1">No disciplines found.</p>
          <p className="text-sm text-slate-400">Click "New Discipline" to create one.</p>
        </div>
      )}

      {/* Create/Edit Modal */}
      {modalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-30" data-testid="discipline-modal">
          <div className="bg-white rounded-xl shadow-xl max-w-lg w-full mx-4 p-6">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-lg font-semibold text-slate-900">
                {editingRow ? 'Edit Discipline' : 'New Discipline'}
              </h2>
              <button onClick={() => setModalOpen(false)} className="text-slate-400 hover:text-slate-800" aria-label="Close">
                <ArrowPathIcon className="w-5 h-5 rotate-45" />
              </button>
            </div>
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-semibold text-slate-800 mb-1">Discipline Key <span className="text-slate-800">*</span></label>
                <input
                  type="text"
                  value={form.discipline_key}
                  onChange={(e) => setForm({ ...form, discipline_key: e.target.value })}
                  placeholder="engineering"
                  disabled={!!editingRow}
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm disabled:bg-slate-50 disabled:text-slate-400"
                />
                <p className="text-xs text-slate-400 mt-1">Lowercase, no spaces (e.g., engineering, medical)</p>
              </div>
              <div>
                <label className="block text-sm font-semibold text-slate-800 mb-1">Display Name <span className="text-slate-800">*</span></label>
                <input
                  type="text"
                  value={form.display_name}
                  onChange={(e) => setForm({ ...form, display_name: e.target.value })}
                  placeholder="Engineering"
                  className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
                />
              </div>
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-semibold text-slate-800 mb-1">Icon (emoji)</label>
                  <input
                    type="text"
                    value={form.icon}
                    onChange={(e) => setForm({ ...form, icon: e.target.value })}
                    placeholder="🎓"
                    className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
                  />
                </div>
                <div>
                  <label className="block text-sm font-semibold text-slate-800 mb-1">Primary Color</label>
                  <input
                    type="color"
                    value={form.primary_color}
                    onChange={(e) => setForm({ ...form, primary_color: e.target.value })}
                    className="w-full h-10 rounded-lg border border-slate-300"
                  />
                </div>
              </div>
              <div className="grid grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-semibold text-slate-800 mb-1">Sort Order</label>
                  <input
                    type="number"
                    value={form.sort_order}
                    onChange={(e) => setForm({ ...form, sort_order: parseInt(e.target.value) || 0 })}
                    className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
                  />
                </div>
                <div>
                  <label className="block text-sm font-semibold text-slate-800 mb-1">Active</label>
                  <label className="flex items-center gap-2 mt-2">
                    <input
                      type="checkbox"
                      checked={form.is_active}
                      onChange={(e) => setForm({ ...form, is_active: e.target.checked })}
                      className="w-4 h-4 text-slate-800 rounded"
                    />
                    <span className="text-sm text-slate-800">Active</span>
                  </label>
                </div>
              </div>
            </div>
            <div className="flex justify-end gap-3 mt-6">
              <button onClick={() => setModalOpen(false)} className="px-4 py-2 rounded-lg text-sm font-medium text-slate-800 hover:bg-slate-100">
                Cancel
              </button>
              <button
                onClick={handleSave}
                disabled={saving}
                data-testid="save-discipline-button"
                className="px-4 py-2 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900 disabled:opacity-50"
              >
                {saving ? 'Saving…' : editingRow ? 'Update' : 'Create'}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Delete Confirmation */}
      {deleteTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-30" data-testid="delete-discipline-confirm">
          <div className="bg-white rounded-xl shadow-xl max-w-md w-full mx-4 p-6">
            <h2 className="text-lg font-semibold text-slate-900 mb-2">Delete Discipline</h2>
            <p className="text-sm text-slate-800 mb-4">
              Are you sure you want to delete "{deleteTarget.display_name}"? This cannot be undone.
            </p>
            <div className="flex justify-end gap-3">
              <button onClick={() => setDeleteTarget(null)} className="px-4 py-2 rounded-lg text-sm font-medium text-slate-800 hover:bg-slate-100">
                Cancel
              </button>
              <button
                onClick={handleDelete}
                disabled={deleting}
                className="px-4 py-2 rounded-lg text-sm font-medium bg-slate-800 text-white hover:bg-slate-900 disabled:opacity-50"
              >
                {deleting ? 'Deleting…' : 'Delete'}
              </button>
            </div>
          </div>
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
          className="flex items-center gap-1 text-sm text-slate-800 hover:text-slate-800"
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
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Pack Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Discipline</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Display Name</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Version</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Status</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Active</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((p) => (
              <tr key={p.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 font-mono text-sm text-slate-800">{p.pack_key}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{p.discipline}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{p.display_name}</td>
                <td className="px-4 py-2 text-sm text-slate-800">v{p.version}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${STATUS_BADGE[p.status] || 'bg-slate-100 text-slate-800'}`}>
                    {p.status}
                  </span>
                </td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${p.is_active ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>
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
          <p className="text-slate-800 mb-1">No template packs found.</p>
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
            className="flex items-center gap-1 text-sm text-slate-800 hover:text-slate-800"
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
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Template Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Discipline</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Module</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Scope</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Version</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Status</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Active</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((m) => (
              <tr key={m.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 font-mono text-sm text-slate-800">{m.template_key}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{m.discipline}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{m.module}</td>
                <td className="px-4 py-2">
                  <div className="flex flex-wrap gap-1">
                    {(m.module_scope || ['all']).map((s) => (
                      <span key={s} className="inline-flex px-1.5 py-0.5 rounded text-xs bg-slate-100 text-slate-800 font-mono">
                        {s}
                      </span>
                    ))}
                  </div>
                </td>
                <td className="px-4 py-2 text-sm text-slate-800">v{m.version}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${STATUS_BADGE[m.status] || 'bg-slate-100 text-slate-800'}`}>
                    {m.status}
                  </span>
                </td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${m.is_active ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>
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
          <p className="text-slate-800 mb-1">No module templates found.</p>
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
            className="flex items-center gap-1 text-sm text-slate-800 hover:text-slate-800"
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
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Field Key</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Discipline</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Label</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Type</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Required</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Order</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-slate-800 uppercase">Active</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 bg-white">
            {rows.map((f) => (
              <tr key={f.id} className="hover:bg-slate-50">
                <td className="px-4 py-2 font-mono text-sm text-slate-800">{f.field_key}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{f.discipline}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{f.label}</td>
                <td className="px-4 py-2 text-sm text-slate-800">{f.field_type}</td>
                <td className="px-4 py-2">
                  {f.is_required ? (
                    <span className="inline-flex px-2 py-0.5 rounded-full text-xs bg-slate-200 text-slate-900">Required</span>
                  ) : (
                    <span className="text-xs text-slate-400">—</span>
                  )}
                </td>
                <td className="px-4 py-2 text-sm text-slate-800">{f.display_order}</td>
                <td className="px-4 py-2">
                  <span className={`inline-flex px-2 py-0.5 rounded-full text-xs ${f.is_active ? 'bg-slate-100 text-slate-800' : 'bg-slate-100 text-slate-800'}`}>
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
          <p className="text-slate-800 mb-1">No profile field templates found.</p>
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
