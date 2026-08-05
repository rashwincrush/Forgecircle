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
import {
  getProfileByEmail,
  getTenants,
  getTenantMemberships,
  getTenantEntitlements,
  updateTenant,
  createTenant,
  addTenantMember,
  removeTenantMember,
} from '../../api/tenants';
import { useRoleplay, ACTIVITY_TYPES } from '../../contexts/RoleplayContext';
import { TENANT_ROLE_OPTIONS, ROLE_LABELS } from '../../utils/roleLabels';
import { isAdmin } from '../../utils/roleIdentity';
import logger from '../../utils/logger';
import { supabase } from '../../utils/supabase';
import LanguageAdminPanel from './LanguageAdminPanel';

// ─── Landing Page Panel (per-tenant) ───────────────────────────────────
const LandingPagePanel = ({ tenant }) => {
  const [landingPage, setLandingPage] = useState(null);
  const [uploadLinks, setUploadLinks] = useState([]);
  const [loading, setLoading] = useState(true);
  const [fetchError, setFetchError] = useState(null);
  const [creatingLink, setCreatingLink] = useState(false);
  const [publishing, setPublishing] = useState(false);
  const [showDraftDetail, setShowDraftDetail] = useState(false);

  const fetchLandingPageData = useCallback(async () => {
    setLoading(true);
    setFetchError(null);
    try {
      const [lpRes, ulRes] = await Promise.all([
        supabase
          .from('tenant_landing_pages')
          .select('id, template_variant, base_story, industry, visual_style, config, section_config, status, version, published_version, published_at')
          .eq('tenant_id', tenant.id)
          .order('version', { ascending: false })
          .limit(5),
        supabase
          .from('tenant_landing_page_upload_links')
          .select('upload_token, upload_format, status, expires_at, created_at')
          .eq('tenant_id', tenant.id)
          .order('created_at', { ascending: false })
          .limit(5),
      ]);

      if (lpRes.error) throw lpRes.error;
      if (ulRes.error) throw ulRes.error;

      // R3 FIX: Show draft (for review) if exists, otherwise show published.
      // Also track published version separately so admin can preview live page while reviewing draft.
      if (lpRes.data && lpRes.data.length > 0) {
        const draft = lpRes.data.find((p) => p.status === 'draft');
        const published = lpRes.data.find((p) => p.status === 'published');
        // Prefer showing draft (admin needs to review it), fall back to published
        setLandingPage(draft || published || lpRes.data[0]);
      } else {
        setLandingPage(null);
      }

      if (ulRes.data) {
        setUploadLinks(ulRes.data);
      }
    } catch (err) {
      logger.error('[LandingPagePanel] Failed to fetch:', err);
      setFetchError(err.message || 'Failed to load landing page data');
    } finally {
      setLoading(false);
    }
  }, [tenant.id]);

  useEffect(() => {
    fetchLandingPageData();
  }, [fetchLandingPageData]);

  const handleCreateUploadLink = async () => {
    setCreatingLink(true);
    try {
      // Get current user for created_by (NOT NULL column)
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) {
        logger.error('[LandingPagePanel] No authenticated user for upload link creation');
        return;
      }

      // Use crypto.getRandomValues for secure token generation (256 bits = 32 bytes)
      const randomBytes = new Uint8Array(32);
      crypto.getRandomValues(randomBytes);
      const tokenHex = Array.from(randomBytes).map(b => b.toString(16).padStart(2, '0')).join('');
      const token = `design_upload_${tenant.slug}_${tokenHex}`;

      const { error } = await supabase
        .from('tenant_landing_page_upload_links')
        .insert({
          tenant_id: tenant.id,
          upload_token: token,
          upload_format: 'zip',
          status: 'active',
          created_by: user.id,
          expires_at: new Date(Date.now() + 90 * 24 * 60 * 60 * 1000).toISOString(),
        });
      if (error) throw error;
      await fetchLandingPageData();
    } catch (err) {
      logger.error('[LandingPagePanel] Failed to create upload link:', err);
    } finally {
      setCreatingLink(false);
    }
  };

  if (loading) {
    return (
      <div className="fc-tenant-section">
        <strong>Landing Page</strong>
        <div className="fc-empty-inline">Loading landing page config...</div>
      </div>
    );
  }

  // U3 FIX: Show error state with retry when fetch fails
  if (fetchError) {
    return (
      <div className="fc-tenant-section">
        <strong>Landing Page</strong>
        <div className="fc-error-note" style={{ marginTop: '4px' }}>
          Failed to load: {fetchError}
        </div>
        <button type="button" onClick={fetchLandingPageData} className="fc-tenant-btn fc-tenant-btn-sm" style={{ marginTop: '4px' }}>
          Retry
        </button>
      </div>
    );
  }

  const statusColors = {
    published: 'var(--fc-success)',
    draft: 'var(--fc-warning)',
    archived: 'var(--fc-text-muted)',
    active: 'var(--fc-success)',
    used: 'var(--fc-text-muted)',
    revoked: 'var(--fc-error)',
    expired: 'var(--fc-text-muted)',
  };

  // U4 FIX: Human-readable label for template_variant
  const variantLabels = {
    alumni_connect_university: 'Alumni Connect · University',
    alumni_connect_engineering: 'Alumni Connect · Engineering',
    alumni_connect_medical: 'Alumni Connect · Medical',
    alumni_connect_management: 'Alumni Connect · Management',
    alumni_connect_law: 'Alumni Connect · Law',
    alumni_connect_design: 'Alumni Connect · Design',
    alumni_connect_maritime: 'Alumni Connect · Maritime',
    placements_university: 'Placements · University',
    placements_engineering: 'Placements · Engineering',
    placements_medical: 'Placements · Medical',
    placements_management: 'Placements · Management',
    placements_law: 'Placements · Law',
    placements_design: 'Placements · Design',
    placements_maritime: 'Placements · Maritime',
    complete_campus_university: 'Complete Campus · University',
    complete_campus_engineering: 'Complete Campus · Engineering',
    complete_campus_medical: 'Complete Campus · Medical',
    complete_campus_management: 'Complete Campus · Management',
    complete_campus_law: 'Complete Campus · Law',
    complete_campus_design: 'Complete Campus · Design',
    complete_campus_maritime: 'Complete Campus · Maritime',
    corporate_trust: 'Corporate Trust',
    storytelling: 'Emotional Storytelling',
    modern_saas: 'Modern SaaS',
    immersive: 'Bold Immersive',
    placement_pro: 'Placement Pro',
    custom: 'Custom Design',
  };

  const variantLabel = variantLabels[landingPage?.template_variant] || landingPage?.template_variant || '—';

  const handleCopyToken = (token) => {
    // W1 FIX: Copy the full designer upload URL, not just the token
    const uploadUrl = `${window.location.origin}/designer-upload/${token}`;
    navigator.clipboard?.writeText(uploadUrl).then(() => {
      // Brief visual feedback could be added here
    }).catch(() => {
      // Clipboard API may not be available
    });
  };

  const handleRevokeLink = async (token) => {
    if (!window.confirm('Revoke this upload link? The designer will no longer be able to submit.')) return;
    try {
      const { error } = await supabase
        .from('tenant_landing_page_upload_links')
        .update({ status: 'revoked', revoked_at: new Date().toISOString() })
        .eq('upload_token', token);
      if (error) throw error;
      await fetchLandingPageData();
    } catch (err) {
      logger.error('[LandingPagePanel] Failed to revoke link:', err);
    }
  };

  // W2 FIX: Publish a draft landing page
  const handlePublish = async () => {
    if (!landingPage || landingPage.status !== 'draft') return;
    if (!window.confirm('Publish this landing page? It will replace the current published version and go live immediately.')) return;
    setPublishing(true);
    try {
      const { data: { user } } = await supabase.auth.getUser();
      const { data, error } = await supabase.rpc('publish_landing_page', {
        p_page_id: landingPage.id,
        p_published_by: user?.id || null,
        p_published_by_name: user?.email || null,
      });
      if (error) throw error;
      if (data && data.length > 0 && !data[0].success) {
        throw new Error(data[0].message);
      }
      await fetchLandingPageData();
    } catch (err) {
      logger.error('[LandingPagePanel] Failed to publish:', err);
      alert(`Failed to publish: ${err.message}`);
    } finally {
      setPublishing(false);
    }
  };

  return (
    <div className="fc-tenant-section">
      <div className="fc-tenant-section-header">
        <strong>Landing Page</strong>
        <button
          type="button"
          onClick={handleCreateUploadLink}
          disabled={creatingLink}
          className="fc-tenant-btn fc-tenant-btn-sm"
        >
          {creatingLink ? '...' : '+ Designer Link'}
        </button>
      </div>

      {landingPage ? (
        <div className="fc-tenant-landing-page">
          <div className="fc-tenant-entitlement-row">
            <span className="fc-tenant-entitlement-pkg" style={{ fontWeight: 600 }}>{variantLabel}</span>
            <span className="fc-tenant-entitlement-status" style={{ color: statusColors[landingPage.status] || 'var(--fc-text-muted)' }}>
              {landingPage.status}
            </span>
            <span className="fc-tenant-entitlement-cycle">v{landingPage.published_version || landingPage.version}</span>
          </div>
          <div style={{ fontSize: '13px', marginTop: '6px', color: 'var(--fc-text-muted)' }}>
            Story: {landingPage.base_story || '—'} · Industry: {landingPage.industry || '—'} · Style: {landingPage.visual_style || '—'}
          </div>
          {landingPage.config?.hero_message && (
            <div style={{ fontSize: '13px', marginTop: '4px', color: 'var(--fc-text-muted)' }}>
              Hero: &ldquo;{landingPage.config.hero_message}&rdquo;
            </div>
          )}
          {landingPage.section_config && (
            <div style={{ fontSize: '12px', marginTop: '4px', color: 'var(--fc-text-muted)' }}>
              Sections: {Object.keys(landingPage.section_config).filter((k) => landingPage.section_config[k]).length} active
            </div>
          )}

          {/* W2+W3 FIX: Draft review and publish actions */}
          {landingPage.status === 'draft' && (
            <div style={{ marginTop: '8px', padding: '8px', borderRadius: '6px', background: 'var(--fc-warning-bg, #fef3c7)', border: '1px solid var(--fc-warning, #f59e0b)' }}>
              <div style={{ fontSize: '13px', fontWeight: 600, marginBottom: '4px' }}>⚠ Draft awaiting review</div>
              <div style={{ fontSize: '12px', color: '#92400e', marginBottom: '6px' }}>
                A designer has submitted this draft. Review the config below and publish to make it live.
              </div>
              {/* W3: Draft config detail */}
              <button
                type="button"
                onClick={() => setShowDraftDetail(!showDraftDetail)}
                className="fc-tenant-btn fc-tenant-btn-sm"
              >
                {showDraftDetail ? 'Hide' : 'View'} Draft Config
              </button>
              {showDraftDetail && (
                <pre style={{ fontSize: '11px', marginTop: '6px', maxHeight: '200px', overflow: 'auto', background: '#fff', padding: '8px', borderRadius: '4px', border: '1px solid #e5e7eb' }}>
                  {JSON.stringify({ config: landingPage.config, section_config: landingPage.section_config, template_variant: landingPage.template_variant }, null, 2)}
                </pre>
              )}
              <div style={{ marginTop: '6px', display: 'flex', gap: '6px', flexWrap: 'wrap' }}>
                <button
                  type="button"
                  onClick={handlePublish}
                  disabled={publishing}
                  className="fc-tenant-btn fc-tenant-btn-sm fc-tenant-btn-primary"
                >
                  {publishing ? 'Publishing...' : 'Publish Draft →'}
                </button>
                {/* R3 FIX: Also show preview of currently live page while reviewing draft */}
                <a
                  href={`/institute/${tenant.slug}`}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="fc-tenant-btn fc-tenant-btn-sm"
                  style={{ textDecoration: 'none' }}
                >
                  Preview Live Page →
                </a>
              </div>
            </div>
          )}

          {/* U6 FIX: Preview public page link (only for published) */}
          {landingPage.status === 'published' && (
            <a
              href={`/institute/${tenant.slug}`}
              target="_blank"
              rel="noopener noreferrer"
              className="fc-tenant-btn fc-tenant-btn-sm"
              style={{ marginTop: '6px', display: 'inline-block', textDecoration: 'none' }}
            >
              Preview Public Page →
            </a>
          )}
        </div>
      ) : (
        <div className="fc-empty-inline">
          <div>No landing page assigned</div>
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            No published template found. Use a Designer Link to let an external designer submit a custom design.
          </div>
        </div>
      )}

      {/* Upload Links */}
      {uploadLinks.length > 0 && (
        <div style={{ marginTop: '8px' }}>
          <div style={{ fontSize: '13px', fontWeight: 600, marginBottom: '4px' }}>Designer Upload Links</div>
          {uploadLinks.map((ul, i) => (
            <div key={i} className="fc-tenant-entitlement-row" style={{ flexWrap: 'wrap', gap: '4px' }}>
              <span className="fc-tenant-entitlement-pkg" style={{ fontSize: '12px', fontFamily: 'monospace' }}>
                {ul.upload_token.substring(0, 30)}...
              </span>
              <span className="fc-tenant-entitlement-status" style={{ color: statusColors[ul.status] || 'var(--fc-text-muted)' }}>
                {ul.status}
              </span>
              <span className="fc-tenant-entitlement-cycle">{ul.upload_format}</span>
              {/* U5 FIX: Copy and Revoke buttons */}
              {ul.status === 'active' && (
                <>
                  <button
                    type="button"
                    onClick={() => handleCopyToken(ul.upload_token)}
                    className="fc-tenant-btn fc-tenant-btn-sm"
                    title="Copy full token"
                  >
                    Copy
                  </button>
                  <button
                    type="button"
                    onClick={() => handleRevokeLink(ul.upload_token)}
                    className="fc-tenant-btn fc-tenant-btn-sm fc-tenant-btn-danger"
                    title="Revoke this link"
                  >
                    Revoke
                  </button>
                </>
              )}
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

// ─── Tenant Card ───────────────────────────────────────────────────────
const TenantCard = ({ tenant, members, entitlements, onEdit, onManageMembers, onRemoveMember, expanded, onToggleExpand }) => {
  const planColors = { alumni_connect: 'var(--fc-primary)', placements: 'var(--fc-success)', complete_campus: 'var(--fc-super-admin-accent)' };
  const planColor = planColors[tenant.plan] || 'var(--fc-text-muted)';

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
              {members?.length === 0 && (
                <div className="fc-empty-inline">
                  <div>No members yet</div>
                  <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                    Use &quot;+ Add Member&quot; to invite users to this tenant.
                  </div>
                </div>
              )}
              {members?.map((m) => (
                <div key={m.user_id} className="fc-tenant-member-row">
                  <span className="fc-tenant-member-name">{m.profiles?.full_name || m.profiles?.email || m.user_id.slice(0, 8)}</span>
                  <span className="fc-tenant-member-email">{m.profiles?.email}</span>
                  {/* P0-SEC: Use purple accent for admin role — not error red */}
                  <span className="fc-tenant-member-role" style={{ color: isAdmin(m.tenant_role) ? 'var(--fc-super-admin-accent)' : 'var(--fc-text-muted)' }}>{m.tenant_role ? ROLE_LABELS[m.tenant_role] : m.tenant_role}</span>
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

          {/* Landing Page Config */}
          <LandingPagePanel tenant={tenant} />

          {/* Tenant ID */}
          <div className="fc-tenant-id-row">
            <span className="fc-tenant-id-label">Institution ID:</span>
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
    plan: tenant?.plan || 'alumni_connect',
    primary_color: tenant?.primary_color || '#0f172a', // matches var(--fc-primary); hex required for type="color" input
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
    <div className="fc-modal-overlay" onClick={onClose} role="button" tabIndex={0} aria-label="Close modal" onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') onClose(); }}>
      <div className="fc-modal" onClick={(e) => e.stopPropagation()} role="dialog" aria-modal="true">
        <div className="fc-modal-header">
          <h3>{isEdit ? 'Edit Tenant' : 'Create New Tenant'}</h3>
          <button type="button" onClick={onClose} aria-label="Close modal" className="fc-modal-close">✕</button>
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
              <option value="alumni_connect">Alumni Connect</option>
              <option value="placements">Placements</option>
              <option value="complete_campus">Complete Campus</option>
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
              {saving ? 'Saving...' : isEdit ? 'Update Institution' : 'Create Institution'}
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
  const [role, setRole] = useState('student');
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
      const data = await getProfileByEmail(email);
      if (!data) {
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
            Institute Role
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
      const [tenants, memberships, entitlements] = await Promise.all([
        // P2-SEC: Select only needed tenant columns
        getTenants(),
        // SSOT: tenant_role is the canonical membership authority.
        // profiles join is display-only (full_name); role decisions use tenant_role.
        getTenantMemberships(),
        getTenantEntitlements(),
      ]);

      setTenants(tenants);
      setMemberships(memberships);
      setEntitlements(entitlements);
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
        await updateTenant(editingTenant.id, formData);
        logActivity(ACTIVITY_TYPES.ACTION, `Updated tenant: ${formData.name}`);
      } else {
        await createTenant(formData);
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
      await addTenantMember(tenantId, userId, role);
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
      await removeTenantMember(tenantId, userId);
      logActivity(ACTIVITY_TYPES.ACTION, `Removed member ${userName} from tenant`);
      await fetchData();
    } catch (removeError) {
      setError(removeError.message);
    } finally {
      setMutationLoading(false);
    }
  };

  return (
    <div className="fc-tenant-panel">
      <div className="fc-section-header">
        <h2>Institution Management</h2>
        <button type="button" onClick={() => { setEditingTenant(null); setShowCreateModal(true); }} className="fc-tenant-btn fc-tenant-btn-primary">
          + New Institution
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
