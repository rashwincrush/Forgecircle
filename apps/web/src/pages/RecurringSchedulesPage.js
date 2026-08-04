import React, { useState, useEffect, useRef } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useApproval } from '../hooks/useApproval';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import { useFocusTrap } from '../hooks/useFocusTrap';
import {
  useMyRecurringSchedules,
  useCancelRecurringSchedule,
  useCreateRecurringSchedule,
  useActiveAlumniGivingItems,
  itemPurposeTypeLabels,
} from '../hooks/useAlumniGiving';
import { toast } from 'react-hot-toast';
import {
  ArrowLeft,
  Calendar,
  RotateCcw,
  Ban,
  AlertCircle,
  HeartHandshake,
  Loader2,
  Plus,
  X,
} from 'lucide-react';

const frequencyLabels = {
  weekly: 'Weekly',
  monthly: 'Monthly',
  quarterly: 'Quarterly',
  yearly: 'Yearly',
};

const statusLabels = {
  active: 'Active',
  paused: 'Paused',
  cancelled: 'Cancelled',
  completed: 'Completed',
};

const statusColors = {
  active: 'bg-green-100 text-green-800',
  paused: 'bg-slate-100 text-slate-800',
  cancelled: 'bg-gray-100 text-gray-600',
  completed: 'bg-blue-100 text-blue-800',
};

const currencyOptions = [
  { value: 'USD', label: 'USD ($)', symbol: '$' },
  { value: 'EUR', label: 'EUR (€)', symbol: '€' },
  { value: 'GBP', label: 'GBP (£)', symbol: '£' },
  { value: 'INR', label: 'INR (₹)', symbol: '₹' },
];

const frequencyOptions = [
  { value: 'weekly', label: 'Weekly' },
  { value: 'monthly', label: 'Monthly' },
  { value: 'quarterly', label: 'Quarterly' },
  { value: 'yearly', label: 'Yearly' },
];

const initialFormState = {
  givingItemId: '',
  amount: '',
  currency: 'INR',
  frequency: 'monthly',
  endDate: '',
};

