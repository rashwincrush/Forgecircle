/**
 * TenantManagementPanel.jsx — Tenant CRUD + membership management.
 *
 * Part of the Founder QA Cockpit. Super_admin only.
 *
 * Features:
 * - List all tenants with branding, plan, active status
 * - Create new tenant (slug, name, plan, color, domain)
 * - Edit tenant (name, plan, color, domain, active toggle)
 * - View members per tenant
 * - Add member to tenant (by email lookup)
 * - Remove member from tenant
 * - View entitlements per tenant
 *
 * Uses RPCs: create_tenant, update_tenant, add_tenant_member, remove_tenant_member
 * Uses tables: tenants, tenant_memberships, tenant_entitlements, profiles, packages
 */

import React, { useState, useEffect, useCallback } from 'react';
import { supabase } from '../../utils/supabase';
import { useRoleplay, ACTIVITY_TYPES } from '../../contexts/RoleplayContext';
import { TENANT_ROLE_OPTIONS, ROLE_LABELS } from '../../utils/roles';
import logger from '../../utils/logger';
import LanguageAdminPanel from './LanguageAdminPanel';

// ─── Tenant Card ───────────────────────────────────────────────────────
const TenantCard = ({ tenant, members, entitlements, onEdit, onManageMembers, onRemoveMember, expanded, onToggleExpand }) => {
  const planColors = { starter: '#8b5cf6', growth: '#10b981', enterprise: '#ec4899' };
  const planColor = planColors[tenant.plan] || '#6b7280';

  return (
    <div className="fc-tenant-card" style={{ borderLeftColor: tenant.primary_color || planColor }}>
      <div
        className="fc-tenant-card-header"
        role="button"
        tabIndex={0}
        aria-expanded={expanded}
        aria-label={`Toggle details for ${tenant.name}`}
        onClick={onToggleExpand}
        onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); onToggleExpand(); } }}
      >
        <div className="fc-tenant-card-info">
          <div className="fc-tenant-card-name">
            <span className="fc-tenant-color-dot" style={{ background: tenant.primary_color || planColor }} />
            {tenant.name}
            {!tenant.is_active && <span className="fc-tenant-inactive">INACTIVE</span>}
          </div>
          <div className="fc-tenant-card-meta">
            <span className="fc-tenant-slug">/{tenant.slug}</span>
            {tenant.domain && <span>· {tenant.domain}</span>}
            <span className="fc-tenant-plan" style={{ color: planColor }}>{tenant.plan}</span>
            <span>· {members?.length || 0} members</span>
            <span>· {entitlements?.length || 0} packages</span>
          </div>
        </div>
        <div className="fc-tenant-card-actions">
          <button type="button" onClick={(e) => { e.stopPropagation(); onEdit(tenant); }} className="fc-tenant-btn">Edit</button>
          <span className="fc-tenant-expand">{expanded ? '▼' : '▶'}</span>
        </div>
      </div>

      {expanded && (
        <div className="fc-tenant-card-detail">
          {/* Members */}
          <div className="fc-tenant-section">
            <div className="fc-tenant-section-header">
              <strong>Members ({members?.length || 0})</strong>
              <button type="button" onClick={() => onManageMembers(tenant)} className="fc-tenant-btn fc-tenant-btn-primary">+ Add Member</button>
            </div>
            <div className="fc-tenant-members">
              {members?.length === 0 && <span className="fc-empty-inline">No members yet</span>}
              {members?.map((m) => (
                <div key={m.user_id} className="fc-tenant-member-row">
                  <span className="fc-tenant-member-name">{m.profiles?.full_name || m.profiles?.email || m.user_id.slice(0, 8)}</span>
                  <span className="fc-tenant-member-email">{m.profiles?.email}</span>
                  {/* P0-SEC: Use purple accent for admin role — not error red */}
                  <span className="fc-tenant-member-role" style={{ color: m.tenant_role === 'admin' || m.tenant_role === 'super_admin' || m.tenant_role === 'institute_owner' ? '#7c3aed' : 'var(--fc-text-muted)' }}>{m.tenant_role ? ROLE_LABELS[m.tenant_role] : m.tenant_role}</span>
                  {onRemoveMember && (
                    <button type="button" onClick={() => onRemoveMember(tenant.id, m.user_id, m.profiles?.full_name || m.profiles?.email || 'member')} className="fc-tenant-btn fc-tenant-btn-sm fc-tenant-btn-danger">Remove</button>
                  )}
                </div>
              ))}
            </div>
          </div>

          {/* Entitlements */}
          <div className="fc-tenant-section">
            <strong>Entitlements ({entitlements?.length || 0})</strong>
            <div className="fc-tenant-entitlements">
              {entitlements?.length === 0 && <span className="fc-empty-inline">No packages assigned</span>}
              {entitlements?.map((e) => (
                <div key={e.id} className="fc-tenant-entitlement-row">
                  <span className="fc-tenant-entitlement-pkg">{e.packages?.package_key || 'unknown'}</span>
                  <span className="fc-tenant-entitlement-status">{e.status}</span>
                  <span className="fc-tenant-entitlement-cycle">{e.billing_cycle}</span>
                </div>
              ))}
            </div>
          </div>

          {/* Language Add-on */}
          <LanguageAdminPanel tenant={tenant} />

          {/* Tenant ID */}
          <div className="fc-tenant-id-row">
            <span className="fc-tenant-id-label">Tenant ID:</span>
            <code className="fc-tenant-id-value">{tenant.id}</code>
          </div>
        </div>
      )}
    </div>
  );
};

