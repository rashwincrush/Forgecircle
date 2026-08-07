import React, { useState, useEffect, useCallback, useMemo } from 'react';
import PropTypes from 'prop-types';
import { Link } from 'react-router-dom';
import {
  ShieldCheck, GraduationCap, Clock, MapPin, Briefcase,
  CheckCircle, XCircle, Loader2, AlertCircle, Inbox,
  ChevronLeft, Award, Users, BookOpen, Timer, Star,
  Search, ChevronRight, FileCheck, ListChecks, Square, CheckSquare,
} from 'lucide-react';
import { supabase } from '../../utils/supabase';
import { usePermissions } from '../../hooks/usePermissions';
import { adminUpdateMentorStatus, adminUpdateMentorStatusBulk, adminUpdateMenteeStatus, notifyMentorApprovalDecision, notifyMenteeApprovalDecision } from '../../services/adminMentorship';
import { toast } from 'react-hot-toast';
import { isAdmin, isAlumni } from '../../utils/roleIdentity';
import { ROLE_LABELS } from '../../utils/roleLabels';
import logger from '../../utils/logger';
import useDataActionGuard from '../../hooks/useDataActionGuard';

const TABS = [
  { key: 'alumni', label: 'Alumni Mentors', icon: GraduationCap },
  { key: 'admin', label: 'Admin Mentors', icon: ShieldCheck },
  { key: 'mentees', label: 'Mentees', icon: BookOpen },
];

const SORT_OPTIONS = [
  { value: 'oldest', label: 'Oldest first' },
  { value: 'newest', label: 'Newest first' },
];

/* ---------- helpers ---------- */

function formatWaitingTime(isoDate) {
  if (!isoDate) return '';
  const diff = Date.now() - new Date(isoDate).getTime();
  const hours = Math.floor(diff / (1000 * 60 * 60));
  if (hours < 1) return 'Just now';
  if (hours < 24) return hours + 'h';
  const days = Math.floor(hours / 24);
  return days + 'd';
}

function formatWaitingTimeLong(isoDate) {
  if (!isoDate) return '';
  const diff = Date.now() - new Date(isoDate).getTime();
  const hours = Math.floor(diff / (1000 * 60 * 60));
  if (hours < 1) return 'Just now';
  if (hours < 24) return hours + ' hour' + (hours !== 1 ? 's' : '') + ' ago';
  const days = Math.floor(hours / 24);
  if (days < 30) return days + ' day' + (days !== 1 ? 's' : '') + ' ago';
  const months = Math.floor(days / 30);
  return months + ' month' + (months !== 1 ? 's' : '') + ' ago';
}

function getApplicantDisplayName(applicant) {
  if (!applicant) return 'Unknown';
  const full = applicant.full_name?.trim();
  if (full) return full;
  const combined = (applicant.first_name || '') + ' ' + (applicant.last_name || '');
  if (combined.trim()) return combined.trim();
  return applicant.email || 'Unknown';
}

function getInitials(name) {
  if (!name || name === 'Unknown') return '?';
  return name.split(' ').map((n) => n[0]).join('').toUpperCase().slice(0, 2);
}

function Avatar({ src, alt, size = 40 }) {
  return (
    <div
      className="rounded-full bg-ocean-100 flex items-center justify-center text-ocean-700 font-bold flex-shrink-0 overflow-hidden border-2 border-white shadow-sm"
      style={{ width: size, height: size, fontSize: size * 0.38 }}
    >
      {src ? (
        <img src={src} alt={alt} className="w-full h-full object-cover" />
      ) : (
        getInitials(alt)
      )}
    </div>
  );
}

