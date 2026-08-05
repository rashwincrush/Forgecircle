import React, { useEffect, useState } from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useTenant } from '../contexts/TenantContext';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { toast } from 'react-hot-toast';
import { ConfirmationDialog } from '../components/shared/ConfirmationDialog';

export default function InstitutionAdminPage() {
  const { user, loading: authLoading, tenantRole } = useAuth();
  const { tenant, isLoading: tenantLoading } = useTenant();
  const [members, setMembers] = useState([]);
  const [invites, setInvites] = useState([]);
  const [loading, setLoading] = useState(true);

  // Transfer ownership state
  const [transferModalOpen, setTransferModalOpen] = useState(false);
  const [transferSelectedMember, setTransferSelectedMember] = useState(null);
  const [transferReason, setTransferReason] = useState('');
  const [transferConfirmOpen, setTransferConfirmOpen] = useState(false);
  const [transferLoading2, setTransferLoading2] = useState(false);

  const isOwner = tenantRole === 'institute_owner';

  useEffect(() => {
    if (!tenant?.id || tenant.id === '00000000-0000-0000-0000-000000000001') return;

    const load = async () => {
      setLoading(true);
      try {
        const [membersResult, invitesResult] = await Promise.all([
          supabase
            .from('tenant_memberships')
            .select('id, tenant_role, user_id, is_active, is_default, created_at')
            .eq('tenant_id', tenant.id)
            .order('created_at', { ascending: false }),
          supabase
            .from('tenant_invitations')
            .select('*')
            .eq('tenant_id', tenant.id)
            .order('created_at', { ascending: false }),
        ]);

        if (membersResult.error) throw membersResult.error;
        if (invitesResult.error) throw invitesResult.error;

        // Fetch profiles separately to avoid FK schema cache issues
        let members = membersResult.data || [];
        if (members.length > 0) {
          const userIds = [...new Set(members.map(m => m.user_id).filter(Boolean))];
          if (userIds.length > 0) {
            const { data: profiles } = await supabase
              .from('profiles')
              .select('id, full_name, email')
              .in('id', userIds);
            if (profiles) {
              const profMap = new Map(profiles.map(p => [p.id, p]));
              members = members.map(m => ({ ...m, profiles: profMap.get(m.user_id) || null }));
            }
          }
        }

        setMembers(members);
        setInvites(invitesResult.data || []);
      } catch (err) {
        logger.error('Institution admin load failed', err);
      } finally {
        setLoading(false);
      }
    };

    load();
  }, [tenant]);

  // Transfer ownership handlers
  const handleOpenTransferModal = () => {
    setTransferSelectedMember(null);
    setTransferReason('');
    setTransferModalOpen(true);
  };

  const handleTransferConfirm = () => {
    if (!transferSelectedMember) {
      toast.error('Please select a member to transfer ownership to.');
      return;
    }
    setTransferModalOpen(false);
    setTransferConfirmOpen(true);
  };

  const handleTransferOwnership = async () => {
    setTransferLoading2(true);
    try {
      const { error: rpcError } = await supabase
        .schema('public')
        .rpc('transfer_tenant_ownership', {
          p_tenant_id: tenant.id,
          p_new_owner_user_id: transferSelectedMember,
          p_reason: transferReason || null,
        });
      if (rpcError) throw rpcError;
      toast.success('Ownership transferred successfully. You are now a tenant admin.');
      setTransferConfirmOpen(false);
      // Reload the page to reflect role change
      window.location.reload();
    } catch (err) {
      logger.error('Transfer ownership failed', err);
      toast.error(err.message || 'Failed to transfer ownership.');
    } finally {
      setTransferLoading2(false);
    }
  };

  if (authLoading || tenantLoading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-[var(--fc-bg)] text-[var(--fc-text-body)]">
        Loading…
      </div>
    );
  }

  if (!user) return <Navigate to="/login" state={{ from: '/admin/institution' }} replace />;
  if (!tenant?.id || tenant.id === '00000000-0000-0000-0000-000000000001') {
    return <Navigate to="/institution/signup" replace />;
  }

  return (
    <div className="min-h-screen bg-[var(--fc-bg)] p-4 md:p-8">
      <div className="mx-auto max-w-4xl space-y-6">
        <div className="fc-card p-6 md:p-8">
          <div className="flex items-start gap-4">
            {tenant.logo_url ? (
              <img
                src={tenant.logo_url}
                alt={`${tenant.name || 'Institution'} logo`}
                className="h-16 w-16 rounded-xl object-cover"
              />
            ) : (
              <div
                className="flex h-16 w-16 items-center justify-center rounded-xl text-lg font-bold text-white"
                style={{ background: tenant.primary_color || 'var(--fc-primary)' }}
              >
                {(tenant.name || 'FC').slice(0, 2).toUpperCase()}
              </div>
            )}
            <div>
              <h1 className="text-2xl font-bold text-[var(--fc-text-heading)]">{tenant.name}</h1>
              <p className="text-sm text-[var(--fc-text-muted)]">
                /portal/{tenant.slug} {tenant.domain ? `· ${tenant.domain}` : ''}
              </p>
              <div className="mt-2 flex gap-2 text-xs">
                <span className="fc-pill fc-pill-teal">{tenant.plan || 'alumni_connect'}</span>
                <span className="fc-pill fc-pill-gray">{tenant.settings?.discipline || 'generic'}</span>
              </div>
            </div>
          </div>

          <div className="mt-6 grid grid-cols-1 gap-4 md:grid-cols-3">
            <div className="rounded-2xl bg-[var(--fc-surface-soft)] p-4">
              <div className="text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">Members</div>
              <div className="mt-1 text-2xl font-bold text-[var(--fc-text-heading)]">{members.length}</div>
            </div>
            <div className="rounded-2xl bg-[var(--fc-surface-soft)] p-4">
              <div className="text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">Invites</div>
              <div className="mt-1 text-2xl font-bold text-[var(--fc-text-heading)]">{invites.length}</div>
            </div>
            <div className="rounded-2xl bg-[var(--fc-surface-soft)] p-4">
              <div className="text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">Status</div>
              <div className="mt-1 text-2xl font-bold capitalize text-[var(--fc-text-heading)]">{tenant.status || 'active'}</div>
            </div>
          </div>
        </div>

        <div className="fc-card p-6 md:p-8">
          <div className="mb-4 flex items-center justify-between">
            <h2 className="text-lg font-bold text-[var(--fc-text-heading)]">Members</h2>
            {isOwner && members.length > 1 && (
              <button
                onClick={handleOpenTransferModal}
                className="rounded-lg bg-[var(--fc-primary)] px-4 py-2 text-sm font-semibold text-white hover:opacity-90"
              >
                Transfer Ownership
              </button>
            )}
          </div>
          {loading ? (
            <p className="text-[var(--fc-text-muted)]">Loading…</p>
          ) : members.length === 0 ? (
            <p className="text-[var(--fc-text-muted)]">No members yet.</p>
          ) : (
            <div className="divide-y divide-[var(--fc-border)]">
              {members.map((m) => (
                <div key={m.id} className="flex items-center justify-between py-3">
                  <div>
                    <div className="text-sm font-semibold text-[var(--fc-text-heading)]">
                      {m.profiles?.full_name || m.profiles?.email || 'Unknown'}
                    </div>
                    <div className="text-xs text-[var(--fc-text-muted)]">
                      {m.profiles?.email || ''}
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <span className="fc-pill fc-pill-gray capitalize">{m.tenant_role}</span>
                    {m.is_default && <span className="fc-pill fc-pill-teal">default</span>}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="fc-card p-6 md:p-8">
          <h2 className="mb-4 text-lg font-bold text-[var(--fc-text-heading)]">Pending invitations</h2>
          {loading ? (
            <p className="text-[var(--fc-text-muted)]">Loading…</p>
          ) : invites.length === 0 ? (
            <p className="text-[var(--fc-text-muted)]">No invitations sent yet.</p>
          ) : (
            <div className="divide-y divide-[var(--fc-border)]">
              {invites.map((inv) => (
                <div key={inv.id} className="flex items-center justify-between py-3">
                  <div>
                    <div className="text-sm font-semibold text-[var(--fc-text-heading)]">{inv.email}</div>
                    <div className="text-xs text-[var(--fc-text-muted)]">
                      {inv.role} · {inv.status} · expires {new Date(inv.expires_at).toLocaleDateString()}
                    </div>
                  </div>
                  <span className="fc-pill fc-pill-gray">{inv.status}</span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {/* Transfer Ownership Selection Modal */}
      {transferModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4" onClick={() => setTransferModalOpen(false)}>
          <div className="w-full max-w-lg rounded-2xl bg-[var(--fc-surface)] p-6 shadow-xl" onClick={(e) => e.stopPropagation()}>
            <h3 className="mb-2 text-lg font-bold text-[var(--fc-text-heading)]">Transfer Ownership</h3>
            <p className="mb-4 text-sm text-[var(--fc-text-muted)]">
              Select a member to become the new institute owner. You will be demoted to tenant admin.
            </p>
            <div className="max-h-60 space-y-2 overflow-y-auto">
              {members
                .filter((m) => m.user_id !== user?.id && m.is_active)
                .map((m) => (
                  <label
                    key={m.id}
                    className={`flex cursor-pointer items-center gap-3 rounded-lg border p-3 transition ${
                      transferSelectedMember === m.user_id
                        ? 'border-[var(--fc-primary)] bg-[var(--fc-primary-soft)]'
                        : 'border-[var(--fc-border)] hover:bg-[var(--fc-surface-soft)]'
                    }`}
                  >
                    <input
                      type="radio"
                      name="transferMember"
                      className="sr-only"
                      checked={transferSelectedMember === m.user_id}
                      onChange={() => setTransferSelectedMember(m.user_id)}
                    />
                    <div className="flex-1">
                      <div className="text-sm font-semibold text-[var(--fc-text-heading)]">
                        {m.profiles?.full_name || m.profiles?.email || 'Unknown'}
                      </div>
                      <div className="text-xs text-[var(--fc-text-muted)]">
                        {m.profiles?.email || ''} · {m.tenant_role}
                      </div>
                    </div>
                    {transferSelectedMember === m.user_id && (
                      <span className="text-xs font-semibold text-[var(--fc-primary)]">Selected</span>
                    )}
                  </label>
                ))}
            </div>
            <div className="mt-4">
              <label className="mb-1 block text-xs font-semibold uppercase tracking-wide text-[var(--fc-text-muted)]">
                Reason (optional)
              </label>
              <textarea
                value={transferReason}
                onChange={(e) => setTransferReason(e.target.value)}
                placeholder="Reason for transfer (recorded in audit log)"
                className="w-full rounded-lg border border-[var(--fc-border)] bg-[var(--fc-bg)] p-2 text-sm text-[var(--fc-text-body)]"
                rows={2}
              />
            </div>
            <div className="mt-6 flex justify-end gap-3">
              <button
                onClick={() => setTransferModalOpen(false)}
                className="rounded-lg border border-[var(--fc-border)] px-4 py-2 text-sm font-semibold text-[var(--fc-text-body)] hover:bg-[var(--fc-surface-soft)]"
              >
                Cancel
              </button>
              <button
                onClick={handleTransferConfirm}
                disabled={!transferSelectedMember}
                className="rounded-lg bg-[var(--fc-primary)] px-4 py-2 text-sm font-semibold text-white hover:opacity-90 disabled:opacity-50"
              >
                Continue
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Transfer Ownership Confirmation Dialog */}
      <ConfirmationDialog
        isOpen={transferConfirmOpen}
        onClose={() => setTransferConfirmOpen(false)}
        onConfirm={handleTransferOwnership}
        title="Confirm Ownership Transfer"
        description="This will demote you to tenant admin and promote the selected member to institute owner. This action cannot be undone."
        confirmText="Transfer Ownership"
        variant="danger"
        loading={transferLoading2}
        itemName={members.find((m) => m.user_id === transferSelectedMember)?.profiles?.full_name || members.find((m) => m.user_id === transferSelectedMember)?.profiles?.email || 'selected member'}
      />
    </div>
  );
}
