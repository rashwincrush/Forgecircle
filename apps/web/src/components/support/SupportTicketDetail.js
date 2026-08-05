import React, { useState, useEffect, useRef, useCallback } from 'react';
import PropTypes from 'prop-types';
import { useSupportTicketDetail, useAddSupportTicketMessage } from '../../hooks/useSupportTickets';
import { uploadSupportAttachment, validateSupportAttachment, deleteSupportAttachment } from '../../api/supportAttachments';
import useSignedImage from '../../hooks/useSignedImage';
import logger from '../../utils/logger';
import dayjs from 'dayjs';
import relativeTime from 'dayjs/plugin/relativeTime';

dayjs.extend(relativeTime);

const STATUS_LABELS = {
  open: 'Open',
  in_progress: 'In Progress',
  waiting_user: 'Waiting on You',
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

const SENDER_ROLE_COLORS = {
  user: 'bg-indigo-50 text-indigo-800 border-indigo-200',
  admin: 'bg-gray-100 text-gray-800 border-gray-200',
  system: 'bg-slate-50 text-slate-800 border-slate-200',
};

function AttachmentItem({ path, label, onDelete }) {
  const signedUrl = useSignedImage('support_attachments', path, 300);
  const isImage = /\.(png|jpe?g|webp|gif)$/i.test(path || '');
  const [deleting, setDeleting] = useState(false);

  const handleDelete = async (e) => {
    e.preventDefault();
    e.stopPropagation();
    if (!window.confirm('Delete this attachment? This cannot be undone.')) return;
    setDeleting(true);
    try {
      const ok = await deleteSupportAttachment(path);
      if (ok) {
        if (onDelete) onDelete(path);
      } else {
        alert('Failed to delete attachment. Please try again.');
      }
    } catch (err) {
      logger.error('Attachment delete error:', err);
      alert('Failed to delete attachment.');
    } finally {
      setDeleting(false);
    }
  };

  const deleteButton = onDelete ? (
    <button
      onClick={handleDelete}
      disabled={deleting}
      aria-label="Delete attachment"
      className="inline-flex items-center justify-center w-6 h-6 text-red-500 hover:text-red-700 hover:bg-red-50 rounded transition disabled:opacity-50"
      title="Delete attachment"
    >
      {deleting ? '⏳' : '🗑'}
    </button>
  ) : null;

  if (isImage && signedUrl) {
    return (
      <div className="mt-1.5 relative inline-block">
        <a
          href={signedUrl}
          target="_blank"
          rel="noopener noreferrer"
          className="block rounded-md border border-gray-200 bg-white overflow-hidden max-w-[200px] hover:opacity-90 transition"
        >
          <img
            src={signedUrl}
            alt={label || 'Attachment'}
            className="w-full h-auto object-cover"
            loading="lazy"
          />
        </a>
        {deleteButton && (
          <div className="absolute top-1 right-1 bg-white rounded shadow-sm">{deleteButton}</div>
        )}
      </div>
    );
  }

  return (
    <div className="inline-flex items-center gap-2 mt-1.5">
      <a
        href={signedUrl || '#'}
        target="_blank"
        rel="noopener noreferrer"
        className="inline-flex items-center gap-1 text-xs text-indigo-600 hover:text-indigo-800"
      >
        <span>📎</span>
        <span className="truncate max-w-[200px]">{label || path?.split('/').pop() || 'Attachment'}</span>
      </a>
      {deleteButton}
    </div>
  );
}

export default function SupportTicketDetail({ ticketId, onBack }) {
  const { data, isLoading, error, refetch } = useSupportTicketDetail(ticketId);
  const { mutateAsync: addMessage, isPending: isSending } = useAddSupportTicketMessage();
  const [replyText, setReplyText] = useState('');
  const [replyError, setReplyError] = useState('');
  const [replySuccess, setReplySuccess] = useState('');
  const [attachmentFile, setAttachmentFile] = useState(null);
  const [attachmentError, setAttachmentError] = useState('');
  const replyRef = useRef(null);
  const panelRef = useRef(null);

  useEffect(() => {
    const timer = setTimeout(() => {
      const el = panelRef.current?.querySelector('button, input, textarea');
      if (el) el.focus();
    }, 10);
    return () => clearTimeout(timer);
  }, []);

  useEffect(() => {
    const handleKey = (e) => {
      if (e.key === 'Escape') onBack?.();
    };
    window.addEventListener('keydown', handleKey);
    return () => window.removeEventListener('keydown', handleKey);
  }, [onBack]);

  const handleFileChange = useCallback((e) => {
    const file = e.target.files?.[0] || null;
    setAttachmentFile(file);
    setAttachmentError('');
    if (file) {
      const v = validateSupportAttachment(file);
      if (!v.valid) setAttachmentError(v.error);
    }
  }, []);

  const handleReply = async (e) => {
    e.preventDefault();
    setReplyError('');
    setReplySuccess('');

    const trimmed = replyText.trim();
    if (!trimmed) {
      setReplyError('Please enter a message before sending.');
      return;
    }
    if (trimmed.length > 5000) {
      setReplyError('Message is too long. Maximum 5000 characters.');
      return;
    }

    let attachmentPaths = [];
    if (attachmentFile && !attachmentError) {
      const { path: uploadPath, error: uploadErr } = await uploadSupportAttachment({
        ticketId,
        tenantId: data?.ticket?.tenant_id,
        file: attachmentFile,
      });
      if (uploadErr) {
        setAttachmentError(uploadErr);
        return;
      }
      attachmentPaths = [uploadPath];
    }

    try {
      await addMessage({
        ticket_id: ticketId,
        body: trimmed,
        attachment_paths: attachmentPaths,
        is_internal: false,
      });
      setReplyText('');
      setAttachmentFile(null);
      setAttachmentError('');
      setReplySuccess('Reply sent successfully.');
      replyRef.current?.focus();
    } catch (err) {
      logger.error('Ticket reply failed:', err);
      setReplyError(err?.message || 'Failed to send reply. Please try again.');
    }
  };

  if (isLoading) {
    return (
      <div className="space-y-4 animate-pulse" role="status" aria-live="polite">
        <div className="h-4 bg-gray-200 rounded w-1/3" />
        <div className="h-6 bg-gray-200 rounded w-3/4" />
        <div className="h-20 bg-gray-200 rounded" />
        <div className="space-y-2">
          <div className="h-12 bg-gray-200 rounded" />
          <div className="h-12 bg-gray-200 rounded" />
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="space-y-3">
        <div role="alert" className="py-4 rounded-md bg-red-50 border border-red-200 px-3 text-sm text-red-700">
          Could not load ticket details. Please try again.
        </div>
        <button
          type="button"
          onClick={() => refetch()}
          className="text-sm text-indigo-600 hover:text-indigo-800 font-medium focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded px-1"
        >
          Retry
        </button>
      </div>
    );
  }

  if (!data || !data.ticket) {
    return (
      <div className="py-6 text-center text-sm text-gray-500">
        Ticket not found.
      </div>
    );
  }

  const ticket = data.ticket;
  const messages = data.messages || [];
  const history = data.history || [];

  return (
    <div ref={panelRef} className="space-y-4 max-h-[65vh] overflow-y-auto pr-1">
      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={onBack}
          className="text-sm text-indigo-600 hover:text-indigo-800 focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded px-1"
        >
          ← Back to tickets
        </button>
      </div>

      <div className="rounded-lg border border-gray-200 bg-white p-3 space-y-2">
        <div className="flex items-center justify-between flex-wrap gap-2">
          <span className="text-xs font-medium text-gray-500">{ticket.ticket_number}</span>
          <div className="flex items-center gap-1.5 flex-wrap">
            <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${STATUS_COLORS[ticket.status] || 'bg-gray-100 text-gray-700'}`}>
              {STATUS_LABELS[ticket.status] || ticket.status}
            </span>
            <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${SEVERITY_COLORS[ticket.severity] || 'bg-gray-100 text-gray-700'}`}>
              {SEVERITY_LABELS[ticket.severity] || ticket.severity}
            </span>
          </div>
        </div>

        <h3 className="text-sm font-semibold text-gray-900">{ticket.subject}</h3>

        <div className="flex flex-wrap gap-x-3 gap-y-1 text-xs text-gray-500">
          <span>Type: <span className="font-medium text-gray-700">{TICKET_TYPE_LABELS[ticket.ticket_type] || ticket.ticket_type}</span></span>
          <span>Module: <span className="font-medium text-gray-700">{ticket.module || 'General'}</span></span>
          <span>Page: <span className="font-medium text-gray-700">{ticket.page || '/'}</span></span>
          <span>Created: <span className="font-medium text-gray-700">{dayjs(ticket.created_at).fromNow()}</span></span>
          {ticket.updated_at !== ticket.created_at && (
            <span>Updated: <span className="font-medium text-gray-700">{dayjs(ticket.updated_at).fromNow()}</span></span>
          )}
        </div>

        <div className="text-sm text-gray-800 bg-gray-50 rounded-md p-3 border border-gray-100">
          {ticket.description}
        </div>
      </div>

      {messages.length > 0 ? (
        <div className="space-y-2">
          <h4 className="text-xs font-semibold text-gray-500 uppercase tracking-wide">Messages</h4>
          <div className="space-y-2" aria-label="Ticket messages">
            {messages.map((msg) => (
              <div
                key={msg.id}
                className={`rounded-md border p-2.5 text-sm ${SENDER_ROLE_COLORS[msg.sender_role] || 'bg-white border-gray-200'}`}
              >
                <div className="flex items-center justify-between mb-1">
                  <span className="text-xs font-semibold capitalize">{msg.sender_role}</span>
                  <span className="text-xs text-gray-500" title={dayjs(msg.created_at).format()}>{dayjs(msg.created_at).fromNow()}</span>
                </div>
                <p className="whitespace-pre-wrap text-gray-900">{msg.body}</p>
                {(msg.attachment_paths || []).length > 0 && (
                  <div className="mt-1 space-y-1">
                    {msg.attachment_paths.map((p, idx) => (
                      <AttachmentItem key={idx} path={p} label={`Attachment ${idx + 1}`} onDelete={() => refetch()} />
                    ))}
                  </div>
                )}
              </div>
            ))}
          </div>
        </div>
      ) : (
        <div className="text-xs text-gray-400 text-center py-2">
          No messages yet.
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Start the conversation by sending a message below.
          </div>
        </div>
      )}

      {history.length > 0 && (
        <div className="space-y-2">
          <h4 className="text-xs font-semibold text-gray-500 uppercase tracking-wide">Status History</h4>
          <div className="space-y-1.5" aria-label="Status history">
            {history.map((h) => (
              <div key={h.id} className="flex items-center justify-between text-xs rounded-md bg-gray-50 border border-gray-100 px-2.5 py-1.5">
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
                </span>
                <span className="text-gray-400" title={dayjs(h.created_at).format()}>{dayjs(h.created_at).fromNow()}</span>
              </div>
            ))}
          </div>
        </div>
      )}

      <form onSubmit={handleReply} className="space-y-2 pt-2 border-t border-gray-100">
        {replySuccess && (
          <div role="status" aria-live="polite" className="rounded-md bg-green-50 border border-green-200 px-3 py-2 text-xs text-green-800">
            {replySuccess}
          </div>
        )}
        {replyError && (
          <div role="alert" aria-live="assertive" className="rounded-md bg-red-50 border border-red-200 px-3 py-2 text-xs text-red-700">
            {replyError}
          </div>
        )}
        {attachmentError && (
          <div role="alert" className="rounded-md bg-slate-50 border border-slate-200 px-3 py-2 text-xs text-slate-800">
            {attachmentError}
          </div>
        )}
        <label htmlFor="ticket-reply" className="block text-xs font-medium text-gray-700">
          Reply
        </label>
        <textarea
          id="ticket-reply"
          ref={replyRef}
          value={replyText}
          onChange={(e) => setReplyText(e.target.value)}
          placeholder="Write your reply…"
          rows={3}
          className="block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 text-sm"
          maxLength={5000}
          disabled={isSending}
        />
        <div className="flex items-center gap-3">
          <label className="inline-flex items-center gap-1 text-xs text-gray-600 cursor-pointer">
            <input
              type="file"
              accept="image/png,image/jpeg,image/webp,image/gif,application/pdf"
              onChange={handleFileChange}
              className="hidden"
              disabled={isSending}
            />
            <span className="rounded-md border border-gray-300 px-2 py-1 bg-white hover:bg-gray-50 transition">
              {attachmentFile ? `📎 ${attachmentFile.name.slice(0, 20)}${attachmentFile.name.length > 20 ? '…' : ''}` : 'Attach file'}
            </span>
          </label>
          {attachmentFile && (
            <button
              type="button"
              onClick={() => { setAttachmentFile(null); setAttachmentError(''); }}
              className="text-xs text-red-500 hover:text-red-700"
            >
              Remove
            </button>
          )}
        </div>
        <div className="flex items-center justify-between">
          <span className="text-xs text-gray-400">{replyText.length}/5000</span>
          <button
            type="submit"
            disabled={isSending || !!attachmentError}
            className="inline-flex items-center rounded-md border border-transparent bg-indigo-600 px-3 py-1.5 text-xs font-medium text-white shadow-sm hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 disabled:opacity-60 disabled:cursor-not-allowed"
          >
            {isSending ? 'Sending…' : 'Send Reply'}
          </button>
        </div>
      </form>
    </div>
  );
}

SupportTicketDetail.propTypes = {
  ticketId: PropTypes.string.isRequired,
  onBack: PropTypes.func,
};
