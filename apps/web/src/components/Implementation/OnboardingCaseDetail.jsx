/**
 * OnboardingCaseDetail.jsx
 *
 * Full case detail page for a single onboarding session.
 * Gives the implementation officer actionable context:
 *   - Tenant info + owner contacts
 *   - Onboarding checklist progress with proof
 *   - Blocker reason + escalation actions
 *   - Activity timeline
 *   - Direct links to tenant config, branding, invitations, package status, support
 *
 * Route: /implementation/onboarding/:sessionId
 * Permission: platform.tenants.manage.io
 *
 * P1 fix (2026-08-02): Replaces the read-only queue with an actionable workspace.
 */
import React, { useState, useEffect, useCallback } from 'react';
import { Link, useParams } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';
import {
  ArrowLeftIcon,
  BuildingOffice2Icon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
  ArrowTopRightOnSquareIcon,
  PaintBrushIcon,
  UserPlusIcon,
  Cog6ToothIcon,
  TagIcon,
  LifebuoyIcon,
  ClipboardDocumentListIcon,
} from '@heroicons/react/24/outline';

dayjs.extend(relativeTime);

const STATUS_META = {
  in_progress: { label: 'In Progress', color: 'bg-slate-100 text-slate-800', dot: 'bg-slate-500' },
  completed: { label: 'Completed', color: 'bg-slate-100 text-slate-800', dot: 'bg-slate-700' },
  failed: { label: 'Failed', color: 'bg-slate-200 text-slate-900', dot: 'bg-slate-900' },
  abandoned: { label: 'Abandoned', color: 'bg-gray-100 text-gray-800', dot: 'bg-slate-400' },
};

const STEP_LABELS = {
  welcome: 'Welcome',
  tenant_setup: 'Institution Setup',
  admin_account: 'Admin Account',
  branding: 'Branding',
  features: 'Feature Configuration',
  review: 'Review',
  complete: 'Complete',
};

const CHECKLIST_STEPS = ['welcome', 'tenant_setup', 'admin_account', 'branding', 'features', 'review', 'complete'];

