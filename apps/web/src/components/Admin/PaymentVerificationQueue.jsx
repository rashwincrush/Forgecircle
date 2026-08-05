import React, { useState, useEffect, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { toast } from 'react-hot-toast';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { CheckIcon, XMarkIcon, ArrowPathIcon, ClipboardDocumentCheckIcon, ClockIcon } from '@heroicons/react/24/outline';
import {
  useEventPaymentsForAdmin,
  useVerifyEventPayment,
  useConfirmEventPayment,
  paymentStatusLabels,
  paymentStatusColors,
} from '../../hooks/usePayments';
import { ConfirmationDialog } from '../../components/shared/ConfirmationDialog';

const PaymentVerificationQueue = () => {
  const { isAdmin } = useAuth();
  const [selectedEventId, setSelectedEventId] = useState('');
  const [events, setEvents] = useState([]);
  const [eventsLoading, setEventsLoading] = useState(true);
  const [selectedPayment, setSelectedPayment] = useState(null);
  const [adminNotes, setAdminNotes] = useState('');
  const [actionLoading, setActionLoading] = useState(false);
  const [confirmDialog, setConfirmDialog] = useState(null);

  const canAccess = isAdmin;

  const { data: payments, isLoading: paymentsLoading, refetch: refetchPayments } = useEventPaymentsForAdmin(selectedEventId);

  // Fetch events that have payment settings (paid events)
  useEffect(() => {
    if (!canAccess) return;
    const fetchEvents = async () => {
      setEventsLoading(true);
      try {
        const { data, error } = await supabase
          .from('events')
          .select('id, title, start_date, has_cost, organizer_id')
          .eq('has_cost', true)
          .order('start_date', { ascending: false });
        if (error) throw error;
        setEvents(data || []);
        if (data && data.length > 0 && !selectedEventId) {
          setSelectedEventId(data[0].id);
        }
      } catch (err) {
        logger.error('Error fetching paid events:', err);
        toast.error('Failed to load paid events');
      } finally {
        setEventsLoading(false);
      }
    };
    fetchEvents();
  }, [canAccess, selectedEventId]);

  useEffect(() => {
    if (!canAccess) {
      toast.error('You do not have permission to access this page');
    }
  }, [canAccess]);

  const verifyMutation = useVerifyEventPayment();
  const confirmMutation = useConfirmEventPayment();

  const handleAction = useCallback(
    async (paymentId, decision) => {
      setActionLoading(true);
      try {
        if (decision === 'confirm') {
          const result = await confirmMutation.mutateAsync(paymentId);
          if (result === null) {
            toast.error('You cannot confirm your own payment.');
            setActionLoading(false);
            return;
          }
          toast.success('Payment confirmed.');
        } else if (decision === 'verify_and_confirm') {
          // EVP-002: Combined verify + confirm in one action
          const verifyResult = await verifyMutation.mutateAsync({
            paymentId,
            decision: 'verify',
            notes: adminNotes.trim() || null,
          });
          if (verifyResult === null) {
            toast.error('You cannot verify your own payment.');
            setActionLoading(false);
            return;
          }
          const confirmResult = await confirmMutation.mutateAsync(paymentId);
          if (confirmResult === null) {
            toast.success('Payment verified. Confirmation skipped (self-confirm not allowed).');
          } else {
            toast.success('Payment verified & confirmed.');
          }
        } else {
          const result = await verifyMutation.mutateAsync({
            paymentId,
            decision,
            notes: adminNotes.trim() || null,
          });
          if (result === null) {
            toast.error('You cannot verify your own payment.');
            setActionLoading(false);
            return;
          }
          toast.success(`Payment ${decision}d.`);
        }
        setSelectedPayment(null);
        setAdminNotes('');
        await refetchPayments();
      } catch (err) {
        logger.error('Admin payment action failed:', err);
        toast.error(err?.message || 'Action failed. Please try again.');
      } finally {
        setActionLoading(false);
      }
    },
    [verifyMutation, confirmMutation, adminNotes, refetchPayments]
  );

  // EVP-008: Identify stale payments (pending/submitted for > 7 days)
  const stalePayments = (payments || []).filter((p) => {
    if (!['pending_payment', 'payment_submitted'].includes(p.status)) return false;
    if (!p.created_at) return false;
    const ageDays = (Date.now() - new Date(p.created_at).getTime()) / (1000 * 60 * 60 * 24);
    return ageDays > 7;
  });

  const handleCancelStale = useCallback(() => {
    if (stalePayments.length === 0) return;
    setConfirmDialog({
      title: 'Cancel Stale Payments',
      description: `Cancel ${stalePayments.length} stale payment(s) older than 7 days?`,
      confirmText: 'Cancel Payments',
      variant: 'warning',
      onConfirm: async () => {
        setConfirmDialog(null);
        setActionLoading(true);
        try {
          for (const p of stalePayments) {
            await verifyMutation.mutateAsync({
              paymentId: p.id,
              decision: 'cancel',
              notes: 'Auto-cancelled: payment stale for > 7 days',
            });
          }
          toast.success(`${stalePayments.length} stale payment(s) cancelled.`);
          await refetchPayments();
        } catch (err) {
          logger.error('Cancel stale payments failed:', err);
          toast.error(err?.message || 'Failed to cancel stale payments.');
        } finally {
          setActionLoading(false);
        }
      },
    });
  }, [stalePayments, verifyMutation, refetchPayments]);

  if (!canAccess) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-12 text-center">
        <h2 className="text-xl font-bold text-red-600">Access Denied</h2>
        <p className="text-gray-600 mt-2">You do not have permission to view this page.</p>
      </div>
    );
  }

  const selectedEvent = events.find((e) => e.id === selectedEventId);

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">Event Payment Verification</h1>
          <p className="text-gray-600 mt-1">
            Review and verify payment proofs submitted by attendees.
          </p>
        </div>
      </div>

      {/* P0I: Alumni Giving redirect banner */}
      <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 mb-6 flex items-start gap-3">
        <ArrowPathIcon className="w-5 h-5 text-blue-600 flex-shrink-0 mt-0.5" />
        <div className="text-sm text-blue-800">
          <p className="font-medium mb-1">Contribution verification is now managed in Contributions</p>
          <p>
            Legacy event payment records remain available for compatibility.
            New contributions should be verified through the Contributions verification queue.
          </p>
          <button
            onClick={() => window.location.href = '/admin/alumni-giving/verification'}
            className="mt-2 text-blue-700 font-medium hover:underline"
          >
            Go to Contributions Verification Queue &rarr;
          </button>
        </div>
      </div>

      {/* EVP-008: Stale payments warning */}
      {stalePayments.length > 0 && (
        <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 mb-6 flex items-start gap-3">
          <ClockIcon className="w-5 h-5 text-slate-600 flex-shrink-0 mt-0.5" />
          <div className="text-sm text-slate-800 flex-1">
            <p className="font-medium mb-1">{stalePayments.length} stale payment(s) detected</p>
            <p>These payments have been pending for more than 7 days. Consider cancelling them to keep the queue clean.</p>
            <button
              onClick={handleCancelStale}
              disabled={actionLoading}
              className="mt-2 inline-flex items-center px-3 py-1.5 text-xs font-medium text-slate-800 bg-slate-100 rounded hover:bg-slate-200 disabled:opacity-50"
            >
              {actionLoading ? 'Cancelling...' : `Cancel ${stalePayments.length} Stale Payment(s)`}
            </button>
          </div>
        </div>
      )}

      {/* Event Selector */}
      <div className="mb-6">
        <label className="block text-sm font-medium text-gray-700 mb-2">Select Event</label>
        {eventsLoading ? (
          <div className="text-sm text-gray-500">Loading events...</div>
        ) : events.length === 0 ? (
          <div className="text-sm text-gray-500">No paid events found.</div>
        ) : (
          <select
            value={selectedEventId}
            onChange={(e) => setSelectedEventId(e.target.value)}
            className="form-select w-full md:w-1/2 px-3 py-2 rounded-lg border"
          >
            {events.map((ev) => (
              <option key={ev.id} value={ev.id}>
                {ev.title} — {ev.start_date ? new Date(ev.start_date).toLocaleDateString() : 'Date TBD'}
              </option>
            ))}
          </select>
        )}
      </div>

      {/* Payment Records Table */}
      {paymentsLoading ? (
        <div className="text-center py-12 text-gray-500">Loading payments...</div>
      ) : !payments || payments.length === 0 ? (
        <div className="text-center py-12 text-gray-500 bg-gray-50 rounded-lg border">
          <p>No payment records found for this event.</p>
          {selectedEvent && (
            <p className="text-sm mt-1">
              Attendees haven't submitted payments yet for <strong>{selectedEvent.title}</strong>.
            </p>
          )}
          <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
            Payment submissions will appear here once attendees upload payment references.
          </div>
        </div>
      ) : (
        <div className="bg-white rounded-lg border shadow-sm overflow-hidden">
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Attendee</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Reference</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Amount</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Submitted</th>
                  <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {payments.map((payment) => {
                  const profile = payment.user || {};
                  const name = profile.full_name || [profile.first_name, profile.last_name].filter(Boolean).join(' ') || profile.email || 'Unknown';
                  const statusClass = paymentStatusColors[payment.status] || 'bg-gray-100 text-gray-800';
                  return (
                    <tr key={payment.id} className="hover:bg-gray-50">
                      <td className="px-4 py-3">
                        <div className="flex items-center">
                          <img
                            src={profile.avatar_url || '/default-avatar.svg'}
                            alt={name}
                            className="w-8 h-8 rounded-full mr-3"
                            onError={(e) => { e.target.onerror = null; e.target.src = '/default-avatar.svg'; }}
                          />
                          <div className="text-sm">
                            <div className="font-medium text-gray-900">{name}</div>
                            <div className="text-gray-500">{profile.email}</div>
                          </div>
                        </div>
                      </td>
                      <td className="px-4 py-3 text-sm text-gray-700">
                        {payment.proof_reference || '—'}
                      </td>
                      <td className="px-4 py-3 text-sm text-gray-700">
                        {payment.currency === 'INR' ? '₹' : payment.currency + ' '}{payment.amount}
                      </td>
                      <td className="px-4 py-3">
                        <span className={`inline-flex px-2 py-0.5 text-xs font-medium rounded-full ${statusClass}`}>
                          {paymentStatusLabels[payment.status] || payment.status}
                        </span>
                      </td>
                      <td className="px-4 py-3 text-sm text-gray-500">
                        {payment.created_at ? new Date(payment.created_at).toLocaleDateString() : '—'}
                      </td>
                      <td className="px-4 py-3 text-right">
                        <div className="flex items-center justify-end gap-2">
                          {payment.status === 'payment_submitted' && (
                            <>
                              <button
                                onClick={() => setSelectedPayment({ ...payment, decision: 'verify' })}
                                className="inline-flex items-center px-2 py-1 text-xs font-medium text-green-700 bg-green-50 rounded hover:bg-green-100"
                                title="Verify payment"
                              >
                                <CheckIcon className="w-3.5 h-3.5 mr-1" /> Verify
                              </button>
                              <button
                                onClick={() => setSelectedPayment({ ...payment, decision: 'verify_and_confirm' })}
                                className="inline-flex items-center px-2 py-1 text-xs font-medium text-white bg-ocean-600 rounded hover:bg-ocean-700"
                                title="Verify and confirm in one step"
                              >
                                <ClipboardDocumentCheckIcon className="w-3.5 h-3.5 mr-1" /> Verify & Confirm
                              </button>
                              <button
                                onClick={() => setSelectedPayment({ ...payment, decision: 'reject' })}
                                className="inline-flex items-center px-2 py-1 text-xs font-medium text-red-700 bg-red-50 rounded hover:bg-red-100"
                                title="Reject payment"
                              >
                                <XMarkIcon className="w-3.5 h-3.5 mr-1" /> Reject
                              </button>
                              <button
                                onClick={() => setSelectedPayment({ ...payment, decision: 'cancel' })}
                                className="inline-flex items-center px-2 py-1 text-xs font-medium text-gray-700 bg-gray-50 rounded hover:bg-gray-100"
                                title="Cancel payment"
                              >
                                <ArrowPathIcon className="w-3.5 h-3.5 mr-1" /> Cancel
                              </button>
                            </>
                          )}
                          {payment.status === 'admin_verified' && (
                            <button
                              onClick={() => handleAction(payment.id, 'confirm')}
                              disabled={actionLoading}
                              className="inline-flex items-center px-2 py-1 text-xs font-medium text-white bg-ocean-600 rounded hover:bg-ocean-700 disabled:opacity-50"
                              title="Confirm payment"
                            >
                              <ClipboardDocumentCheckIcon className="w-3.5 h-3.5 mr-1" /> Confirm
                            </button>
                          )}
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Action Modal */}
      {selectedPayment && (
        <div className="fixed inset-0 z-50 flex items-center justify-center">
          <div className="absolute inset-0 bg-black bg-opacity-50" onClick={() => setSelectedPayment(null)} />
          <div className="relative bg-white rounded-lg shadow-xl max-w-md w-full mx-4 p-6">
            <h3 className="text-lg font-bold text-gray-900 mb-2">
              {selectedPayment.decision === 'verify'
                ? 'Verify Payment'
                : selectedPayment.decision === 'verify_and_confirm'
                ? 'Verify & Confirm Payment'
                : selectedPayment.decision === 'reject'
                ? 'Reject Payment'
                : 'Cancel Payment'}
            </h3>
            <p className="text-sm text-gray-600 mb-4">
              Attendee: <strong>{selectedPayment.user?.full_name || selectedPayment.user?.email || 'Unknown'}</strong>
              <br />
              Reference: <strong>{selectedPayment.proof_reference || '—'}</strong>
              <br />
              Amount: <strong>{selectedPayment.currency === 'INR' ? '₹' : selectedPayment.currency + ' '}{selectedPayment.amount}</strong>
            </p>
            <label className="block text-sm font-medium text-gray-700 mb-1">Notes (optional)</label>
            <textarea
              value={adminNotes}
              onChange={(e) => setAdminNotes(e.target.value)}
              rows={3}
              className="form-input w-full px-3 py-2 rounded-lg mb-4"
              placeholder="Add verification notes..."
            />
            <div className="flex justify-end gap-2">
              <button
                onClick={() => { setSelectedPayment(null); setAdminNotes(''); }}
                className="px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 rounded hover:bg-gray-200"
              >
                Cancel
              </button>
              <button
                onClick={() => handleAction(selectedPayment.id, selectedPayment.decision)}
                disabled={actionLoading}
                className={`px-4 py-2 text-sm font-medium text-white rounded disabled:opacity-50 ${
                  selectedPayment.decision === 'verify'
                    ? 'bg-green-600 hover:bg-green-700'
                    : selectedPayment.decision === 'reject'
                    ? 'bg-red-600 hover:bg-red-700'
                    : 'bg-gray-600 hover:bg-gray-700'
                }`}
              >
                {actionLoading ? 'Processing...' : 'Confirm'}
              </button>
            </div>
          </div>
        </div>
      )}

      <ConfirmationDialog
        isOpen={!!confirmDialog}
        onClose={() => setConfirmDialog(null)}
        onConfirm={confirmDialog?.onConfirm}
        title={confirmDialog?.title || ''}
        description={confirmDialog?.description || ''}
        confirmText={confirmDialog?.confirmText || 'Confirm'}
        variant={confirmDialog?.variant || 'danger'}
        itemName={confirmDialog?.itemName}
        loading={confirmDialog?.loading}
      />
    </div>
  );
};

export default PaymentVerificationQueue;