function RejectionReasonModal({ open, userName, onConfirm, onCancel, isLoading, title }) {
  const modalRef = React.useRef(null);
  const textareaRef = React.useRef(null);
  const [reason, setReason] = React.useState('');

  React.useEffect(() => {
    if (!open) {
      setReason('');
      return;
    }
    textareaRef.current?.focus();

    const handleKeyDown = (e) => {
      if (e.key !== 'Tab') return;
      const focusable = modalRef.current?.querySelectorAll(
        'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
      );
      if (!focusable || focusable.length === 0) return;
      const first = focusable[0];
      const last = focusable[focusable.length - 1];

      if (e.shiftKey) {
        if (document.activeElement === first) {
          e.preventDefault();
          last.focus();
        }
      } else {
        if (document.activeElement === last) {
          e.preventDefault();
          first.focus();
        }
      }
    };

    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [open]);

  if (!open) return null;
  const canSubmit = reason.trim().length >= 3;
  const titleId = 'rejection-reason-modal-title';

  return (
    <div ref={modalRef}
         className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm px-4"
         role="dialog" aria-modal="true" aria-labelledby={titleId}>
      <div className="bg-white rounded-xl shadow-xl max-w-md w-full p-6">
        <h3 id={titleId} className="text-lg font-semibold text-gray-900">{title || 'Reject mentor application'}</h3>
        <p className="text-sm text-gray-600 mt-2">
          {userName ? 'Please provide a reason for rejecting ' + userName + '. This helps applicants understand your decision.' : 'Please provide a rejection reason.'}
        </p>
        <div className="mt-4">
          <label htmlFor="rejection-reason" className="block text-sm font-medium text-gray-700 mb-1">
            Reason <span className="text-red-500">*</span>
          </label>
          <textarea
            ref={textareaRef}
            id="rejection-reason"
            rows={3}
            value={reason}
            onChange={(e) => setReason(e.target.value)}
            placeholder="e.g., insufficient experience, incomplete profile..."
            className="w-full rounded-lg border border-gray-300 p-3 text-sm focus:outline-none focus:ring-2 focus:ring-red-500 focus:border-transparent"
            aria-required="true"
          />
          <p className="text-xs text-gray-500 mt-1">
            {reason.trim().length}/500 characters (minimum 3)
          </p>
        </div>
        <div className="flex justify-end gap-2 mt-6">
          <button
            onClick={onCancel}
            disabled={isLoading}
            className="px-4 py-2 rounded-lg text-sm font-medium text-gray-700 hover:bg-gray-100 disabled:opacity-50"
          >
            Cancel
          </button>
          <button
            onClick={() => onConfirm(reason.trim())}
            disabled={isLoading || !canSubmit}
            className="px-4 py-2 rounded-lg text-sm font-medium bg-red-600 hover:bg-red-700 text-white disabled:opacity-50 flex items-center gap-1.5"
          >
            {isLoading && <Loader2 className="w-4 h-4 animate-spin" />}
            Reject
          </button>
        </div>
      </div>
    </div>
  );
}

function ConfirmModal({ open, title, description, confirmLabel, confirmColor, onConfirm, onCancel, isLoading }) {
  const modalRef = React.useRef(null);
  const cancelBtnRef = React.useRef(null);

  React.useEffect(() => {
    if (!open) return;
    // Auto-focus cancel button for safety
    cancelBtnRef.current?.focus();

    const handleKeyDown = (e) => {
      if (e.key !== 'Tab') return;
      const focusable = modalRef.current?.querySelectorAll(
        'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
      );
      if (!focusable || focusable.length === 0) return;
      const first = focusable[0];
      const last = focusable[focusable.length - 1];

      if (e.shiftKey) {
        if (document.activeElement === first) {
          e.preventDefault();
          last.focus();
        }
      } else {
        if (document.activeElement === last) {
          e.preventDefault();
          first.focus();
        }
      }
    };

    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [open]);

  if (!open) return null;
  const colorMap = {
    green: 'bg-green-600 hover:bg-green-700 text-white',
    red: 'bg-red-600 hover:bg-red-700 text-white',
  };
  const titleId = 'confirm-modal-title-' + confirmColor;
  return (
    <div ref={modalRef}
         className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm px-4"
         role="dialog" aria-modal="true" aria-labelledby={titleId}>
      <div className="bg-white rounded-xl shadow-xl max-w-md w-full p-6">
        <h3 id={titleId} className="text-lg font-semibold text-gray-900">{title}</h3>
        <p className="text-sm text-gray-600 mt-2">{description}</p>
        <div className="flex justify-end gap-2 mt-6">
          <button
            ref={cancelBtnRef}
            onClick={onCancel}
            disabled={isLoading}
            className="px-4 py-2 rounded-lg text-sm font-medium text-gray-700 hover:bg-gray-100 disabled:opacity-50"
          >
            Cancel
          </button>
          <button
            onClick={onConfirm}
            disabled={isLoading}
            className={'px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-1.5 ' + colorMap[confirmColor]}
          >
            {isLoading && <Loader2 className="w-4 h-4 animate-spin" />}
            {confirmLabel}
          </button>
        </div>
      </div>
    </div>
  );
}

/* ---------- checklist item ---------- */

function CheckItem({ label, ok, detail }) {
  return (
    <div className="flex items-start gap-2 text-sm">
      {ok ? (
        <CheckCircle className="w-4 h-4 text-green-500 mt-0.5 flex-shrink-0" />
      ) : (
        <XCircle className="w-4 h-4 text-gray-500 mt-0.5 flex-shrink-0" />
      )}
      <div>
        <span className={ok ? 'text-gray-700' : 'text-gray-600'}>{label}</span>
        {detail && <span className="text-gray-500 text-xs ml-1">({detail})</span>}
      </div>
    </div>
  );
}

/* ---------- action button bar ---------- */

function ActionBar({ canApprove, mutatingId, applicantId, applicantName, onApprove, onReject, position }) {
  const isApproving = mutatingId === (applicantId + ':approved');
  const isRejecting = mutatingId === (applicantId + ':rejected');
  const busy = mutatingId !== null;

  return (
    <div className={'flex flex-col sm:flex-row items-stretch sm:items-center gap-2 ' + (position === 'header' ? 'sm:justify-end' : '')}>
      <button
        onClick={onApprove}
        disabled={!canApprove || busy}
        aria-label={'Approve ' + applicantName + ' as mentor'}
        className={'inline-flex items-center justify-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition-colors ' +
          (isApproving
            ? 'bg-green-100 text-green-700 cursor-wait'
            : canApprove
            ? 'bg-green-700 text-white hover:bg-green-800 active:bg-green-900 shadow-sm'
            : 'bg-gray-100 text-gray-500 cursor-not-allowed'
          )}
      >
        {isApproving ? <Loader2 className="w-4 h-4 animate-spin" /> : <CheckCircle className="w-4 h-4" />}
        {isApproving ? 'Approving...' : 'Approve'}
      </button>
      <button
        onClick={onReject}
        disabled={!canApprove || busy}
        aria-label={'Reject ' + applicantName + ' mentor application'}
        className={'inline-flex items-center justify-center gap-2 px-4 py-2 rounded-lg text-sm font-medium border transition-colors ' +
          (isRejecting
            ? 'bg-red-50 text-red-700 cursor-wait'
            : canApprove
            ? 'bg-white text-red-600 border-gray-300 hover:bg-red-50 hover:border-red-200 active:bg-red-100'
            : 'bg-gray-100 text-gray-500 border-gray-200 cursor-not-allowed'
          )}
      >
        {isRejecting ? <Loader2 className="w-4 h-4 animate-spin" /> : <XCircle className="w-4 h-4" />}
        {isRejecting ? 'Rejecting...' : 'Reject'}
      </button>
    </div>
  );
}

/* ---------- main component ---------- */

const AdminMentorApprovals = () => {
  const { isAdmin: isAdminUser } = usePermissions();
  const { canExport, blockReason } = useDataActionGuard();
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [pending, setPending] = useState([]);
  const [menteePending, setMenteePending] = useState([]);
  const [activeTab, setActiveTab] = useState('alumni');
  const [searchQuery, setSearchQuery] = useState('');
  const [sortOrder, setSortOrder] = useState('oldest');
  const [selectedId, setSelectedId] = useState(null);
  const [mutatingId, setMutatingId] = useState(null);
  const [confirmModal, setConfirmModal] = useState(null);
  const [selectedIds, setSelectedIds] = useState(new Set());
  const [bulkRejectOpen, setBulkRejectOpen] = useState(false);

  /* ---- data fetch ---- */
  const fetchPending = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const { data, error } = await supabase
        .from('mentors')
        .select(
          `id, status, expertise, mentoring_experience_years, max_mentees,
           mentoring_capacity_hours_per_month, mentoring_preferences,
           mentoring_statement, mentoring_experience_description, created_at,
           applicant:profiles!mentors_user_id_fkey (
             id, full_name, first_name, last_name, role, avatar_url,
             is_approved, alumni_verification_status, current_job_title,
             company_name, location, graduation_year, degree_code, about, email
           )`
        )
        .eq('status', 'pending')
        .order('created_at', { ascending: true });
      if (error) throw error;
      setPending(data || []);
    } catch (e) {
      logger.error('Failed to load pending mentor approvals:', e);
      setError('Failed to load pending mentor approvals');
    } finally {
      setLoading(false);
    }
  }, []);

  /* ---- mentee data fetch ---- */
  const fetchMentees = useCallback(async () => {
    try {
      const { data, error } = await supabase
        .from('mentees')
        .select(
          `id, status, career_goals, preferred_industry, created_at,
           applicant:profiles!mentees_user_id_fkey (
             id, full_name, first_name, last_name, role, avatar_url,
             is_approved, current_job_title, company_name, location,
             graduation_year, degree_code, about, email
           )`
        )
        .eq('status', 'pending')
        .order('created_at', { ascending: true });
      if (error) throw error;
      setMenteePending(data || []);
    } catch (e) {
      logger.error('Failed to load pending mentee approvals:', e);
    }
  }, []);

  useEffect(() => {
    fetchPending();
    fetchMentees();
  }, [fetchPending, fetchMentees]);

  /* ---- derived data ---- */
  const alumniRequests = useMemo(
    () => pending.filter((p) => !isAdmin(p.applicant?.role)),
    [pending]
  );
  const adminRequests = useMemo(
    () => pending.filter((p) => isAdmin(p.applicant?.role)),
    [pending]
  );

  const currentQueueRaw = activeTab === 'mentees' ? menteePending : (activeTab === 'alumni' ? alumniRequests : adminRequests);

  const filteredQueue = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    let list = currentQueueRaw;
    if (q) {
      list = list.filter((row) => {
        const a = row.applicant || {};
        const name = getApplicantDisplayName(a).toLowerCase();
        const email = (a.email || '').toLowerCase();
        const company = (a.company_name || '').toLowerCase();
        const expertise = (row.expertise || []).join(' ').toLowerCase();
        return name.includes(q) || email.includes(q) || company.includes(q) || expertise.includes(q);
      });
    }
    if (sortOrder === 'newest') {
      list = [...list].sort((a, b) => new Date(b.created_at) - new Date(a.created_at));
    }
    return list;
  }, [currentQueueRaw, searchQuery, sortOrder]);

  const selectedRecord = useMemo(
    () => filteredQueue.find((r) => r.id === selectedId) || filteredQueue[0] || null,
    [filteredQueue, selectedId]
  );

  useEffect(() => {
    if (filteredQueue.length > 0 && !filteredQueue.find((r) => r.id === selectedId)) {
      setSelectedId(filteredQueue[0].id);
    }
    if (filteredQueue.length === 0) {
      setSelectedId(null);
    }
  }, [filteredQueue, selectedId]);

  const totalPending = alumniRequests.length + adminRequests.length + menteePending.length;
  const oldestWaiting = pending.length > 0 ? formatWaitingTimeLong(pending[0].created_at) : null;

  /* ---- actions ---- */
  const canApprove = isAdminUser;

  const handleDecision = async (userId, decision, reason) => {
    setMutatingId(userId + ':' + decision);
    setConfirmModal(null);
    try {
      if (activeTab === 'mentees') {
        await adminUpdateMenteeStatus(userId, decision);
        toast.success('Mentee ' + (decision === 'approved' ? 'approved' : 'rejected') + ' successfully.');
        setMenteePending((prev) => prev.filter((p) => p.applicant?.id !== userId));
        notifyMenteeApprovalDecision({ menteeUserId: userId, decision, reason }).catch((e) => logger.warn('AdminMentorApprovals: mentee notification failed:', e));
      } else {
        await adminUpdateMentorStatus(userId, decision, reason);
        toast.success('Mentor ' + (decision === 'approved' ? 'approved' : 'rejected') + ' successfully.');
        setPending((prev) => prev.filter((p) => p.applicant?.id !== userId));
        notifyMentorApprovalDecision({ mentorUserId: userId, decision, reason }).catch((e) => logger.warn('AdminMentorApprovals: notification failed:', e));
      }
    } catch (e) {
      const friendlyMessage = e?.message || 'Unknown error';
      logger.error('Approval error:', e);
      setError('Failed to update: ' + friendlyMessage);
      toast.error('Unable to update: ' + friendlyMessage);
    } finally {
      setMutatingId(null);
    }
  };

  const openConfirm = (type, userId, userName) => {
    setConfirmModal({ type, userId, userName });
  };

  /* ---- bulk selection ---- */
  const applicantIds = useMemo(
    () => new Set(filteredQueue.map((r) => r.applicant?.id).filter(Boolean)),
    [filteredQueue]
  );

  const toggleSelect = (userId) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(userId)) next.delete(userId);
      else next.add(userId);
      return next;
    });
  };

  const selectAll = () => {
    setSelectedIds(new Set(applicantIds));
  };

  const clearSelection = () => {
    setSelectedIds(new Set());
  };

  const isAllSelected = applicantIds.size > 0 && selectedIds.size === applicantIds.size;

  const handleBulkApprove = async () => {
    if (selectedIds.size === 0) return;
    setMutatingId('bulk:approve');
    try {
      const results = await adminUpdateMentorStatusBulk(Array.from(selectedIds), 'approved');
      const succeeded = results.filter((r) => r.success);
      const failed = results.filter((r) => !r.success);
      toast.success(`Approved ${succeeded.length} mentor${succeeded.length !== 1 ? 's' : ''}`);
      if (failed.length > 0) {
        toast.error(`${failed.length} failed: ${failed.map((f) => f.message).join(', ')}`);
      }
      // P3 fix: Notify each approved mentor (fire-and-forget)
      Array.from(selectedIds).forEach((uid) => {
        notifyMentorApprovalDecision({ mentorUserId: uid, decision: 'approved' }).catch((e) => logger.warn('AdminMentorApprovals: notification failed:', e));
      });
      setPending((prev) => prev.filter((p) => !selectedIds.has(p.applicant?.id)));
      setSelectedIds(new Set());
    } catch (e) {
      logger.error('Bulk approve error:', e);
      toast.error('Bulk approve failed: ' + (e?.message || 'Unknown error'));
    } finally {
      setMutatingId(null);
    }
  };

  const handleBulkReject = async (reason) => {
    if (selectedIds.size === 0) return;
    setBulkRejectOpen(false);
    setMutatingId('bulk:reject');
    try {
      const results = await adminUpdateMentorStatusBulk(Array.from(selectedIds), 'rejected', reason);
      const succeeded = results.filter((r) => r.success);
      const failed = results.filter((r) => !r.success);
      toast.success(`Rejected ${succeeded.length} mentor${succeeded.length !== 1 ? 's' : ''}`);
      if (failed.length > 0) {
        toast.error(`${failed.length} failed: ${failed.map((f) => f.message).join(', ')}`);
      }
      // P3 fix: Notify each rejected mentor (fire-and-forget)
      Array.from(selectedIds).forEach((uid) => {
        notifyMentorApprovalDecision({ mentorUserId: uid, decision: 'rejected', reason }).catch((e) => logger.warn('AdminMentorApprovals: notification failed:', e));
      });
      setPending((prev) => prev.filter((p) => !selectedIds.has(p.applicant?.id)));
      setSelectedIds(new Set());
    } catch (e) {
      logger.error('Bulk reject error:', e);
      toast.error('Bulk reject failed: ' + (e?.message || 'Unknown error'));
    } finally {
      setMutatingId(null);
    }
  };

  /* ---- csv export ---- */
  const handleExportCSV = () => {
    const rows = filteredQueue.map((item) => ({
      Name: item.applicant?.full_name || '',
      Email: item.applicant?.email || '',
      Role: item.applicant?.role || '',
      Job: item.applicant?.current_job_title || '',
      Company: item.applicant?.company_name || '',
      Location: item.applicant?.location || '',
      'Grad Year': item.applicant?.graduation_year || '',
      'Max Mentees': item.max_mentees || '',
      'Hours/Month': item.mentoring_capacity_hours_per_month || '',
      'Experience Years': item.mentoring_experience_years || '',
      Expertise: (item.expertise || []).join(', '),
      Statement: (item.mentoring_statement || '').replace(/\n/g, ' '),
      'Applied At': item.created_at || '',
    }));
    if (rows.length === 0) {
      toast.error('No data to export');
      return;
    }
    const headers = Object.keys(rows[0]);
    const csv = [
      headers.join(','),
      ...rows.map((r) =>
        headers.map((h) => {
          const val = r[h] || '';
          const escaped = String(val).replace(/"/g, '""');
          return `"${escaped}"`;
        }).join(',')
      ),
    ].join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `mentor-applicants-${activeTab}-${new Date().toISOString().split('T')[0]}.csv`;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(link.href);
    toast.success(`Exported ${rows.length} applicants to CSV`);
  };

  /* ---- loading skeleton ---- */
  if (loading) {
    return (
      <div className="bg-gray-50 min-h-screen">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 py-6">
          <div className="animate-pulse space-y-4">
            <div className="h-6 bg-gray-200 rounded w-1/4" />
            <div className="h-4 bg-gray-200 rounded w-1/3" />
            <div className="grid grid-cols-1 lg:grid-cols-[320px_1fr] gap-6 mt-6">
              <div className="space-y-3">
                <div className="h-10 bg-gray-200 rounded-lg" />
                <div className="h-20 bg-gray-200 rounded-xl" />
                <div className="h-20 bg-gray-200 rounded-xl" />
              </div>
              <div className="space-y-3">
                <div className="h-24 bg-gray-200 rounded-xl" />
                <div className="h-40 bg-gray-200 rounded-xl" />
              </div>
            </div>
          </div>
        </div>
      </div>
    );
  }

  /* ---- error state ---- */
  if (error) {
    return (
      <div className="bg-gray-50 min-h-screen">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 py-12">
          <div className="rounded-xl border border-red-200 bg-white p-6 flex items-start gap-3 shadow-sm">
            <AlertCircle className="w-5 h-5 text-red-600 mt-0.5 flex-shrink-0" />
            <div>
              <p className="text-sm font-medium text-red-800">{error}</p>
              <button
                onClick={fetchPending}
                className="mt-2 text-sm text-red-700 underline hover:text-red-900"
              >
                Try again
              </button>
            </div>
          </div>
        </div>
      </div>
    );
  }

  /* ---- main render ---- */
  return (
    <div className="bg-gray-50 min-h-screen">
      <div className="max-w-6xl mx-auto px-4 sm:px-6 py-6">
        {/* Header */}
        <div className="mb-5">
          <Link
            to="/admin/settings"
            className="inline-flex items-center gap-1 text-sm text-gray-500 hover:text-gray-800 mb-2 transition-colors"
          >
            <ChevronLeft className="w-4 h-4" />
            Back to Admin Settings
          </Link>
          <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
            <div>
              <h1 className="text-xl font-bold text-gray-900">Mentorship Approvals</h1>
              <p className="text-sm text-gray-500">
                Review mentor and mentee applications from alumni, admin staff, and students.
              </p>
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-slate-50 border border-slate-200 px-3 py-1 text-xs font-medium text-slate-700">
                <Clock className="w-3.5 h-3.5" />
                {totalPending} pending
              </span>
              <span className="inline-flex items-center gap-1.5 rounded-full bg-blue-50 border border-blue-200 px-3 py-1 text-xs font-medium text-blue-700">
                <GraduationCap className="w-3.5 h-3.5" />
                {alumniRequests.length} alumni
              </span>
              {adminRequests.length > 0 && (
                <span className="inline-flex items-center gap-1.5 rounded-full bg-purple-50 border border-purple-200 px-3 py-1 text-xs font-medium text-purple-700">
                  <ShieldCheck className="w-3.5 h-3.5" />
                  {adminRequests.length} admin
                </span>
              )}
              {menteePending.length > 0 && (
                <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-50 border border-emerald-200 px-3 py-1 text-xs font-medium text-emerald-700">
                  <BookOpen className="w-3.5 h-3.5" />
                  {menteePending.length} mentees
                </span>
              )}
              {oldestWaiting && (
                <span className="inline-flex items-center gap-1.5 rounded-full bg-gray-100 border border-gray-200 px-3 py-1 text-xs font-medium text-gray-600">
                  <Timer className="w-3.5 h-3.5" />
                  Longest wait: {oldestWaiting}
                </span>
              )}
            </div>
          </div>
        </div>

        {/* Tabs + Controls */}
        <div className="flex flex-col sm:flex-row sm:items-center gap-3 mb-4 bg-white rounded-xl border border-gray-200/80 p-2 shadow-sm">
          <div className="flex gap-1">
            {TABS.map((tab) => {
              const count = tab.key === 'alumni' ? alumniRequests.length : tab.key === 'mentees' ? menteePending.length : adminRequests.length;
              const isActive = activeTab === tab.key;
              const Icon = tab.icon;
              return (
                <button
                  key={tab.key}
                  onClick={() => setActiveTab(tab.key)}
                  className={'flex items-center gap-1.5 px-3 py-2 rounded-lg text-sm font-medium transition-colors ' +
                    (isActive
                      ? 'bg-ocean-50 text-ocean-700 border border-ocean-200'
                      : 'text-gray-500 hover:text-gray-700 hover:bg-gray-50 border border-transparent'
                    )}
                >
                  <Icon className="w-4 h-4" />
                  {tab.label}
                  <span className={'ml-0.5 text-xs font-bold ' + (isActive ? 'text-ocean-600' : 'text-gray-600')}>
                    {count}
                  </span>
                </button>
              );
            })}
          </div>

          <div className="flex items-center gap-2 flex-1 sm:justify-end">
            <div className="relative flex-1 sm:flex-initial sm:w-64">
              <Search className="absolute left-2.5 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-500" />
              <input
                type="text"
                placeholder="Search name, email, company..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="w-full pl-9 pr-10 py-2 rounded-lg border border-gray-200 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 focus:border-transparent bg-gray-50"
              />
              {searchQuery && (
                <button
                  onClick={() => setSearchQuery('')}
                  className="absolute right-2.5 top-1/2 -translate-y-1/2 text-gray-500 hover:text-gray-600 text-xs"
                >
                  Clear
                </button>
              )}
            </div>
            <select
              value={sortOrder}
              onChange={(e) => setSortOrder(e.target.value)}
              aria-label="Sort mentor applications"
              className="pl-2 pr-8 py-2 rounded-lg border border-gray-200 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 bg-gray-50"
            >
              {SORT_OPTIONS.map((opt) => (
                <option key={opt.value} value={opt.value}>{opt.label}</option>
              ))}
            </select>
          </div>
        </div>

        {/* Showing count + Bulk bar */}
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2 mb-3 px-1">
          <p className="text-xs text-gray-500">
            Showing {filteredQueue.length} {activeTab} application{filteredQueue.length !== 1 ? 's' : ''}
            {searchQuery && ' matching "' + searchQuery + '"'}
          </p>
          <div className="flex items-center gap-2">
            {filteredQueue.length > 0 && (
              <button
                onClick={canExport ? handleExportCSV : undefined}
                disabled={!canExport}
                className="inline-flex items-center gap-1 text-xs font-medium text-ocean-600 hover:text-ocean-800 disabled:opacity-50 disabled:cursor-not-allowed"
                title={!canExport ? blockReason : 'Export to CSV'}
              >
                <FileCheck className="w-4 h-4" />
                Export CSV
              </button>
            )}
            {filteredQueue.length > 0 && (
              <>
                <button
                  onClick={isAllSelected ? clearSelection : selectAll}
                  className="inline-flex items-center gap-1 text-xs font-medium text-gray-600 hover:text-gray-900"
                >
                  {isAllSelected ? <CheckSquare className="w-4 h-4" /> : <Square className="w-4 h-4" />}
                  {isAllSelected ? 'Deselect all' : 'Select all'}
                </button>
                {selectedIds.size > 0 && (
                  <>
                    <span className="text-xs text-gray-400">|</span>
                    <span className="text-xs font-medium text-ocean-700">{selectedIds.size} selected</span>
                    <button
                      onClick={handleBulkApprove}
                      disabled={mutatingId !== null}
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-xs font-medium bg-green-600 hover:bg-green-700 text-white disabled:opacity-50"
                    >
                      {mutatingId === 'bulk:approve' && <Loader2 className="w-3 h-3 animate-spin" />}
                      Approve
                    </button>
                    <button
                      onClick={() => setBulkRejectOpen(true)}
                      disabled={mutatingId !== null}
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-xs font-medium bg-red-600 hover:bg-red-700 text-white disabled:opacity-50"
                    >
                      {mutatingId === 'bulk:reject' && <Loader2 className="w-3 h-3 animate-spin" />}
                      Reject
                    </button>
                  </>
                )}
              </>
            )}
          </div>
        </div>

        {/* Empty state */}
        {filteredQueue.length === 0 ? (
          <div className="text-center py-16 bg-white rounded-xl border border-gray-200/80 shadow-sm">
            <div className="inline-flex items-center justify-center w-14 h-14 rounded-full bg-green-50 mb-4">
              <Inbox className="w-7 h-7 text-green-500" />
            </div>
            <h3 className="text-base font-semibold text-gray-900">All caught up!</h3>
            <p className="text-sm text-gray-500 mt-1 max-w-sm mx-auto">
              {searchQuery
                ? 'No ' + activeTab + ' applications match your search.'
                : activeTab === 'mentees'
                  ? 'No pending mentee applications. Students who apply to be mentees will appear here for approval.'
                  : 'No pending ' + activeTab + ' mentor applications. Applications are typically reviewed within 24-48 hours.'}
            </p>
            {searchQuery && (
              <button
                onClick={() => setSearchQuery('')}
                className="mt-3 text-sm text-ocean-600 hover:text-ocean-700 underline"
              >
                Clear search
              </button>
            )}
          </div>
        ) : (
          /* Two-column layout */
          <div className="grid grid-cols-1 lg:grid-cols-[320px_1fr] gap-5">
            {/* Left: Queue */}
            <div className="space-y-2">
              <div className="flex items-center justify-between px-1 mb-1">
                <p className="text-xs font-medium text-gray-600 uppercase tracking-wider">Queue</p>
                <p className="text-xs text-gray-600">{filteredQueue.length} item{filteredQueue.length !== 1 ? 's' : ''}</p>
              </div>
              {filteredQueue.map((row) => {
                const a = row.applicant || {};
                const name = getApplicantDisplayName(a);
                const isSelected = selectedRecord?.id === row.id;
                const isProcessing = mutatingId !== null;

                const isRowSelected = selectedIds.has(a.id);

                return (
                  <div
                    key={row.id}
                    className={'group w-full text-left flex items-start gap-3 p-3 rounded-xl border transition-all relative overflow-hidden ' +
                      (isSelected
                        ? 'border-ocean-300 bg-white shadow-sm ring-1 ring-ocean-200/50'
                        : 'border-gray-200/80 bg-white hover:border-gray-300 hover:shadow-sm'
                      ) + ' ' +
                      (isProcessing ? 'opacity-60 cursor-not-allowed' : 'cursor-pointer')}
                  >
                    {/* Selected accent bar */}
                    {isSelected && (
                      <div className="absolute left-0 top-2 bottom-2 w-[3px] rounded-full bg-ocean-600" />
                    )}
                    {/* Bulk checkbox */}
                    <div className="pt-1 flex-shrink-0">
                      <button
                        onClick={(e) => {
                          e.stopPropagation();
                          toggleSelect(a.id);
                        }}
                        className="p-1 rounded hover:bg-gray-100 focus:outline-none focus:ring-2 focus:ring-ocean-500"
                        aria-label={isRowSelected ? 'Deselect ' + name : 'Select ' + name}
                      >
                        {isRowSelected ? (
                          <CheckSquare className="w-4 h-4 text-ocean-600" />
                        ) : (
                          <Square className="w-4 h-4 text-gray-400" />
                        )}
                      </button>
                    </div>
                    {/* Row click area */}
                    <button
                      onClick={() => setSelectedId(row.id)}
                      disabled={isProcessing}
                      className="flex-1 min-w-0 flex items-start gap-3 text-left bg-transparent border-none p-0 cursor-pointer disabled:cursor-not-allowed"
                    >
                    <div className={isSelected ? 'pl-1' : ''}>
                      <Avatar src={a.avatar_url} alt={name} size={40} />
                    </div>
                    <div className="flex-1 min-w-0">
                      <div className="flex items-center justify-between gap-2">
                        <span className={'text-sm font-medium truncate ' + (isSelected ? 'text-ocean-700' : 'text-gray-900')}>
                          {name}
                        </span>
                        <span className="text-[10px] text-gray-600 flex-shrink-0 font-medium tabular-nums">
                          {formatWaitingTime(row.created_at)}
                        </span>
                      </div>
                      <div className="flex items-center gap-1.5 mt-1 flex-wrap">
                        <span className={'inline-flex items-center rounded-full px-1.5 py-0 text-[10px] font-medium ' +
                          (isAlumni(a.role)
                            ? 'bg-blue-50 text-blue-700 border border-blue-100'
                            : isAdmin(a.role)
                            ? 'bg-purple-50 text-purple-700 border border-purple-100'
                            : 'bg-gray-50 text-gray-700 border border-gray-100'
                          )}>
                          {ROLE_LABELS[a.role] || 'Alumni'}
                        </span>
                      </div>
                      {(a.current_job_title || a.company_name) && (
                        <p className="text-xs text-gray-500 mt-1 truncate">
                          {a.current_job_title}{a.current_job_title && a.company_name ? ' · ' : ''}{a.company_name}
                        </p>
                      )}
                      {Array.isArray(row.expertise) && row.expertise.length > 0 && (
                        <div className="flex flex-wrap gap-1 mt-1.5">
                          {row.expertise.slice(0, 2).map((tag, i) => (
                            <span key={i} className="inline-flex items-center rounded bg-gray-100 px-1.5 py-0.5 text-[10px] font-medium text-gray-600">
                              {tag}
                            </span>
                          ))}
                          {row.expertise.length > 2 && (
                            <span className="text-[10px] text-gray-600 self-center">+{row.expertise.length - 2}</span>
                          )}
                        </div>
                      )}
                    </div>
                    <ChevronRight className={'w-4 h-4 flex-shrink-0 mt-2 transition-colors ' + (isSelected ? 'text-ocean-600' : 'text-gray-500 group-hover:text-gray-500')} />
                  </button>
                  </div>
                );
              })}
            </div>

            {/* Right: Detail Panel */}
            {selectedRecord && (
              <div className="min-h-[60vh]">
                {/* Main detail card */}
                <div className="bg-white rounded-xl border border-gray-200/80 shadow-sm overflow-hidden">
                  {/* Header: Identity + Actions */}
                  <div className="p-5 sm:p-6">
                    <div className="flex flex-col sm:flex-row sm:items-start gap-4">
                      <Avatar src={selectedRecord.applicant?.avatar_url} alt={getApplicantDisplayName(selectedRecord.applicant)} size={64} />
                      <div className="flex-1 min-w-0">
                        <div className="flex flex-col sm:flex-row sm:items-start sm:justify-between gap-3">
                          <div>
                            <div className="flex items-center gap-2 flex-wrap">
                              <h2 className="text-lg font-bold text-gray-900">{getApplicantDisplayName(selectedRecord.applicant)}</h2>
                              <span className={'inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium border ' +
                                (isAlumni(selectedRecord.applicant?.role)
                                  ? 'bg-blue-50 text-blue-700 border-blue-200'
                                  : isAdmin(selectedRecord.applicant?.role)
                                  ? 'bg-purple-50 text-purple-700 border-purple-200'
                                  : 'bg-gray-50 text-gray-700 border-gray-200'
                                )}>
                                {ROLE_LABELS[selectedRecord.applicant?.role] || 'Alumni'}
                              </span>
                            </div>
                            <p className="text-sm text-gray-500 mt-0.5">{selectedRecord.applicant?.email}</p>
                            <div className="flex items-center gap-2 mt-2 flex-wrap">
                              <span className="inline-flex items-center gap-1 rounded-full bg-slate-50 border border-slate-200 px-2 py-0.5 text-xs text-slate-700 font-medium">
                                <Clock className="w-3 h-3" />
                                {formatWaitingTimeLong(selectedRecord.created_at)}
                              </span>
                              {selectedRecord.applicant?.is_approved && (
                                <span className="inline-flex items-center gap-1 rounded-full bg-green-50 border border-green-200 px-2 py-0.5 text-xs text-green-700 font-medium">
                                  <CheckCircle className="w-3 h-3" />
                                  Account approved
                                </span>
                              )}
                              {selectedRecord.applicant?.alumni_verification_status && (
                                <span className={'inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-xs font-medium ' +
                                  (selectedRecord.applicant.alumni_verification_status === 'approved'
                                    ? 'bg-green-50 border-green-200 text-green-700'
                                    : 'bg-slate-50 border-slate-200 text-slate-700'
                                  )}>
                                  <ShieldCheck className="w-3 h-3" />
                                  Alumni: {selectedRecord.applicant.alumni_verification_status}
                                </span>
                              )}
                            </div>
                          </div>
                          {/* Desktop actions in header */}
                          <div className="hidden sm:block">
                            <ActionBar
                              canApprove={canApprove}
                              mutatingId={mutatingId}
                              applicantId={selectedRecord.applicant?.id}
                              applicantName={getApplicantDisplayName(selectedRecord.applicant)}
                              onApprove={() => openConfirm('approve', selectedRecord.applicant?.id, getApplicantDisplayName(selectedRecord.applicant))}
                              onReject={() => openConfirm('reject', selectedRecord.applicant?.id, getApplicantDisplayName(selectedRecord.applicant))}
                              position="header"
                            />
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>

                  {/* Review Summary */}
                  <div className="px-5 sm:px-6 pb-5 sm:pb-6 border-t border-gray-100">
                    <div className="bg-gray-50/70 rounded-xl border border-gray-100 p-4 pt-5">
                      <div className="flex items-center gap-2 mb-3">
                        <ListChecks className="w-4 h-4 text-ocean-600" />
                        <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wider">Review Summary</h3>
                      </div>
                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-y-2 gap-x-6">
                        <CheckItem
                          label="Account approved"
                          ok={!!selectedRecord.applicant?.is_approved}
                        />
                        <CheckItem
                          label="Alumni verification"
                          ok={selectedRecord.applicant?.alumni_verification_status === 'approved'}
                          detail={selectedRecord.applicant?.alumni_verification_status || 'none'}
                        />
                        <CheckItem
                          label="Expertise listed"
                          ok={Array.isArray(selectedRecord.expertise) && selectedRecord.expertise.length > 0}
                          detail={Array.isArray(selectedRecord.expertise) ? selectedRecord.expertise.length + ' tags' : 'none'}
                        />
                        <CheckItem
                          label="Mentoring statement"
                          ok={!!selectedRecord.mentoring_statement}
                        />
                        <CheckItem
                          label="Capacity configured"
                          ok={selectedRecord.max_mentees !== null || selectedRecord.mentoring_capacity_hours_per_month !== null}
                        />
                        <CheckItem
                          label="Experience described"
                          ok={!!selectedRecord.mentoring_experience_description}
                        />
                      </div>
                    </div>
                  </div>

                  {/* Sections */}
                  <div className="border-t border-gray-100">
                    {/* Professional */}
                    {(selectedRecord.applicant?.current_job_title || selectedRecord.applicant?.company_name || selectedRecord.applicant?.location || selectedRecord.applicant?.graduation_year) && (
                      <div className="p-5 sm:p-6 border-b border-gray-50">
                        <div className="flex items-center gap-2 mb-4">
                          <Briefcase className="w-4 h-4 text-ocean-500" />
                          <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wider">Professional</h3>
                        </div>
                        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-sm">
                          {(selectedRecord.applicant?.current_job_title || selectedRecord.applicant?.company_name) && (
                            <div className="flex items-start gap-3">
                              <div className="w-8 h-8 rounded-lg bg-gray-50 border border-gray-100 flex items-center justify-center flex-shrink-0">
                                <Briefcase className="w-4 h-4 text-gray-500" />
                              </div>
                              <div>
                                <p className="font-medium text-gray-800">{selectedRecord.applicant?.current_job_title || '—'}</p>
                                {selectedRecord.applicant?.company_name && (
                                  <p className="text-gray-500">{selectedRecord.applicant.company_name}</p>
                                )}
                              </div>
                            </div>
                          )}
                          {selectedRecord.applicant?.location && (
                            <div className="flex items-start gap-3">
                              <div className="w-8 h-8 rounded-lg bg-gray-50 border border-gray-100 flex items-center justify-center flex-shrink-0">
                                <MapPin className="w-4 h-4 text-gray-500" />
                              </div>
                              <p className="text-gray-700 mt-1.5">{selectedRecord.applicant.location}</p>
                            </div>
                          )}
                          {selectedRecord.applicant?.graduation_year && (
                            <div className="flex items-start gap-3">
                              <div className="w-8 h-8 rounded-lg bg-gray-50 border border-gray-100 flex items-center justify-center flex-shrink-0">
                                <Award className="w-4 h-4 text-gray-500" />
                              </div>
                              <div>
                                <p className="text-gray-700 mt-1.5">Class of {selectedRecord.applicant.graduation_year}</p>
                                {selectedRecord.applicant?.degree_code && (
                                  <p className="text-gray-500">{selectedRecord.applicant.degree_code}</p>
                                )}
                              </div>
                            </div>
                          )}
                        </div>
                      </div>
                    )}

                    {/* Mentoring Statement */}
                    {selectedRecord.mentoring_statement && (
                      <div className="p-5 sm:p-6 border-b border-gray-50">
                        <div className="flex items-center gap-2 mb-3">
                          <FileCheck className="w-4 h-4 text-ocean-500" />
                          <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wider">Mentoring Statement</h3>
                        </div>
                        <div className="bg-ocean-50/40 rounded-xl border border-ocean-100/60 p-4 sm:p-5">
                          <p className="text-sm text-gray-700 italic leading-relaxed">
                            &ldquo;{selectedRecord.mentoring_statement}&rdquo;
                          </p>
                        </div>
                      </div>
                    )}

                    {/* Expertise */}
                    {Array.isArray(selectedRecord.expertise) && selectedRecord.expertise.length > 0 && (
                      <div className="p-5 sm:p-6 border-b border-gray-50">
                        <div className="flex items-center gap-2 mb-3">
                          <Star className="w-4 h-4 text-ocean-500" />
                          <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wider">Expertise</h3>
                        </div>
                        <div className="flex flex-wrap gap-2">
                          {selectedRecord.expertise.map((tag, i) => (
                            <span key={i} className="inline-flex items-center rounded-full bg-ocean-50 border border-ocean-100 px-3 py-1 text-xs font-medium text-ocean-700">
                              <Star className="w-3 h-3 mr-1" />
                              {tag}
                            </span>
                          ))}
                        </div>
                      </div>
                    )}

                    {/* Capacity */}
                    {(selectedRecord.mentoring_experience_years !== null ||
                      selectedRecord.max_mentees !== null ||
                      selectedRecord.mentoring_capacity_hours_per_month !== null) && (
                      <div className="p-5 sm:p-6 border-b border-gray-50">
                        <div className="flex items-center gap-2 mb-3">
                          <Users className="w-4 h-4 text-ocean-500" />
                          <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wider">Capacity</h3>
                        </div>
                        <div className={'grid gap-3 ' + (() => {
                          const count = [
                            selectedRecord.mentoring_experience_years !== null,
                            selectedRecord.max_mentees !== null,
                            selectedRecord.mentoring_capacity_hours_per_month !== null,
                          ].filter(Boolean).length;
                          if (count === 1) return 'grid-cols-1 sm:grid-cols-1';
                          if (count === 2) return 'grid-cols-2 sm:grid-cols-2';
                          return 'grid-cols-3 sm:grid-cols-3';
                        })()}>
                          {selectedRecord.mentoring_experience_years !== null && (
                            <div className="bg-gray-50 rounded-xl border border-gray-100 p-4 text-center">
                              <BookOpen className="w-5 h-5 text-ocean-600 mx-auto mb-1.5" />
                              <p className="text-xl font-bold text-gray-800">{selectedRecord.mentoring_experience_years}</p>
                              <p className="text-[11px] text-gray-500 font-medium uppercase tracking-wide mt-0.5">Years</p>
                            </div>
                          )}
                          {selectedRecord.max_mentees !== null && (
                            <div className="bg-gray-50 rounded-xl border border-gray-100 p-4 text-center">
                              <Users className="w-5 h-5 text-ocean-600 mx-auto mb-1.5" />
                              <p className="text-xl font-bold text-gray-800">{selectedRecord.max_mentees}</p>
                              <p className="text-[11px] text-gray-500 font-medium uppercase tracking-wide mt-0.5">Max mentees</p>
                            </div>
                          )}
                          {selectedRecord.mentoring_capacity_hours_per_month !== null && (
                            <div className="bg-gray-50 rounded-xl border border-gray-100 p-4 text-center">
                              <Timer className="w-5 h-5 text-ocean-600 mx-auto mb-1.5" />
                              <p className="text-xl font-bold text-gray-800">{selectedRecord.mentoring_capacity_hours_per_month}</p>
                              <p className="text-[11px] text-gray-500 font-medium uppercase tracking-wide mt-0.5">Hrs/mo</p>
                            </div>
                          )}
                        </div>
                      </div>
                    )}

                    {/* Experience description */}
                    {selectedRecord.mentoring_experience_description && (
                      <div className="p-5 sm:p-6 border-b border-gray-50">
                        <div className="flex items-center gap-2 mb-3">
                          <BookOpen className="w-4 h-4 text-ocean-500" />
                          <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wider">Experience</h3>
                        </div>
                        <p className="text-sm text-gray-700 leading-relaxed">{selectedRecord.mentoring_experience_description}</p>
                      </div>
                    )}

                    {/* Bottom Actions */}
                    <div className="p-5 sm:p-6 bg-gray-50/40">
                      <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-3">
                        <div className="flex-1 hidden sm:block">
                          <p className="text-xs text-gray-500">
                            Review complete? Confirm your decision.
                          </p>
                        </div>
                        <ActionBar
                          canApprove={canApprove}
                          mutatingId={mutatingId}
                          applicantId={selectedRecord.applicant?.id}
                          applicantName={getApplicantDisplayName(selectedRecord.applicant)}
                          onApprove={() => openConfirm('approve', selectedRecord.applicant?.id, getApplicantDisplayName(selectedRecord.applicant))}
                          onReject={() => openConfirm('reject', selectedRecord.applicant?.id, getApplicantDisplayName(selectedRecord.applicant))}
                          position="footer"
                        />
                      </div>
                      {!canApprove && (
                        <p className="mt-3 text-xs text-gray-500 text-center">
                          Admin privileges required to approve or reject mentors.
                        </p>
                      )}
                    </div>
                  </div>
                </div>
              </div>
            )}
          </div>
        )}

        {/* Confirmation Modals */}
        <ConfirmModal
          open={!!confirmModal && confirmModal?.type === 'approve'}
          title={activeTab === 'mentees' ? 'Approve mentee application?' : 'Approve mentor application?'}
          description={confirmModal?.userName
            ? (activeTab === 'mentees'
              ? 'Approve ' + confirmModal.userName + ' as a mentee. They will be able to browse mentors and send mentorship requests.'
              : 'Approve ' + confirmModal.userName + ' as a mentor. They will be visible to mentees immediately.')
            : ''}
          confirmLabel="Approve"
          confirmColor="green"
          onConfirm={() => handleDecision(confirmModal?.userId, 'approved')}
          onCancel={() => setConfirmModal(null)}
          isLoading={mutatingId !== null}
        />
        <RejectionReasonModal
          open={!!confirmModal && confirmModal?.type === 'reject'}
          userName={confirmModal?.userName}
          onConfirm={(reason) => handleDecision(confirmModal?.userId, 'rejected', reason)}
          onCancel={() => setConfirmModal(null)}
          isLoading={mutatingId !== null}
        />
        <RejectionReasonModal
          open={bulkRejectOpen}
          userName={selectedIds.size + ' mentor application' + (selectedIds.size !== 1 ? 's' : '')}
          title="Bulk reject mentor applications"
          onConfirm={handleBulkReject}
          onCancel={() => setBulkRejectOpen(false)}
          isLoading={mutatingId !== null}
        />
      </div>
    </div>
  );
};