export default function OnboardingCaseDetail() {
  const { sessionId } = useParams();
  const [session, setSession] = useState(null);
  const [tenant, setTenant] = useState(null);
  const [owner, setOwner] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [noteText, setNoteText] = useState('');
  const [addingNote, setAddingNote] = useState(false);
  const [advancing, setAdvancing] = useState(false);
  const [statusUpdating, setStatusUpdating] = useState(false);

  const fetchCase = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      // Fetch the onboarding session with tenant info
      const { data: sessionData, error: sessionErr } = await supabase
        .from('onboarding_sessions')
        .select(`
          id,
          tenant_id,
          current_step,
          step_state,
          status,
          started_at,
          completed_at,
          last_advanced_at,
          created_at,
          updated_at,
          tenants:tenant_id ( id, name, slug, status, primary_color, plan, settings )
        `)
        .eq('id', sessionId)
        .single();

      if (sessionErr) throw sessionErr;
      if (!sessionData) throw new Error('Onboarding session not found.');
      setSession(sessionData);
      setTenant(sessionData.tenants);

      // Try to fetch the tenant owner (institute_owner membership)
      if (sessionData.tenant_id) {
        const { data: ownerMembership } = await supabase
          .from('tenant_memberships')
          .select(`
            id,
            tenant_role,
            is_active,
            profiles:profile_id ( id, first_name, last_name, email, avatar_url )
          `)
          .eq('tenant_id', sessionData.tenant_id)
          .eq('tenant_role', 'institute_owner')
          .eq('is_active', true)
          .limit(1)
          .maybeSingle();

        if (ownerMembership?.profiles) {
          setOwner(ownerMembership.profiles);
        }
      }
    } catch (err) {
      logger.error('OnboardingCaseDetail fetch error:', err);
      setError(err.message || 'Failed to load onboarding case');
    } finally {
      setLoading(false);
    }
  }, [sessionId]);

  useEffect(() => {
    fetchCase();
  }, [fetchCase]);

  const handleAddNote = async () => {
    if (!noteText.trim() || !session) return;
    setAddingNote(true);
    try {
      // Append note to step_state.notes array
      const existingNotes = session.step_state?.notes || [];
      const newNote = {
        text: noteText.trim(),
        timestamp: new Date().toISOString(),
      };
      const { error: updateErr } = await supabase
        .from('onboarding_sessions')
        .update({
          step_state: {
            ...session.step_state,
            notes: [...existingNotes, newNote],
          },
          updated_at: new Date().toISOString(),
        })
        .eq('id', session.id);

      if (updateErr) throw updateErr;
      setNoteText('');
      // Refresh session data
      fetchCase();
    } catch (err) {
      logger.error('Failed to add note:', err);
    } finally {
      setAddingNote(false);
    }
  };

  const handleAdvanceStep = async () => {
    if (!session) return;
    setAdvancing(true);
    try {
      const { data, error: rpcError } = await supabase
        .rpc('advance_onboarding_step', { p_session_id: session.id });
      if (rpcError) throw rpcError;
      if (!data?.success) throw new Error(data?.error || 'Failed to advance step');
      // Refresh case data
      fetchCase();
    } catch (err) {
      logger.error('Failed to advance step:', err);
    } finally {
      setAdvancing(false);
    }
  };

  const handleStatusChange = async (newStatus) => {
    if (!session) return;
    setStatusUpdating(true);
    try {
      const { data, error: rpcError } = await supabase
        .rpc('update_onboarding_status', { p_session_id: session.id, p_new_status: newStatus });
      if (rpcError) throw rpcError;
      if (!data?.success) throw new Error(data?.error || 'Failed to update status');
      fetchCase();
    } catch (err) {
      logger.error('Failed to update status:', err);
    } finally {
      setStatusUpdating(false);
    }
  };

  if (loading) {
    return (
      <div className="max-w-5xl mx-auto p-6">
        <div className="animate-pulse space-y-4">
          <div className="h-8 bg-gray-200 rounded w-1/3" />
          <div className="h-32 bg-gray-200 rounded w-full" />
          <div className="h-48 bg-gray-200 rounded w-full" />
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="max-w-5xl mx-auto p-6 space-y-4">
        <Link to="/implementation/onboarding" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-800">
          <ArrowLeftIcon className="w-4 h-4" /> Back to queue
        </Link>
        <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
          {error}
        </div>
        <button onClick={fetchCase} className="text-sm text-slate-800 hover:text-slate-900 font-medium">
          Retry
        </button>
      </div>
    );
  }

  if (!session) return null;

  const meta = STATUS_META[session.status] || STATUS_META.in_progress;
  const completedSteps = session.step_state?.completed_steps || [];
  const blocker = session.step_state?.blocker;
  const notes = session.step_state?.notes || [];
  const tenantId = session.tenant_id;
  const tenantName = tenant?.name || 'Unknown Institution';
  const progressPct = Math.round((completedSteps.length / CHECKLIST_STEPS.length) * 100);

  // Action links for the implementation officer
  const actionLinks = [
    { label: 'Institution Details', href: `/platform/tenants/${tenantId}`, icon: BuildingOffice2Icon, description: 'View institution configuration' },
    { label: 'Branding Setup', href: `/admin/settings`, icon: PaintBrushIcon, description: 'Institution branding & colors' },
    { label: 'Invite Users', href: `/admin/invites`, icon: UserPlusIcon, description: 'Manage team invitations' },
    { label: 'Package Status', href: `/platform/tenants/${tenantId}`, icon: TagIcon, description: 'View package & add-ons' },
    { label: 'Support Access', href: `/support/access-requests`, icon: LifebuoyIcon, description: 'Institution support access requests' },
    { label: 'Institution Settings', href: `/admin/settings`, icon: Cog6ToothIcon, description: 'Configuration & preferences' },
  ];

  return (
    <div className="max-w-5xl mx-auto p-4 sm:p-6 space-y-6">
      {/* Breadcrumb */}
      <div className="flex items-center gap-3">
        <Link to="/implementation/onboarding" className="inline-flex items-center gap-1 text-sm text-gray-800 hover:text-gray-800">
          <ArrowLeftIcon className="w-4 h-4" /> Back to queue
        </Link>
        <span className="text-gray-300">/</span>
        <h1 className="text-lg font-semibold text-gray-900">{tenantName}</h1>
        <span className={`inline-flex items-center gap-1.5 rounded-full px-2 py-0.5 text-[11px] font-medium ${meta.color}`}>
          <span className={`h-1.5 w-1.5 rounded-full ${meta.dot}`} />
          {meta.label}
        </span>
      </div>

      {/* Blocker alert */}
      {blocker && (
        <div className="rounded-lg border border-red-200 bg-red-50 p-4" role="alert">
          <div className="flex items-start gap-3">
            <ExclamationTriangleIcon className="w-5 h-5 text-slate-800 flex-shrink-0 mt-0.5" />
            <div className="flex-1">
              <div className="text-sm font-semibold text-red-900">Onboarding Blocked</div>
              <div className="text-sm text-red-700 mt-1">{blocker}</div>
              <div className="mt-3 flex gap-2">
                <button
                  onClick={() => window.location.href = `mailto:${owner?.email || ''}?subject=ForgeCircle Onboarding Blocker - ${tenantName}`}
                  className="inline-flex items-center gap-1 rounded-md bg-slate-800 px-3 py-1.5 text-xs font-medium text-white hover:bg-red-700"
                >
                  Contact owner
                </button>
                <Link
                  to="/implementation/onboarding"
                  className="inline-flex items-center gap-1 rounded-md border border-red-300 px-3 py-1.5 text-xs font-medium text-red-700 hover:bg-red-100"
                >
                  Escalate to queue
                </Link>
              </div>
            </div>
          </div>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Left column: Session info + checklist */}
        <div className="lg:col-span-2 space-y-6">
          {/* Session overview */}
          <div className="bg-white rounded-xl border border-slate-200 p-5 shadow-sm">
            <h2 className="text-sm font-semibold text-gray-900 mb-4 flex items-center gap-2">
              <ClipboardDocumentListIcon className="w-5 h-5 text-gray-400" />
              Onboarding Progress
            </h2>
            <div className="mb-4">
              <div className="flex items-center justify-between text-xs text-gray-800 mb-1">
                <span>{completedSteps.length} of {CHECKLIST_STEPS.length} steps complete</span>
                <span>{progressPct}%</span>
              </div>
              <div className="w-full h-2 bg-gray-200 rounded-full overflow-hidden">
                <div className={`h-full rounded-full ${session.status === 'completed' ? 'bg-slate-700' : 'bg-teal-500'}`} style={{ width: `${progressPct}%` }} />
              </div>
            </div>
            <div className="space-y-2">
              {CHECKLIST_STEPS.map((step) => {
                const isComplete = completedSteps.includes(step);
                const isCurrent = session.current_step === step;
                return (
                  <div
                    key={step}
                    className={`flex items-center gap-3 rounded-lg p-2.5 ${
                      isComplete ? 'bg-green-50 border border-green-200'
                      : isCurrent ? 'bg-blue-50 border border-blue-200'
                      : 'bg-gray-50 border border-gray-200'
                    }`}
                  >
                    {isComplete ? (
                      <CheckCircleIcon className="w-5 h-5 text-green-600 flex-shrink-0" />
                    ) : isCurrent ? (
                      <div className="w-5 h-5 rounded-full border-2 border-blue-500 flex-shrink-0 flex items-center justify-center">
                        <div className="w-2 h-2 bg-slate-500 rounded-full" />
                      </div>
                    ) : (
                      <div className="w-5 h-5 rounded-full border-2 border-gray-300 flex-shrink-0" />
                    )}
                    <span className={`text-sm ${isComplete ? 'text-green-900 font-medium' : isCurrent ? 'text-blue-900 font-medium' : 'text-gray-800'}`}>
                      {STEP_LABELS[step] || step}
                    </span>
                    {isCurrent && !isComplete && (
                      <span className="ml-auto text-xs text-blue-600 font-medium">Current</span>
                    )}
                  </div>
                );
              })}
            </div>

            {/* Step Advance & Status Change Actions */}
            {session.status !== 'completed' && session.status !== 'abandoned' && (
              <div className="mt-4 pt-4 border-t border-slate-200 space-y-3" data-testid="onboarding-actions">
                <div className="flex items-center gap-2">
                  <button
                    onClick={handleAdvanceStep}
                    disabled={advancing || session.current_step === 'complete'}
                    className="inline-flex items-center gap-2 px-4 py-2 text-sm font-medium text-white bg-slate-800 rounded-md hover:bg-slate-900 disabled:opacity-50 disabled:cursor-not-allowed"
                    data-testid="advance-step-btn"
                  >
                    {advancing ? 'Advancing...' : 'Advance to Next Step'}
                  </button>
                  {session.current_step !== 'complete' && (
                    <span className="text-xs text-slate-600">
                      Current: {STEP_LABELS[session.current_step] || session.current_step}
                    </span>
                  )}
                </div>
                <div className="flex items-center gap-2">
                  <span className="text-xs text-slate-600">Change status:</span>
                  <button
                    onClick={() => handleStatusChange('completed')}
                    disabled={statusUpdating}
                    className="px-3 py-1 text-xs font-medium text-slate-800 border border-slate-300 rounded-md hover:bg-slate-50 disabled:opacity-50"
                    data-testid="status-complete-btn"
                  >
                    Mark Completed
                  </button>
                  <button
                    onClick={() => handleStatusChange('failed')}
                    disabled={statusUpdating}
                    className="px-3 py-1 text-xs font-medium text-slate-800 border border-slate-300 rounded-md hover:bg-slate-50 disabled:opacity-50"
                    data-testid="status-fail-btn"
                  >
                    Mark Failed
                  </button>
                  <button
                    onClick={() => handleStatusChange('abandoned')}
                    disabled={statusUpdating}
                    className="px-3 py-1 text-xs font-medium text-slate-800 border border-slate-300 rounded-md hover:bg-slate-50 disabled:opacity-50"
                    data-testid="status-abandon-btn"
                  >
                    Abandon
                  </button>
                </div>
              </div>
            )}
          </div>

          {/* Activity timeline */}
          <div className="bg-white rounded-xl border border-slate-200 p-5 shadow-sm">
            <h2 className="text-sm font-semibold text-gray-900 mb-4">Activity Timeline</h2>
            <div className="space-y-3">
              <div className="flex items-start gap-3 text-sm">
                <div className="w-2 h-2 rounded-full bg-slate-400 mt-1.5 flex-shrink-0" />
                <div>
                  <div className="text-gray-900">Session started</div>
                  <div className="text-xs text-gray-800" title={dayjs(session.started_at).format()}>
                    {dayjs(session.started_at).fromNow()}
                  </div>
                </div>
              </div>
              {session.last_advanced_at && session.last_advanced_at !== session.started_at && (
                <div className="flex items-start gap-3 text-sm">
                  <div className="w-2 h-2 rounded-full bg-teal-500 mt-1.5 flex-shrink-0" />
                  <div>
                    <div className="text-gray-900">Last advanced to: {STEP_LABELS[session.current_step] || session.current_step}</div>
                    <div className="text-xs text-gray-800" title={dayjs(session.last_advanced_at).format()}>
                      {dayjs(session.last_advanced_at).fromNow()}
                    </div>
                  </div>
                </div>
              )}
              {session.completed_at && (
                <div className="flex items-start gap-3 text-sm">
                  <div className="w-2 h-2 rounded-full bg-slate-700 mt-1.5 flex-shrink-0" />
                  <div>
                    <div className="text-gray-900">Session completed</div>
                    <div className="text-xs text-gray-800" title={dayjs(session.completed_at).format()}>
                      {dayjs(session.completed_at).fromNow()}
                    </div>
                  </div>
                </div>
              )}
              {notes.map((note, i) => (
                <div key={i} className="flex items-start gap-3 text-sm">
                  <div className="w-2 h-2 rounded-full bg-slate-500 mt-1.5 flex-shrink-0" />
                  <div>
                    <div className="text-gray-900">{note.text}</div>
                    <div className="text-xs text-gray-800" title={dayjs(note.timestamp).format()}>
                      {dayjs(note.timestamp).fromNow()}
                    </div>
                  </div>
                </div>
              ))}
            </div>

            {/* Add note */}
            <div className="mt-4 border-t border-gray-100 pt-4">
              <div className="flex gap-2">
                <input
                  type="text"
                  value={noteText}
                  onChange={(e) => setNoteText(e.target.value)}
                  placeholder="Add a note (e.g. 'Called owner, left voicemail')..."
                  aria-label="Add implementation note"
                  className="flex-1 rounded-md border-gray-300 text-sm focus:border-teal-500 focus:ring-slate-500"
                  onKeyDown={(e) => { if (e.key === 'Enter') handleAddNote(); }}
                />
                <button
                  onClick={handleAddNote}
                  disabled={!noteText.trim() || addingNote}
                  className="inline-flex items-center rounded-md bg-slate-800 px-3 py-1.5 text-xs font-medium text-white hover:bg-teal-700 disabled:opacity-50"
                >
                  {addingNote ? 'Adding...' : 'Add note'}
                </button>
              </div>
            </div>
          </div>
        </div>

        {/* Right column: Owner info + quick actions */}
        <div className="space-y-6">
          {/* Owner / contact card */}
          <div className="bg-white rounded-xl border border-slate-200 p-5 shadow-sm">
            <h2 className="text-sm font-semibold text-gray-900 mb-4">Accountable Owner</h2>
            {owner ? (
              <div className="space-y-3">
                <div className="flex items-center gap-3">
                  {owner.avatar_url ? (
                    <img src={owner.avatar_url} alt={`${owner.first_name || ''} ${owner.last_name || ''} avatar`.trim()} className="w-10 h-10 rounded-full" />
                  ) : (
                    <div className="w-10 h-10 rounded-full bg-teal-100 flex items-center justify-center text-teal-700 font-medium text-sm">
                      {(owner.first_name?.[0] || '') + (owner.last_name?.[0] || '')}
                    </div>
                  )}
                  <div>
                    <div className="text-sm font-medium text-gray-900">
                      {owner.first_name} {owner.last_name}
                    </div>
                    <div className="text-xs text-gray-800">{owner.email}</div>
                  </div>
                </div>
                <a
                  href={`mailto:${owner.email}?subject=ForgeCircle Onboarding - ${tenantName}`}
                  className="inline-flex items-center gap-1 text-xs text-slate-800 hover:text-slate-900 font-medium"
                >
                  <ArrowTopRightOnSquareIcon className="w-3.5 h-3.5" />
                  Email owner
                </a>
              </div>
            ) : (
              <div className="rounded-lg border border-slate-200 bg-slate-50 p-3">
                <div className="flex items-center gap-2 text-slate-800 text-sm font-medium">
                  <ExclamationTriangleIcon className="w-4 h-4" />
                  No active owner
                </div>
                <p className="text-xs text-slate-700 mt-1">
                  This tenant has no active institute_owner. The owner invite may be pending or was never sent.
                </p>
                <Link
                  to={`/platform/tenants/${tenantId}`}
                  className="mt-2 inline-flex items-center gap-1 text-xs text-slate-900 font-medium hover:underline"
                >
                  View tenant details →
                </Link>
              </div>
            )}
          </div>

          {/* Quick actions */}
          <div className="bg-white rounded-xl border border-slate-200 p-5 shadow-sm">
            <h2 className="text-sm font-semibold text-gray-900 mb-4">Quick Actions</h2>
            <div className="space-y-2">
              {actionLinks.map((action) => {
                const Icon = action.icon;
                return (
                  <Link
                    key={action.label}
                    to={action.href}
                    className="flex items-center gap-3 rounded-lg border border-slate-200 p-3 hover:border-teal-300 hover:bg-teal-50 transition-colors group"
                  >
                    <Icon className="w-5 h-5 text-gray-400 group-hover:text-teal-600 flex-shrink-0" />
                    <div className="flex-1 min-w-0">
                      <div className="text-sm font-medium text-gray-900">{action.label}</div>
                      <div className="text-xs text-gray-800">{action.description}</div>
                    </div>
                    <ArrowTopRightOnSquareIcon className="w-4 h-4 text-gray-300 group-hover:text-teal-500 flex-shrink-0" />
                  </Link>
                );
              })}
            </div>
          </div>

          {/* Session metadata */}
          <div className="bg-white rounded-xl border border-slate-200 p-5 shadow-sm">
            <h2 className="text-sm font-semibold text-gray-900 mb-3">Session Metadata</h2>
            <dl className="space-y-2 text-sm">
              <div className="flex justify-between">
                <dt className="text-gray-800">Session ID</dt>
                <dd className="font-mono text-xs text-gray-800">{session.id.slice(0, 8)}...</dd>
              </div>
              <div className="flex justify-between">
                <dt className="text-gray-800">Institution slug</dt>
                <dd className="text-gray-800">{tenant?.slug || '—'}</dd>
              </div>
              <div className="flex justify-between">
                <dt className="text-gray-800">Plan</dt>
                <dd className="text-gray-800 capitalize">{tenant?.plan || '—'}</dd>
              </div>
              <div className="flex justify-between">
                <dt className="text-gray-800">Created</dt>
                <dd className="text-gray-800" title={dayjs(session.created_at).format()}>
                  {dayjs(session.created_at).fromNow()}
                </dd>
              </div>
            </dl>
          </div>
        </div>
      </div>
    </div>
  );
}
