import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useApproval } from '../hooks/useApproval';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import {
  useMyRecurringSchedules,
  useCancelRecurringSchedule,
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
  paused: 'bg-yellow-100 text-yellow-800',
  cancelled: 'bg-gray-100 text-gray-600',
  completed: 'bg-blue-100 text-blue-800',
};

export default function RecurringSchedulesPage() {
  const navigate = useNavigate();
  const { user } = useAuth();
  const { isApproved } = useApproval();
  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const recurringEnabled = useFeatureFlag('alumni_giving_recurring_enabled');

  const { data: schedules, isLoading } = useMyRecurringSchedules();
  const cancelMutation = useCancelRecurringSchedule();

  const handleCancel = async (scheduleId) => {
    if (!window.confirm('Cancel this recurring schedule?')) return;
    try {
      await cancelMutation.mutateAsync(scheduleId);
      toast.success('Schedule cancelled.');
    } catch (err) {
      toast.error(err?.message || 'Failed to cancel schedule.');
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
        >
          <ArrowLeft className="w-4 h-4" /> Back to Contributions
        </Link>
        <h1 className="text-2xl font-bold text-gray-900">Recurring Contributions</h1>
        <p className="text-gray-600 mt-1">Manage your scheduled giving reminders.</p>
      </div>

      {!isApproved && user && (
        <div className="bg-amber-50 border border-amber-200 rounded-lg p-4 mb-6 text-sm text-amber-800">
          <div className="flex items-start gap-2">
            <AlertCircle className="w-5 h-5 flex-shrink-0 mt-0.5" />
            <p>Recurring contributions are available to approved alumni only.</p>
          </div>
        </div>
      )}

      {isLoading ? (
        <div className="space-y-3">
          {[1, 2].map((i) => (
            <div key={i} className="bg-white rounded-lg border shadow-sm p-4 animate-pulse">
              <div className="h-4 bg-gray-200 rounded w-1/3 mb-2" />
              <div className="h-3 bg-gray-200 rounded w-1/2" />
            </div>
          ))}
        </div>
      ) : !schedules || schedules.length === 0 ? (
        <div className="bg-white rounded-lg border shadow-sm p-10 text-center">
          <RotateCcw className="w-10 h-10 text-gray-400 mx-auto mb-3" />
          <p className="text-gray-900 font-medium mb-1">No recurring schedules yet</p>
          <p className="text-gray-500 text-sm mb-4">
            Browse campaigns and set up a recurring contribution schedule.
          </p>
          <Link
            to="/alumni-giving"
            className="inline-flex items-center gap-1 text-sm font-medium text-blue-600 hover:text-blue-700"
          >
            <HeartHandshake className="w-4 h-4" /> Browse Campaigns
          </Link>
        </div>
      ) : (
        <div className="space-y-3">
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
                    >
                      {s.item_title}
                    </Link>
                    <p className="text-xs text-gray-500 mt-0.5">
                      {itemPurposeTypeLabels[s.item_purpose_type] || s.item_purpose_type}
                    </p>
                  </div>
                  <div className="flex items-center gap-3">
                    <span className={`inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded-full ${statusClass}`}>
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
                      className="inline-flex items-center gap-1.5 text-xs font-medium text-blue-600 hover:text-blue-700 bg-blue-50 hover:bg-blue-100 px-2.5 py-1.5 rounded-md transition-colors"
                    >
                      <RotateCcw className="w-3.5 h-3.5" />
                      Submit Now
                    </button>
                    <button
                      onClick={() => handleCancel(s.schedule_id)}
                      disabled={cancelMutation.isPending}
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
    </div>
  );
}