Avatar.propTypes = {
  src: PropTypes.string,
  alt: PropTypes.string,
  size: PropTypes.number,
};

CheckItem.propTypes = {
  label: PropTypes.string.isRequired,
  ok: PropTypes.bool,
  detail: PropTypes.string,
};

ActionBar.propTypes = {
  canApprove: PropTypes.bool,
  mutatingId: PropTypes.string,
  applicantId: PropTypes.string,
  applicantName: PropTypes.string,
  onApprove: PropTypes.func.isRequired,
  onReject: PropTypes.func.isRequired,
  position: PropTypes.oneOf(['header', 'footer']),
};

ConfirmModal.propTypes = {
  open: PropTypes.bool.isRequired,
  title: PropTypes.string.isRequired,
  description: PropTypes.string,
  confirmLabel: PropTypes.string.isRequired,
  confirmColor: PropTypes.oneOf(['green', 'red']).isRequired,
  onConfirm: PropTypes.func.isRequired,
  onCancel: PropTypes.func.isRequired,
  isLoading: PropTypes.bool,
};

RejectionReasonModal.propTypes = {
  open: PropTypes.bool.isRequired,
  userName: PropTypes.string,
  onConfirm: PropTypes.func.isRequired,
  onCancel: PropTypes.func.isRequired,
  isLoading: PropTypes.bool,
  title: PropTypes.string,
};

AdminMentorApprovals.propTypes = {};

export default AdminMentorApprovals;
