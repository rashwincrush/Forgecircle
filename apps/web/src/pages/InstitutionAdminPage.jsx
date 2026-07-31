import React, { useEffect, useState } from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useTenant } from '../contexts/TenantContext';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

export default function InstitutionAdminPage() {
  const { user, loading: authLoading } = useAuth();
  const { tenant, isLoading: tenantLoading } = useTenant();
  const [members, setMembers] = useState([]);
  const [invites, setInvites] = useState([]);
  const [loading, setLoading] = useState(true);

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
                alt=""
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
          <h2 className="mb-4 text-lg font-bold text-[var(--fc-text-heading)]">Members</h2>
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
    </div>
  );
}