// ─── Create/Edit Modal ─────────────────────────────────────────────────
const TenantModal = ({ tenant, onSave, onClose, saving: parentSaving = false }) => {
  const isEdit = !!tenant;
  const [form, setForm] = useState({
    slug: tenant?.slug || '',
    name: tenant?.name || '',
    plan: tenant?.plan || 'starter',
    primary_color: tenant?.primary_color || '#2563EB',
    domain: tenant?.domain || '',
    logo_url: tenant?.logo_url || '',
    is_active: tenant?.is_active ?? true,
  });
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState(null);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSaving(true);
    setError(null);
    try {
      await onSave({
        ...form,
        domain: form.domain || null,
        logo_url: form.logo_url || null,
      });
      onClose();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="fc-modal-overlay" onClick={onClose}>
      <div className="fc-modal" onClick={(e) => e.stopPropagation()}>
        <div className="fc-modal-header">
          <h3>{isEdit ? 'Edit Tenant' : 'Create New Tenant'}</h3>
          <button type="button" onClick={onClose} className="fc-modal-close">✕</button>
        </div>
        <form onSubmit={handleSubmit} className="fc-modal-form">
          <label className="fc-form-label">
            Slug <span className="fc-required">*</span>
            <input
              type="text"
              value={form.slug}
              onChange={(e) => setForm({ ...form, slug: e.target.value })}
              placeholder="mit, harvard, stanford"
              required
              disabled={isEdit}
              className="fc-form-input"
            />
          </label>
          <label className="fc-form-label">
            Name <span className="fc-required">*</span>
            <input
              type="text"
              value={form.name}
              onChange={(e) => setForm({ ...form, name: e.target.value })}
              placeholder="MIT Alumni Network"
              required
              className="fc-form-input"
            />
          </label>
          <label className="fc-form-label">
            Plan
            <select value={form.plan} onChange={(e) => setForm({ ...form, plan: e.target.value })} className="fc-form-input">
              <option value="starter">Starter</option>
              <option value="growth">Growth</option>
              <option value="enterprise">Enterprise</option>
            </select>
          </label>
          <label className="fc-form-label">
            Primary Color
            <input
              type="color"
              value={form.primary_color}
              onChange={(e) => setForm({ ...form, primary_color: e.target.value })}
              className="fc-form-color"
            />
          </label>
          <label className="fc-form-label">
            Domain (optional)
            <input
              type="text"
              value={form.domain || ''}
              onChange={(e) => setForm({ ...form, domain: e.target.value })}
              placeholder="alumni.mit.edu"
              className="fc-form-input"
            />
          </label>
          {isEdit && (
            <label className="fc-form-label fc-form-checkbox">
              <input
                type="checkbox"
                checked={form.is_active}
                onChange={(e) => setForm({ ...form, is_active: e.target.checked })}
              />
              Active
            </label>
          )}
          {error && <div className="fc-error-note">{error}</div>}
          <div className="fc-modal-actions">
            <button type="button" onClick={onClose} className="fc-tenant-btn">Cancel</button>
            <button type="submit" disabled={saving} className="fc-tenant-btn fc-tenant-btn-primary">
              {saving ? 'Saving...' : isEdit ? 'Update Tenant' : 'Create Tenant'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

// ─── Add Member Modal ──────────────────────────────────────────────────
const AddMemberModal = ({ tenant, onAdd, onClose, saving: parentSaving = false }) => {
  const [email, setEmail] = useState('');
  const [role, setRole] = useState('viewer');
  const [searchedUser, setSearchedUser] = useState(null);
  const [searching, setSearching] = useState(false);
  const [error, setError] = useState(null);
  const [adding, setAdding] = useState(false);

  const searchUser = async () => {
    if (!email.trim()) return;
    setSearching(true);
    setError(null);
    setSearchedUser(null);
    try {
      const { data, error: queryError } = await supabase
        .from('profiles')
        .select('id, email, full_name')
        .eq('email', email.trim())
        .single();
      if (queryError || !data) {
        setError('User not found with that email');
      } else {
        setSearchedUser(data);
      }
    } catch (err) {
      setError(err.message);
    } finally {
      setSearching(false);
    }
  };

  const handleAdd = async () => {
    if (!searchedUser) return;
    setAdding(true);
    setError(null);
    try {
      await onAdd(tenant.id, searchedUser.id, role);
      onClose();
    } catch (err) {
      setError(err.message);
    } finally {
      setAdding(false);
    }
  };

  return (
    <div className="fc-modal-overlay" onClick={onClose}>
      <div className="fc-modal" onClick={(e) => e.stopPropagation()}>
        <div className="fc-modal-header">
          <h3>Add Member to {tenant.name}</h3>
          <button type="button" onClick={onClose} className="fc-modal-close">✕</button>
        </div>
        <div className="fc-modal-form">
          <label className="fc-form-label">
            User Email
            <div className="fc-search-row">
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="user@example.com"
                className="fc-form-input"
              />
              <button type="button" onClick={searchUser} disabled={searching} className="fc-tenant-btn">
                {searching ? '...' : 'Find'}
              </button>
            </div>
          </label>
          {searchedUser && (
            <div className="fc-user-found">
              <div className="fc-user-found-info">
                <strong>{searchedUser.full_name}</strong>
                <span>{searchedUser.email}</span>
              </div>
            </div>
          )}
          <label className="fc-form-label">
            Tenant Role
            <select value={role} onChange={(e) => setRole(e.target.value)} className="fc-form-input">
              {TENANT_ROLE_OPTIONS.map((opt) => (
                <option key={opt.value} value={opt.value}>{opt.label}</option>
              ))}
            </select>
          </label>
          {error && <div className="fc-error-note">{error}</div>}
          <div className="fc-modal-actions">
            <button type="button" onClick={onClose} className="fc-tenant-btn">Cancel</button>
            <button type="button" onClick={handleAdd} disabled={!searchedUser || adding} className="fc-tenant-btn fc-tenant-btn-primary">
              {adding ? 'Adding...' : 'Add Member'}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

// ─── Main Component ────────────────────────────────────────────────────
const TenantManagementPanel = () => {
  const { logActivity } = useRoleplay();
  const [tenants, setTenants] = useState([]);
  const [memberships, setMemberships] = useState([]);
  const [entitlements, setEntitlements] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [mutationLoading, setMutationLoading] = useState(false);
  const [expandedId, setExpandedId] = useState(null);
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [editingTenant, setEditingTenant] = useState(null);
  const [memberModalTenant, setMemberModalTenant] = useState(null);

  const fetchData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [tenantsRes, membershipsRes, entitlementsRes] = await Promise.all([
        // P2-SEC: Select only needed tenant columns
        supabase.from('tenants').select('id, name, slug, status, created_at, updated_at, settings').order('created_at', { ascending: true }),
        // SSOT: tenant_role is the canonical membership authority.
        // profiles join is display-only (full_name); role decisions use tenant_role.
        supabase.from('tenant_memberships')
          .select('id, tenant_id, user_id, tenant_role, created_at, profiles:profiles!tenant_memberships_user_id_fkey(id, full_name)')
          .order('created_at', { ascending: true }),
        supabase.from('tenant_entitlements')
          .select('id, tenant_id, status, billing_cycle, packages:packages!tenant_entitlements_package_id_fkey(package_key, display_name)')
          .order('created_at', { ascending: true }),
      ]);

      if (tenantsRes.error) throw tenantsRes.error;
      if (membershipsRes.error) throw membershipsRes.error;
      if (entitlementsRes.error) throw entitlementsRes.error;

      setTenants(tenantsRes.data || []);
      setMemberships(membershipsRes.data || []);
      setEntitlements(entitlementsRes.data || []);
    } catch (err) {
      logger.error('[TenantPanel] Failed to fetch:', err);
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchData();
  }, [fetchData]);

  const getMembersForTenant = (tenantId) => memberships.filter((m) => m.tenant_id === tenantId);
  const getEntitlementsForTenant = (tenantId) => entitlements.filter((e) => e.tenant_id === tenantId);

  const handleCreateOrUpdate = async (formData) => {
    setMutationLoading(true);
    try {
      if (editingTenant) {
        const { error: updateError } = await supabase.rpc('update_tenant', {
          p_tenant_id: editingTenant.id,
          p_name: formData.name,
          p_plan: formData.plan,
          p_primary_color: formData.primary_color,
          p_domain: formData.domain,
          p_logo_url: formData.logo_url,
          p_is_active: formData.is_active,
        });
        if (updateError) throw updateError;
        logActivity(ACTIVITY_TYPES.ACTION, `Updated tenant: ${formData.name}`);
      } else {
        const { error: createError } = await supabase.rpc('create_tenant', {
          p_slug: formData.slug,
          p_name: formData.name,
          p_plan: formData.plan,
          p_primary_color: formData.primary_color,
          p_domain: formData.domain,
          p_logo_url: formData.logo_url,
          p_settings: {},
        });
        if (createError) throw createError;
        logActivity(ACTIVITY_TYPES.ACTION, `Created tenant: ${formData.name} (${formData.slug})`);
      }
      await fetchData();
    } finally {
      setMutationLoading(false);
    }
  };

  const handleAddMember = async (tenantId, userId, role) => {
    setMutationLoading(true);
    try {
      const { error: addError } = await supabase.rpc('add_tenant_member', {
        p_tenant_id: tenantId,
        p_user_id: userId,
        p_tenant_role: role,
      });
      if (addError) throw addError;
      logActivity(ACTIVITY_TYPES.ACTION, `Added member to tenant ${tenantId.slice(0, 8)}... as ${role}`);
      await fetchData();
    } finally {
      setMutationLoading(false);
    }
  };

  const handleRemoveMember = async (tenantId, userId, userName) => {
    if (!window.confirm(`Remove ${userName} from this tenant?`)) return;
    setMutationLoading(true);
    try {
      const { error: removeError } = await supabase.rpc('remove_tenant_member', {
        p_tenant_id: tenantId,
        p_user_id: userId,
      });
      if (removeError) {
        setError(removeError.message);
        return;
      }
      logActivity(ACTIVITY_TYPES.ACTION, `Removed member ${userName} from tenant`);
      await fetchData();
    } finally {
      setMutationLoading(false);
    }
  };

  return (
    <div className="fc-tenant-panel">
      <div className="fc-section-header">
        <h2>Tenant Management</h2>
        <button type="button" onClick={() => { setEditingTenant(null); setShowCreateModal(true); }} className="fc-tenant-btn fc-tenant-btn-primary">
          + New Tenant
        </button>
      </div>
      <p className="fc-section-subtitle">
        Create and manage tenants (institutions). Each tenant has its own branding, plan, members, and entitlements.
      </p>

      {error && <div className="fc-error-note">{error}</div>}
      {loading && <div className="fc-loading">Loading tenants...</div>}
      {mutationLoading && !loading && <div className="fc-loading" aria-live="polite">Processing...</div>}

      {!loading && tenants.length === 0 && (
        <div className="fc-empty">No tenants found. Create your first tenant.</div>
      )}

      {!loading && tenants.length > 0 && (
        <div className="fc-tenant-list">
          {tenants.map((tenant) => (
            <TenantCard
              key={tenant.id}
              tenant={tenant}
              members={getMembersForTenant(tenant.id)}
              entitlements={getEntitlementsForTenant(tenant.id)}
              onEdit={(t) => { setEditingTenant(t); setShowCreateModal(true); }}
              onManageMembers={(t) => setMemberModalTenant(t)}
              onRemoveMember={handleRemoveMember}
              expanded={expandedId === tenant.id}
              onToggleExpand={() => setExpandedId(expandedId === tenant.id ? null : tenant.id)}
            />
          ))}
        </div>
      )}

      {showCreateModal && (
        <TenantModal
          tenant={editingTenant}
          onSave={handleCreateOrUpdate}
          onClose={() => { setShowCreateModal(false); setEditingTenant(null); }}
          saving={mutationLoading}
        />
      )}

      {memberModalTenant && (
        <AddMemberModal
          tenant={memberModalTenant}
          onAdd={handleAddMember}
          onClose={() => setMemberModalTenant(null)}
          saving={mutationLoading}
        />
      )}
    </div>
  );
};

export default TenantManagementPanel;