export default function RecurringSchedulesPage() {
  const navigate = useNavigate();
  const { user } = useAuth();
  const { isApproved } = useApproval();
  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const recurringEnabled = useFeatureFlag('alumni_giving_recurring_enabled');

  const { data: schedules, isLoading, isError, error, refetch } = useMyRecurringSchedules();
  const cancelMutation = useCancelRecurringSchedule();
  const createMutation = useCreateRecurringSchedule();
  const { data: activeItems, isLoading: itemsLoading } = useActiveAlumniGivingItems();

  // Create modal state
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [formData, setFormData] = useState(initialFormState);
  const [formError, setFormError] = useState('');

  // Modal refs and focus management
  const modalRef = useRef(null);
  const modalTriggerRef = useRef(null);
  const prevActiveElementRef = useRef(null);
  useFocusTrap(modalRef, showCreateModal, () => setShowCreateModal(false));

  // Focus management on modal open/close
  useEffect(() => {
    if (showCreateModal) {
      prevActiveElementRef.current = document.activeElement;
      document.body.style.overflow = 'hidden';
      // Focus first focusable element in modal after render
      requestAnimationFrame(() => {
        if (modalRef.current) {
          const focusables = modalRef.current.querySelectorAll(
            'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
          );
          const firstInput = Array.from(focusables).find(
            (el) => !el.disabled && el.offsetParent !== null && el.tagName !== 'BUTTON'
          );
          if (firstInput) firstInput.focus();
          else if (focusables.length > 0) focusables[0].focus();
        }
      });
    } else {
      document.body.style.overflow = '';
      // Restore focus to trigger button
      if (prevActiveElementRef.current && typeof prevActiveElementRef.current.focus === 'function') {
        prevActiveElementRef.current.focus();
      }
    }
    return () => {
      document.body.style.overflow = '';
    };
  }, [showCreateModal]);

  // Reset form when modal closes
  useEffect(() => {
    if (!showCreateModal) {
      setFormData(initialFormState);
      setFormError('');
    }
  }, [showCreateModal]);

  const handleCancel = async (scheduleId) => {
    if (!window.confirm('Cancel this recurring schedule?')) return;
    try {
      await cancelMutation.mutateAsync(scheduleId);
      toast.success('Schedule cancelled.');
    } catch (err) {
      toast.error(err?.message || 'Failed to cancel schedule.');
    }
  };

  const openCreateModal = () => {
    setShowCreateModal(true);
  };

  const closeCreateModal = () => {
    setShowCreateModal(false);
  };

  const handleFormChange = (field, value) => {
    setFormData((prev) => ({ ...prev, [field]: value }));
    if (formError) setFormError('');
  };

  const handleCreateSubmit = async (e) => {
    e.preventDefault();
    setFormError('');

    if (!formData.givingItemId) {
      setFormError('Please select a giving item.');
      return;
    }
    const amountNum = parseFloat(formData.amount);
    if (!amountNum || amountNum <= 0) {
      setFormError('Please enter a valid amount greater than zero.');
      return;
    }

    try {
      await createMutation.mutateAsync({
        givingItemId: formData.givingItemId,
        amount: amountNum,
        currency: formData.currency,
        frequency: formData.frequency,
        endDate: formData.endDate || null,
      });
      toast.success('Recurring schedule created.');
      closeCreateModal();
    } catch (err) {
      setFormError(err?.message || 'Failed to create schedule.');
    }
  };

  if (!hubEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10">
        <h1 className="text-2xl font-bold text-gray-900 mb-4">Recurring Contributions</h1>
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 text-center">
          <p className="text-gray-600">The Contributions hub is not enabled yet.</p>
        </div>
      </div>
    );
  }

  if (!recurringEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10">
        <div className="mb-6">
          <Link to="/alumni-giving" className="inline-flex items-center gap-1 text-sm text-gray-600 hover:text-gray-900 mb-2">
            <ArrowLeft className="w-4 h-4" /> Back to Contributions
          </Link>
          <h1 className="text-2xl font-bold text-gray-900">Recurring Contributions</h1>
        </div>
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 text-center">
          <RotateCcw className="w-10 h-10 text-gray-400 mx-auto mb-3" />
          <p className="text-gray-900 font-medium mb-1">Recurring contributions coming soon</p>
          <p className="text-gray-500 text-sm">
            Set up automatic reminders for your regular giving.
          </p>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-4xl mx-auto px-4 py-10">
      <div className="mb-6">
        <Link
          to="/alumni-giving"
          className="inline-flex items-center gap-1 text-sm text-gray-600 hover:text-gray-900 mb-2"
          aria-label="Back to Contributions"
        >
          <ArrowLeft className="w-4 h-4" /> Back to Contributions
        </Link>
        <div className="flex items-center justify-between gap-4">
          <div>
            <h1 className="text-2xl font-bold text-gray-900">Recurring Contributions</h1>
            <p className="text-gray-600 mt-1">Manage your scheduled giving reminders.</p>
          </div>
          <button
            ref={modalTriggerRef}
            onClick={openCreateModal}
            disabled={!isApproved}
            aria-label="Create new recurring schedule"
            className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-medium bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors disabled:opacity-50 disabled:cursor-not-allowed flex-shrink-0"
          >
            <Plus className="w-4 h-4" />
            New Schedule
          </button>
        </div>
      </div>

      {!isApproved && user && (
        <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 mb-6 text-sm text-slate-800">
          <div className="flex items-start gap-2">
            <AlertCircle className="w-5 h-5 flex-shrink-0 mt-0.5" />
            <p>Recurring contributions are available to approved alumni only.</p>
          </div>
        </div>
      )}

      {isLoading ? (
        <div className="space-y-3" aria-busy="true" aria-live="polite">
          {[1, 2].map((i) => (
            <div key={i} className="bg-white rounded-lg border shadow-sm p-4 animate-pulse">
              <div className="h-4 bg-gray-200 rounded w-1/3 mb-2" />
              <div className="h-3 bg-gray-200 rounded w-1/2" />
            </div>
          ))}
        </div>
      ) : isError ? (
        <div className="bg-white rounded-lg border shadow-sm p-10 text-center" role="alert">
          <AlertCircle className="w-10 h-10 text-red-400 mx-auto mb-3" />
          <p className="text-gray-900 font-medium mb-1">Failed to load schedules</p>
          <p className="text-gray-500 text-sm mb-4">
            {error?.message || 'Something went wrong. Please try again.'}
          </p>
          <button
            onClick={() => refetch()}
            aria-label="Retry loading schedules"
            className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-medium text-blue-600 hover:text-blue-700 bg-blue-50 hover:bg-blue-100 rounded-lg transition-colors"
          >
            <RotateCcw className="w-4 h-4" />
            Retry
          </button>
        </div>
      ) : !schedules || schedules.length === 0 ? (
        <div className="bg-white rounded-lg border shadow-sm p-10 text-center">
          <RotateCcw className="w-10 h-10 text-gray-400 mx-auto mb-3" />
          <p className="text-gray-900 font-medium mb-1">No recurring schedules yet</p>
          <p className="text-gray-500 text-sm mb-4">
            Browse campaigns and set up a recurring contribution schedule.
          </p>
          <div className="flex items-center justify-center gap-3">
            <button
              onClick={openCreateModal}
              disabled={!isApproved}
              aria-label="Create your first recurring schedule"
              className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-medium bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
            >
              <Plus className="w-4 h-4" />
              Create Schedule
            </button>
            <Link
              to="/alumni-giving"
              className="inline-flex items-center gap-1 text-sm font-medium text-blue-600 hover:text-blue-700"
              aria-label="Browse campaigns"
            >
              <HeartHandshake className="w-4 h-4" /> Browse Campaigns
            </Link>
          </div>
        </div>
      ) : (
        <div className="space-y-3" aria-label="Recurring schedules list">
          {schedules.map((s) => {
            const statusLabel = statusLabels[s.status] || s.status;
            const statusClass = statusColors[s.status] || 'bg-gray-100 text-gray-800';
            const isActive = s.status === 'active';
            return (
              <div
                key={s.schedule_id}
                className="bg-white rounded-lg border shadow-sm p-4 hover:shadow-md transition-shadow"
              >
                <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
                  <div>
                    <Link
                      to={`/alumni-giving/${s.giving_item_id}`}
                      className="text-base font-semibold text-gray-900 hover:text-blue-600"
                      aria-label={`View ${s.item_title}`}
                    >
                      {s.item_title}
                    </Link>
                    <p className="text-xs text-gray-500 mt-0.5">
                      {itemPurposeTypeLabels[s.item_purpose_type] || s.item_purpose_type}
                    </p>
                  </div>
                  <div className="flex items-center gap-3">
                    <span
                      className={`inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded-full ${statusClass}`}
                      aria-label={`Status: ${statusLabel}`}
                    >
                      {statusLabel}
                    </span>
                    <span className="text-sm font-medium text-gray-900">
                      {s.currency === 'INR' ? '₹' : s.currency} {s.amount} / {frequencyLabels[s.frequency] || s.frequency}
                    </span>
                  </div>
                </div>
                <div className="mt-2 text-xs text-gray-500 space-y-0.5">
                  {s.next_reminder_date && isActive && (
                    <p className="flex items-center gap-1">
                      <Calendar className="w-3 h-3" />
                      Next reminder: {new Date(s.next_reminder_date).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' })}
                    </p>
                  )}
                  <p>
                    Reminders sent: {s.reminder_count} / {s.max_reminders || '∞'}
                  </p>
                </div>
                {isActive && (
                  <div className="mt-3 flex flex-wrap gap-2">
                    <button
                      onClick={() => navigate(`/alumni-giving/${s.giving_item_id}`, { state: { presetAmount: s.amount } })}
                      aria-label={`Submit contribution now for ${s.item_title}`}
                      className="inline-flex items-center gap-1.5 text-xs font-medium text-blue-600 hover:text-blue-700 bg-blue-50 hover:bg-blue-100 px-2.5 py-1.5 rounded-md transition-colors"
                    >
                      <RotateCcw className="w-3.5 h-3.5" />
                      Submit Now
                    </button>
                    <button
                      onClick={() => handleCancel(s.schedule_id)}
                      disabled={cancelMutation.isPending}
                      aria-label={`Cancel recurring schedule for ${s.item_title}`}
                      className="inline-flex items-center gap-1.5 text-xs font-medium text-red-600 hover:text-red-700 bg-red-50 hover:bg-red-100 px-2.5 py-1.5 rounded-md transition-colors disabled:opacity-50"
                    >
                      {cancelMutation.isPending && <Loader2 className="w-3.5 h-3.5 animate-spin" />}
                      <Ban className="w-3.5 h-3.5" />
                      Cancel
                    </button>
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}

      {/* Create Schedule Modal */}
      {showCreateModal && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50"
          onClick={closeCreateModal}
          aria-hidden="true"
        >
          <div
            ref={modalRef}
            role="dialog"
            aria-modal="true"
            aria-labelledby="create-schedule-title"
            className="bg-white rounded-xl shadow-xl max-w-md w-full max-h-[90vh] overflow-y-auto"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between p-5 border-b border-gray-200">
              <h2 id="create-schedule-title" className="text-lg font-semibold text-gray-900">
                Create Recurring Schedule
              </h2>
              <button
                onClick={closeCreateModal}
                aria-label="Close create schedule dialog"
                className="text-gray-400 hover:text-gray-600 transition-colors p-1 rounded-md hover:bg-gray-100"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <form onSubmit={handleCreateSubmit} className="p-5 space-y-4">
              {/* Giving Item Select */}
              <div>
                <label htmlFor="giving-item-select" className="block text-sm font-medium text-gray-700 mb-1">
                  Giving Item <span className="text-red-500">*</span>
                </label>
                <select
                  id="giving-item-select"
                  value={formData.givingItemId}
                  onChange={(e) => handleFormChange('givingItemId', e.target.value)}
                  disabled={itemsLoading}
                  aria-label="Select a giving item"
                  aria-required="true"
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500 disabled:bg-gray-50"
                >
                  <option value="">
                    {itemsLoading ? 'Loading items...' : 'Select a giving item'}
                  </option>
                  {activeItems && activeItems.length > 0 ? (
                    activeItems.map((item) => (
                      <option key={item.id} value={item.id}>
                        {item.title}
                      </option>
                    ))
                  ) : (
                    !itemsLoading && <option value="" disabled>No active items available</option>
                  )}
                </select>
              </div>

              {/* Amount Input */}
              <div>
                <label htmlFor="amount-input" className="block text-sm font-medium text-gray-700 mb-1">
                  Amount <span className="text-red-500">*</span>
                </label>
                <input
                  id="amount-input"
                  type="number"
                  min="1"
                  step="any"
                  value={formData.amount}
                  onChange={(e) => handleFormChange('amount', e.target.value)}
                  placeholder="Enter amount"
                  aria-label="Contribution amount"
                  aria-required="true"
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                />
              </div>

              {/* Currency Select */}
              <div>
                <label htmlFor="currency-select" className="block text-sm font-medium text-gray-700 mb-1">
                  Currency
                </label>
                <select
                  id="currency-select"
                  value={formData.currency}
                  onChange={(e) => handleFormChange('currency', e.target.value)}
                  aria-label="Select currency"
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                >
                  {currencyOptions.map((c) => (
                    <option key={c.value} value={c.value}>
                      {c.label}
                    </option>
                  ))}
                </select>
              </div>

              {/* Frequency Select */}
              <div>
                <label htmlFor="frequency-select" className="block text-sm font-medium text-gray-700 mb-1">
                  Frequency
                </label>
                <select
                  id="frequency-select"
                  value={formData.frequency}
                  onChange={(e) => handleFormChange('frequency', e.target.value)}
                  aria-label="Select reminder frequency"
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                >
                  {frequencyOptions.map((f) => (
                    <option key={f.value} value={f.value}>
                      {f.label}
                    </option>
                  ))}
                </select>
              </div>

              {/* End Date Picker */}
              <div>
                <label htmlFor="end-date-input" className="block text-sm font-medium text-gray-700 mb-1">
                  End Date <span className="text-gray-400 font-normal">(optional)</span>
                </label>
                <input
                  id="end-date-input"
                  type="date"
                  value={formData.endDate}
                  onChange={(e) => handleFormChange('endDate', e.target.value)}
                  aria-label="Optional end date for the schedule"
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                />
              </div>

              {/* Form Error */}
              {formError && (
                <div className="bg-red-50 border border-red-200 rounded-lg p-3 text-sm text-red-700" role="alert">
                  <div className="flex items-start gap-2">
                    <AlertCircle className="w-4 h-4 flex-shrink-0 mt-0.5" />
                    <p>{formError}</p>
                  </div>
                </div>
              )}

              {/* Form Actions */}
              <div className="flex items-center justify-end gap-3 pt-2">
                <button
                  type="button"
                  onClick={closeCreateModal}
                  aria-label="Cancel and close dialog"
                  className="px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 hover:bg-gray-200 rounded-lg transition-colors"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={createMutation.isPending}
                  aria-label="Create recurring schedule"
                  className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-medium bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
                >
                  {createMutation.isPending && <Loader2 className="w-4 h-4 animate-spin" />}
                  Create Schedule
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
