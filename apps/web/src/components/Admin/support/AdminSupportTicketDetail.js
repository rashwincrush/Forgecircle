import React, { useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { usePermissions } from '../../../hooks/usePermissions';
import {
  useAdminSupportTicketDetail,
  useAdminUpdateTicketStatus,
  useAdminAssignTicket,
  useAdminAddTicketMessage,
} from '../../../hooks/useSupportAdmin';
import { uploadSupportAttachment, validateSupportAttachment } from '../../../api/supportAttachments';
import { notifyTicketCreatorReply, notifyTicketCreatorStatusChange } from '../../../api/support';
import useSignedImage from '../../../hooks/useSignedImage';
import { escapeHtml } from '../../../utils/escapeHtml';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';

dayjs.extend(relativeTime);

const STATUS_LABELS = {
  open: 'Open',
  in_progress: 'In Progress',
  waiting_user: 'Waiting on User',
  resolved: 'Resolved',
  closed: 'Closed',
  spam: 'Spam',
};

const STATUS_COLORS = {
  open: 'bg-slate-100 text-slate-800',
  in_progress: 'bg-blue-100 text-blue-800',
  waiting_user: 'bg-slate-100 text-slate-800',
  resolved: 'bg-green-100 text-green-800',
  closed: 'bg-gray-100 text-gray-700',
  spam: 'bg-red-100 text-red-800',
};

const SEVERITY_LABELS = {
  low: 'Low',
  medium: 'Medium',
  high: 'High',
  critical: 'Critical',
};

const SEVERITY_COLORS = {
  low: 'bg-gray-100 text-gray-700',
  medium: 'bg-slate-50 text-slate-700',
  high: 'bg-slate-50 text-slate-700',
  critical: 'bg-red-50 text-red-700',
};

const TICKET_TYPE_LABELS = {
  bug: 'Bug Report',
  feature: 'Feature Request',
  improvement: 'Improvement',
  question: 'Question',
  access_issue: 'Access Issue',
  payment_issue: 'Payment Issue',
  data_issue: 'Data Issue',
  other: 'Other',
};

const ALLOWED_STATUSES = [
  { key: 'open', label: 'Open' },
  { key: 'in_progress', label: 'In Progress' },
  { key: 'waiting_user', label: 'Waiting on User' },
  { key: 'resolved', label: 'Resolved' },
  { key: 'closed', label: 'Closed' },
  { key: 'spam', label: 'Spam' },
];

const SENDER_ROLE_COLORS = {
  user: 'bg-indigo-50 text-indigo-800 border-indigo-200',
  admin: 'bg-purple-50 text-purple-800 border-purple-200',
  system: 'bg-slate-50 text-slate-800 border-slate-200',
};

function MessageAttachment({ path }) {
  const signedUrl = useSignedImage('support_attachments', path, 300);
  const isImage = /\.(png|jpe?g|webp|gif)$/i.test(path || '');
  const label = path?.split('/').pop() || 'Attachment';

  if (isImage && signedUrl) {
    return (
      <a
        href={signedUrl}
        target="_blank"
        rel="noopener noreferrer"
        className="block mt-1.5 rounded-md border border-gray-200 bg-white overflow-hidden max-w-[200px] hover:opacity-90 transition"
      >
        <img src={signedUrl} alt={label} className="w-full h-auto object-cover" loading="lazy" />
      </a>
    );
  }

  return (
    <a
      href={signedUrl || '#'}
      target="_blank"
      rel="noopener noreferrer"
      className="inline-flex items-center gap-1 mt-1.5 text-xs text-indigo-600 hover:text-indigo-800"
    >
      <span>📎</span>
      <span className="truncate max-w-[200px]">{label}</span>
    </a>
  );
}

export default function AdminSupportTicketDetail() {
  const { ticketId } = useParams();
  const navigate = useNavigate();
  const { hasPermission } = usePermissions();
  const { data, isLoading, error, refetch } = useAdminSupportTicketDetail(ticketId);

  const { mutateAsync: updateStatus, isPending: isUpdatingStatus } = useAdminUpdateTicketStatus();
  const { mutateAsync: assignTicket, isPending: isAssigning } = useAdminAssignTicket();
  const { mutateAsync: addMessage, isPending: isSendingMsg } = useAdminAddTicketMessage();

  const [newStatus, setNewStatus] = useState('');
  const [statusReason, setStatusReason] = useState('');
  const [statusError, setStatusError] = useState('');
  const [statusSuccess, setStatusSuccess] = useState('');

  const [assignedTo, setAssignedTo] = useState('');
  const [assignError, setAssignError] = useState('');
  const [assignSuccess, setAssignSuccess] = useState('');

  const [replyBody, setReplyBody] = useState('');
  const [replyAttachment, setReplyAttachment] = useState(null);
  const [replyError, setReplyError] = useState('');
  const [replySuccess, setReplySuccess] = useState('');

  const [noteBody, setNoteBody] = useState('');
  const [noteAttachment, setNoteAttachment] = useState(null);
  const [noteError, setNoteError] = useState('');
  const [noteSuccess, setNoteSuccess] = useState('');

  const [showDiagnostics, setShowDiagnostics] = useState(false);

  // Defense-in-depth: verify platform.support.access permission at component level
  // (placed after all hooks to satisfy React rules-of-hooks)
  if (hasPermission && !hasPermission('platform.support.access')) {
    return (
      <div className="p-8 text-center text-gray-500">
        You do not have permission to access support tickets.
      </div>
    );
  }

  const resetStatusForm = () => {
    setStatusError('');
    setStatusSuccess('');
  };

  const resetAssignForm = () => {
    setAssignError('');
    setAssignSuccess('');
  };

  const resetReplyForm = () => {
    setReplyBody('');
    setReplyAttachment(null);
    setReplyError('');
    setReplySuccess('');
  };

  const resetNoteForm = () => {
    setNoteBody('');
    setNoteAttachment(null);
    setNoteError('');
    setNoteSuccess('');
  };

  const handleStatusChange = async (e) => {
    e.preventDefault();
    resetStatusForm();
    if (!newStatus) {
      setStatusError('Please select a status.');
      return;
    }
    const requiresReason = ['resolved', 'closed', 'spam'].includes(newStatus);
    if (requiresReason && !statusReason.trim()) {
      setStatusError('A reason is required for this status change.');
      return;
    }
    try {
      await updateStatus({ ticketId, newStatus, reason: statusReason || null });
      setStatusSuccess(`Status updated to ${STATUS_LABELS[newStatus] || newStatus}.`);
      setNewStatus('');
      setStatusReason('');
      // P2 fix: Notify ticket creator of status change (fire-and-forget)
      if (ticket?.user_id) {
        notifyTicketCreatorStatusChange({
          recipientId: ticket.user_id,
          ticketId,
          ticketSubject: ticket?.subject || 'Support Ticket',
          newStatus,
        }).catch(() => { /* non-critical */ });
      }
    } catch (err) {
      setStatusError(err?.message || 'Failed to update status.');
    }
  };

  const handleAssign = async (e) => {
    e.preventDefault();
    resetAssignForm();
    const trimmed = assignedTo.trim();
    // Allow empty to unassign
    try {
      await assignTicket({ ticketId, assignedTo: trimmed || null });
      setAssignSuccess(trimmed ? 'Ticket assigned.' : 'Assignment cleared.');
      setAssignedTo('');
    } catch (err) {
      setAssignError(err?.message || 'Failed to assign ticket.');
    }
  };

  const handleReply = async (e) => {
    e.preventDefault();
    resetReplyForm();
    const trimmed = replyBody.trim();
    if (!trimmed) {
      setReplyError('Please enter a reply message.');
      return;
    }

    let attachmentPaths = [];
    if (replyAttachment) {
      const v = validateSupportAttachment(replyAttachment);
      if (!v.valid) {
        setReplyError(v.error);
        return;
      }
      const { path, error: upErr } = await uploadSupportAttachment({ ticketId, tenantId: ticket?.tenant_id, file: replyAttachment });
      if (upErr) {
        setReplyError(upErr);
        return;
      }
      attachmentPaths = [path];
    }

    try {
      await addMessage({ ticketId, body: trimmed, isInternal: false, attachmentPaths });
      setReplySuccess('Public reply sent.');
      setReplyBody('');
      setReplyAttachment(null);
      // P2 fix: Notify ticket creator of admin reply (fire-and-forget)
      if (ticket?.user_id) {
        notifyTicketCreatorReply({
          recipientId: ticket.user_id,
          ticketId,
          ticketSubject: ticket?.subject || 'Support Ticket',
        }).catch(() => { /* non-critical */ });
      }
    } catch (err) {
      setReplyError(err?.message || 'Failed to send reply.');
    }
  };

  const handleNote = async (e) => {
    e.preventDefault();
    resetNoteForm();
    const trimmed = noteBody.trim();
    if (!trimmed) {
      setNoteError('Please enter a note.');
      return;
    }

    let attachmentPaths = [];
    if (noteAttachment) {
      const v = validateSupportAttachment(noteAttachment);
      if (!v.valid) {
        setNoteError(v.error);
        return;
      }
      const { path, error: upErr } = await uploadSupportAttachment({ ticketId, tenantId: ticket?.tenant_id, file: noteAttachment });
      if (upErr) {
        setNoteError(upErr);
        return;
      }
      attachmentPaths = [path];
    }

    try {
      await addMessage({ ticketId, body: trimmed, isInternal: true, attachmentPaths });
      setNoteSuccess('Internal note added.');
      setNoteBody('');
      setNoteAttachment(null);
    } catch (err) {
      setNoteError(err?.message || 'Failed to add note.');
    }
  };

  if (isLoading) {
    return (
      <div className="max-w-4xl mx-auto p-4 sm:p-6 space-y-4 animate-pulse">
        <div className="h-4 bg-gray-200 rounded w-1/4" />
        <div className="h-6 bg-gray-200 rounded w-1/2" />
        <div className="h-32 bg-gray-200 rounded" />
      </div>
    );
  }

  if (error) {
    return (
      <div className="max-w-4xl mx-auto p-4 sm:p-6 space-y-3">
        <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
          Could not load bug report details. Please try again.
        </div>
        <button
          type="button"
          onClick={() => refetch()}
          className="text-sm text-indigo-600 hover:text-indigo-800 font-medium"
        >
          Retry
        </button>
      </div>
    );
  }

  if (!data || !data.ticket) {
    return (
      <div className="max-w-4xl mx-auto p-4 sm:p-6 text-sm text-gray-500 text-center">
        Bug report not found.
      </div>
    );
  }

  const ticket = data.ticket;
  const messages = data.messages || [];
  const history = data.history || [];

  return (
    <div className="max-w-4xl mx-auto p-4 sm:p-6 space-y-4">
      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={() => navigate('/support/tickets')}
          className="text-sm text-indigo-600 hover:text-indigo-800 focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded px-1"
        >
          ← Back to tracker
        </button>
      </div>

      {/* Ticket metadata */}
      <div className="rounded-lg border border-gray-200 bg-white p-4 space-y-3">
        <div className="flex items-center justify-between flex-wrap gap-2">
          <div className="flex items-center gap-2 flex-wrap">
            <span className="text-xs font-medium text-gray-500">{ticket.ticket_number}</span>
            <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${STATUS_COLORS[ticket.status] || 'bg-gray-100 text-gray-700'}`}>
              {STATUS_LABELS[ticket.status] || ticket.status}
            </span>
            <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${SEVERITY_COLORS[ticket.severity] || 'bg-gray-100 text-gray-700'}`}>
              {SEVERITY_LABELS[ticket.severity] || ticket.severity}
            </span>
          </div>
        </div>

        <h2 className="text-base font-semibold text-gray-900">{escapeHtml(ticket.subject)}</h2>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-x-4 gap-y-1 text-xs text-gray-500">
          <span>Category: <span className="font-medium text-gray-700">{TICKET_TYPE_LABELS[ticket.ticket_type] || ticket.ticket_type}</span></span>
          <span>Module: <span className="font-medium text-gray-700">{escapeHtml(ticket.module) || '-'}</span></span>
          <span>Page: <span className="font-medium text-gray-700">{escapeHtml(ticket.page) || '/'}</span></span>
          <span>Role at creation: <span className="font-medium text-gray-700">{escapeHtml(ticket.role_at_creation) || '-'}</span></span>
          <span>User ID: <span className="font-medium text-gray-700">{ticket.user_id}</span></span>
          <span>Created: <span className="font-medium text-gray-700">{dayjs(ticket.created_at).format('YYYY-MM-DD HH:mm')}</span></span>
          <span>Updated: <span className="font-medium text-gray-700">{dayjs(ticket.updated_at).format('YYYY-MM-DD HH:mm')}</span></span>
          {ticket.assigned_to && (
            <span>Assigned to: <span className="font-medium text-gray-700">{ticket.assigned_to}</span></span>
          )}
        </div>

        <div className="text-sm text-gray-800 bg-gray-50 rounded-md p-3 border border-gray-100">
          {escapeHtml(ticket.description)}
        </div>

        {ticket.diagnostics && Object.keys(ticket.diagnostics).length > 0 && (
          <div className="rounded-md border border-gray-200 bg-white">
            <button
              type="button"
              onClick={() => setShowDiagnostics((v) => !v)}
              className="w-full text-left px-3 py-2 text-xs font-medium text-gray-600 hover:bg-gray-50 flex items-center justify-between"
            >
              <span>Browser Diagnostics</span>
              <span>{showDiagnostics ? '▲' : '▼'}</span>
            </button>
            {showDiagnostics && (
              <div className="px-3 py-2 border-t border-gray-100">
                <pre className="text-[11px] text-gray-600 overflow-x-auto whitespace-pre-wrap">
                  {JSON.stringify(ticket.diagnostics, null, 2)}
                </pre>
              </div>
            )}
          </div>
        )}
      </div>

      {/* Admin actions panel */}
      <div className="rounded-lg border border-gray-200 bg-white p-4 space-y-4">
        <h3 className="text-sm font-semibold text-gray-900">Admin Actions</h3>

        {/* Status change */}
        <form onSubmit={handleStatusChange} className="space-y-2">
          {statusSuccess && (
            <div role="status" className="rounded-md bg-green-50 border border-green-200 px-3 py-2 text-xs text-green-800">{statusSuccess}</div>
          )}
          {statusError && (
            <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-3 py-2 text-xs text-red-700">{statusError}</div>
          )}
          <div className="flex flex-wrap gap-2 items-end">
            <div>
              <label htmlFor="admin-status" className="block text-xs font-medium text-gray-700 mb-1">Change Status</label>
              <select
                id="admin-status"
                value={newStatus}
                onChange={(e) => setNewStatus(e.target.value)}
                className="rounded-md border-gray-300 text-sm focus:border-indigo-500 focus:ring-indigo-500"
              >
                <option value="">Select status…</option>
                {ALLOWED_STATUSES.map((s) => (
                  <option key={s.key} value={s.key}>{s.label}</option>
                ))}
              </select>
            </div>
            <div className="flex-1 min-w-[200px]">
              <label htmlFor="status-reason" className="block text-xs font-medium text-gray-700 mb-1">Reason {['resolved','closed','spam'].includes(newStatus) && <span className="text-red-500">*</span>}</label>
              <input
                id="status-reason"
                type="text"
                value={statusReason}
                onChange={(e) => setStatusReason(e.target.value)}
                placeholder="Reason for status change"
                className="block w-full rounded-md border-gray-300 text-sm focus:border-indigo-500 focus:ring-indigo-500"
                maxLength={500}
              />
            </div>
            <button
              type="submit"
              disabled={isUpdatingStatus}
              className="rounded-md border border-transparent bg-indigo-600 px-3 py-1.5 text-xs font-medium text-white shadow-sm hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 disabled:opacity-60"
            >
              {isUpdatingStatus ? 'Updating…' : 'Update Status'}
            </button>
          </div>
        </form>

        {/* Assignment */}
        <form onSubmit={handleAssign} className="space-y-2">
          {assignSuccess && (
            <div role="status" className="rounded-md bg-green-50 border border-green-200 px-3 py-2 text-xs text-green-800">{assignSuccess}</div>
          )}
          {assignError && (
            <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-3 py-2 text-xs text-red-700">{assignError}</div>
          )}
          <div className="flex flex-wrap gap-2 items-end">
            <div className="flex-1 min-w-[200px]">
              <label htmlFor="assigned-to" className="block text-xs font-medium text-gray-700 mb-1">Assign to (Admin UUID)</label>
              <input
                id="assigned-to"
                type="text"
                value={assignedTo}
                onChange={(e) => setAssignedTo(e.target.value)}
                placeholder="Paste admin profile UUID"
                className="block w-full rounded-md border-gray-300 text-sm focus:border-indigo-500 focus:ring-indigo-500"
              />
            </div>
            <button
              type="submit"
              disabled={isAssigning}
              className="rounded-md border border-transparent bg-gray-700 px-3 py-1.5 text-xs font-medium text-white shadow-sm hover:bg-gray-800 focus:outline-none focus:ring-2 focus:ring-gray-500 disabled:opacity-60"
            >
              {isAssigning ? 'Assigning…' : 'Assign'}
            </button>
          </div>
        </form>

        {/* Public reply */}
        <form onSubmit={handleReply} className="space-y-2 pt-2 border-t border-gray-100">
          <label htmlFor="admin-reply" className="block text-xs font-semibold text-indigo-700">Public Reply (user will be notified)</label>
          {replySuccess && (
            <div role="status" className="rounded-md bg-green-50 border border-green-200 px-3 py-2 text-xs text-green-800">{replySuccess}</div>
          )}
          {replyError && (
            <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-3 py-2 text-xs text-red-700">{replyError}</div>
          )}
          <textarea
            id="admin-reply"
            value={replyBody}
            onChange={(e) => setReplyBody(e.target.value)}
            placeholder="Write a public reply to the user…"
            rows={3}
            className="block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 text-sm"
            maxLength={5000}
            disabled={isSendingMsg}
          />
          <div className="flex items-center gap-3">
            <label className="inline-flex items-center gap-1 text-xs text-gray-600 cursor-pointer">
              <input
                type="file"
                accept="image/png,image/jpeg,image/webp,image/gif,application/pdf"
                onChange={(e) => setReplyAttachment(e.target.files?.[0] || null)}
                className="hidden"
                disabled={isSendingMsg}
              />
              <span className="rounded-md border border-gray-300 px-2 py-1 bg-white hover:bg-gray-50 transition">
                {replyAttachment ? `📎 ${replyAttachment.name.slice(0, 20)}…` : 'Attach file'}
              </span>
            </label>
            {replyAttachment && (
              <button type="button" onClick={() => setReplyAttachment(null)} className="text-xs text-red-500 hover:text-red-700">Remove</button>
            )}
          </div>
          <button
            type="submit"
            disabled={isSendingMsg}
            className="rounded-md border border-transparent bg-indigo-600 px-3 py-1.5 text-xs font-medium text-white shadow-sm hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 disabled:opacity-60"
          >
            {isSendingMsg ? 'Sending…' : 'Send Public Reply'}
          </button>
        </form>

        {/* Internal note */}
        <form onSubmit={handleNote} className="space-y-2 pt-2 border-t border-gray-100">
          <label htmlFor="admin-note" className="block text-xs font-semibold text-purple-700">Internal Note (admin-only, user not notified)</label>
          {noteSuccess && (
            <div role="status" className="rounded-md bg-green-50 border border-green-200 px-3 py-2 text-xs text-green-800">{noteSuccess}</div>
          )}
          {noteError && (
            <div role="alert" className="rounded-md bg-red-50 border border-red-200 px-3 py-2 text-xs text-red-700">{noteError}</div>
          )}
          <textarea
            id="admin-note"
            value={noteBody}
            onChange={(e) => setNoteBody(e.target.value)}
            placeholder="Write an internal note…"
            rows={3}
            className="block w-full rounded-md border-gray-300 shadow-sm focus:border-purple-500 focus:ring-purple-500 text-sm"
            maxLength={5000}
            disabled={isSendingMsg}
          />
          <div className="flex items-center gap-3">
            <label className="inline-flex items-center gap-1 text-xs text-gray-600 cursor-pointer">
              <input
                type="file"
                accept="image/png,image/jpeg,image/webp,image/gif,application/pdf"
                onChange={(e) => setNoteAttachment(e.target.files?.[0] || null)}
                className="hidden"
                disabled={isSendingMsg}
              />
              <span className="rounded-md border border-gray-300 px-2 py-1 bg-white hover:bg-gray-50 transition">
                {noteAttachment ? `📎 ${noteAttachment.name.slice(0, 20)}…` : 'Attach file'}
              </span>
            </label>
            {noteAttachment && (
              <button type="button" onClick={() => setNoteAttachment(null)} className="text-xs text-red-500 hover:text-red-700">Remove</button>
            )}
          </div>
          <button
            type="submit"
            disabled={isSendingMsg}
            className="rounded-md border border-transparent bg-purple-600 px-3 py-1.5 text-xs font-medium text-white shadow-sm hover:bg-purple-700 focus:outline-none focus:ring-2 focus:ring-purple-500 disabled:opacity-60"
          >
            {isSendingMsg ? 'Adding…' : 'Add Internal Note'}
          </button>
        </form>
      </div>

      {/* Messages */}
      {messages.length > 0 && (
        <div className="space-y-3">
          <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wide">Messages</h3>
          <div className="space-y-2">
            {messages.map((msg) => (
              <div
                key={msg.id}
                className={`rounded-md border p-3 text-sm ${SENDER_ROLE_COLORS[msg.sender_role] || 'bg-white border-gray-200'} ${msg.is_internal ? 'border-l-4 border-l-purple-400' : ''}`}
              >
                <div className="flex items-center justify-between mb-1">
                  <div className="flex items-center gap-1.5">
                    <span className="text-xs font-semibold capitalize">{msg.sender_role}</span>
                    {msg.is_internal && (
                      <span className="inline-flex items-center rounded bg-purple-100 px-1.5 py-0.5 text-[10px] font-medium text-purple-700">Internal</span>
                    )}
                  </div>
                  <span className="text-xs text-gray-500" title={dayjs(msg.created_at).format()}>{dayjs(msg.created_at).fromNow()}</span>
                </div>
                <p className="whitespace-pre-wrap text-gray-900">{escapeHtml(msg.body)}</p>
                {(msg.attachment_paths || []).length > 0 && (
                  <div className="mt-1 space-y-1">
                    {msg.attachment_paths.map((p, idx) => (
                      <MessageAttachment key={idx} path={p} />
                    ))}
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Status history */}
      {history.length > 0 && (
        <div className="space-y-3">
          <h3 className="text-xs font-semibold text-gray-500 uppercase tracking-wide">Status History</h3>
          <div className="space-y-1.5">
            {history.map((h) => (
              <div key={h.id} className="flex items-center justify-between text-xs rounded-md bg-gray-50 border border-gray-100 px-3 py-2">
                <span className="text-gray-700">
                  {h.old_status ? (
                    <>
                      <span className="font-medium">{STATUS_LABELS[h.old_status] || h.old_status}</span>
                      {' → '}
                      <span className="font-medium">{STATUS_LABELS[h.new_status] || h.new_status}</span>
                    </>
                  ) : (
                    <span className="font-medium">{STATUS_LABELS[h.new_status] || h.new_status}</span>
                  )}
                  {h.reason && <span className="text-gray-500 ml-1">— {escapeHtml(h.reason)}</span>}
                </span>
                <span className="text-gray-400" title={dayjs(h.created_at).format()}>{dayjs(h.created_at).fromNow()}</span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
