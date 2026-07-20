import React, { useState, useEffect } from 'react';
import PropTypes from 'prop-types';
import { useAuth } from '../../contexts/AuthContext';
import { useCreateSupportTicket } from '../../hooks/useSupportTickets';
import { getSupportContext } from '../../utils/supportContext';
import { getSafeDiagnostics } from '../../utils/browserDiagnostics';
import logger from '../../utils/logger';

const TICKET_TYPES = [
  { id: 'bug', label: 'Bug Report' },
  { id: 'feature', label: 'Feature Request' },
  { id: 'improvement', label: 'Improvement' },
  { id: 'question', label: 'Question' },
  { id: 'access_issue', label: 'Access Issue' },
  { id: 'payment_issue', label: 'Payment Issue' },
  { id: 'data_issue', label: 'Data Issue' },
  { id: 'other', label: 'Other' },
];

const SEVERITIES = [
  { id: 'low', label: 'Low' },
  { id: 'medium', label: 'Medium' },
  { id: 'high', label: 'High' },
  { id: 'critical', label: 'Critical' },
];

export default function SupportTicketForm({ onSuccess, initialType, initialSubject }) {
  const { user, isApproved } = useAuth();
  const { mutateAsync: createTicket, isPending } = useCreateSupportTicket();
  const ctx = getSupportContext();

  const [ticketType, setTicketType] = useState(initialType || ctx.suggested_type || 'bug');
  const [severity, setSeverity] = useState('medium');
  const [subject, setSubject] = useState(initialSubject || '');
  const [description, setDescription] = useState('');
  const [includeDiagnostics, setIncludeDiagnostics] = useState(true);
  const [error, setError] = useState('');
  const [successMsg, setSuccessMsg] = useState('');
  const [createdTicketNumber, setCreatedTicketNumber] = useState('');

  // Update type when initialType prop changes (e.g., from quick action)
  useEffect(() => {
    if (initialType) setTicketType(initialType);
  }, [initialType]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setSuccessMsg('');
    setCreatedTicketNumber('');

    if (!user) {
      setError('You must be signed in to submit a ticket.');
      return;
    }
    if (!isApproved) {
      setError('Your account must be approved to submit tickets.');
      return;
    }
    if (!subject.trim()) {
      setError('Please enter a short subject.');
      return;
    }
    if (!description.trim()) {
      setError('Please describe the issue.');
      return;
    }

    try {
      const result = await createTicket({
        ticket_type: ticketType,
        subject: subject.trim(),
        description: description.trim(),
        page: ctx.route_path,
        module: ctx.module,
        severity,
        diagnostics: includeDiagnostics ? getSafeDiagnostics() : {},
      });
      setSubject('');
      setDescription('');
      setCreatedTicketNumber(result?.ticket_number || '');
      setSuccessMsg('Ticket submitted successfully!');
      if (onSuccess) onSuccess(result);
    } catch (err) {
      logger.error('Support ticket creation failed:', err);
      const msg = err?.message || '';
      if (msg.toLowerCase().includes('rate_limit') || msg.toLowerCase().includes('max 5 tickets')) {
        setError('You have reached the limit of 5 tickets per hour. Please try again later.');
      } else {
        setError(msg || 'Failed to submit ticket. Please try again.');
      }
    }
  };

  const resetForm = () => {
    setSuccessMsg('');
    setCreatedTicketNumber('');
    setError('');
    setSubject('');
    setDescription('');
    setTicketType(initialType || ctx.suggested_type || 'bug');
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      {successMsg && (
        <div className="rounded-md bg-green-50 border border-green-200 p-3 space-y-1">
          <p role="status" aria-live="polite" className="text-sm text-green-800 font-medium">
            {successMsg}
          </p>
          {createdTicketNumber && (
            <p className="text-xs text-green-700">
              Ticket number: <span className="font-semibold">{createdTicketNumber}</span>
            </p>
          )}
          <button
            type="button"
            onClick={resetForm}
            className="text-xs text-indigo-600 hover:text-indigo-800 font-medium focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded"
          >
            Create another ticket
          </button>
        </div>
      )}

      {error && (
        <div role="alert" aria-live="assertive" className="rounded-md bg-red-50 border border-red-200 px-3 py-2 text-sm text-red-700">
          {error}
        </div>
      )}

      {!successMsg && (
        <>
          <div>
            <label htmlFor="ticket-type" className="block text-sm font-medium text-gray-700">Type</label>
            <select
              id="ticket-type"
              value={ticketType}
              onChange={(e) => setTicketType(e.target.value)}
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 text-sm"
            >
              {TICKET_TYPES.map((t) => (
                <option key={t.id} value={t.id}>{t.label}</option>
              ))}
            </select>
          </div>

          <div>
            <label htmlFor="severity" className="block text-sm font-medium text-gray-700">Severity</label>
            <select
              id="severity"
              value={severity}
              onChange={(e) => setSeverity(e.target.value)}
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 text-sm"
            >
              {SEVERITIES.map((s) => (
                <option key={s.id} value={s.id}>{s.label}</option>
              ))}
            </select>
          </div>

          <div>
            <label htmlFor="ticket-subject" className="block text-sm font-medium text-gray-700">Subject</label>
            <input
              id="ticket-subject"
              name="subject"
              type="text"
              value={subject}
              onChange={(e) => setSubject(e.target.value)}
              placeholder="Short summary of the issue"
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 text-sm"
              maxLength={500}
            />
          </div>

          <div>
            <label htmlFor="ticket-description" className="block text-sm font-medium text-gray-700">Description</label>
            <textarea
              id="ticket-description"
              name="description"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Describe what happened, what you expected, and steps to reproduce."
              rows={4}
              className="mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 text-sm"
              maxLength={5000}
            />
            <p className="mt-1 text-xs text-gray-500">
              Module: <span className="font-medium">{ctx.module}</span> on <span className="font-medium">{ctx.page_label}</span>
            </p>
          </div>

          <div className="flex items-start gap-2">
            <input
              id="include-diagnostics"
              type="checkbox"
              checked={includeDiagnostics}
              onChange={(e) => setIncludeDiagnostics(e.target.checked)}
              className="mt-0.5 h-4 w-4 rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
            />
            <label htmlFor="include-diagnostics" className="text-xs text-gray-600 leading-5">
              Include browser/device diagnostics (helps us troubleshoot faster)
            </label>
          </div>

          <div className="rounded-md bg-yellow-50 border border-yellow-100 px-3 py-2">
            <p className="text-xs text-yellow-800">
              Please do not include passwords, payment details, or private personal information in your ticket.
            </p>
          </div>

          <div className="pt-2">
            <button
              type="submit"
              disabled={isPending}
              className="w-full inline-flex justify-center items-center rounded-md border border-transparent bg-indigo-600 px-4 py-2 text-sm font-medium text-white shadow-sm hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 disabled:opacity-60 disabled:cursor-not-allowed"
            >
              {isPending ? 'Submitting…' : 'Submit Ticket'}
            </button>
          </div>
        </>
      )}
    </form>
  );
}

SupportTicketForm.propTypes = {
  onSuccess: PropTypes.func,
  initialType: PropTypes.string,
  initialSubject: PropTypes.string,
};
