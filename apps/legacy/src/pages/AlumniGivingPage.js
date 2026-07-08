import React from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useApproval } from '../hooks/useApproval';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import {
  useActiveAlumniGivingItems,
  itemPurposeTypeLabels,
} from '../hooks/useAlumniGiving';
import { HeartHandshake, ArrowRight, Target, ShieldCheck, Eye, Clock, RotateCcw, Trophy } from 'lucide-react';
import { useCountdown } from '../hooks/useCountdown';

function CountdownBadge({ endsAt }) {
  const timeLeft = useCountdown(endsAt);
  if (!timeLeft || timeLeft.isExpired) return null;

  const label =
    timeLeft.days > 0
      ? `${timeLeft.days}d ${timeLeft.hours}h left`
      : timeLeft.hours > 0
      ? `${timeLeft.hours}h ${timeLeft.minutes}m left`
      : `${timeLeft.minutes}m ${timeLeft.seconds}s left`;

  return (
    <span className="inline-flex items-center gap-1 text-xs font-medium px-2 py-0.5 rounded-full bg-red-50 text-red-700 animate-pulse">
      <Clock className="w-3 h-3" aria-hidden="true" />
      {label}
    </span>
  );
}

export default function AlumniGivingPage() {
  const { user, profile } = useAuth();
  const { role, isApproved, isRejected, isPending } = useApproval();
  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const { data: items, isLoading } = useActiveAlumniGivingItems();

  const isEligibleContributor =
    isApproved && role === 'alumni' && user && profile?.is_active !== false;

  const isAdminLike = role === 'admin' || role === 'super_admin';

  if (!hubEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10">
        <h1 className="text-2xl font-bold text-gray-900 mb-4">Alumni Giving</h1>
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 text-center">
          <HeartHandshake className="w-10 h-10 text-gray-400 mx-auto mb-3" />
          <p className="text-gray-600">The Alumni Giving hub is not enabled yet.</p>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-5xl mx-auto px-4 py-10" data-testid="alumni-giving-page">
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4 mb-8">
        <div>
          <h1 className="text-2xl font-bold text-gray-900" id="alumni-giving-heading">Alumni Giving</h1>
          <p className="text-gray-600 mt-1">
            {isAdminLike
              ? 'Manage giving campaigns and verify contributions.'
              : 'Community contribution system for institutional support.'}
          </p>
        </div>
        {isEligibleContributor && (
          <div className="flex items-center gap-4">
            <Link
              to="/alumni-giving/my-contributions"
              className="inline-flex items-center gap-2 text-sm font-medium text-ocean-600 hover:text-ocean-700"
              aria-label="My Contributions"
              data-testid="my-contributions-link"
            >
              My Contributions <ArrowRight className="w-4 h-4" aria-hidden="true" />
            </Link>
            <Link
              to="/alumni-giving/recurring"
              className="inline-flex items-center gap-2 text-sm font-medium text-emerald-600 hover:text-emerald-700"
              aria-label="Recurring Contributions"
              data-testid="recurring-schedules-link"
            >
              <RotateCcw className="w-4 h-4" aria-hidden="true" />
              Recurring
            </Link>
          </div>
        )}
        <Link
          to="/alumni-giving/leaderboard"
          className="inline-flex items-center gap-2 text-sm font-medium text-amber-600 hover:text-amber-700"
          aria-label="Giving Leaderboard"
          data-testid="giving-leaderboard-link"
        >
          <Trophy className="w-4 h-4" aria-hidden="true" />
          Leaderboard
        </Link>
        {isAdminLike && (
          <Link
            to="/admin/alumni-giving"
            className="inline-flex items-center gap-2 px-4 py-2 bg-ocean-600 text-white text-sm font-medium rounded-lg hover:bg-ocean-700 transition-colors"
            aria-label="Admin: Giving and Contributions"
            data-testid="admin-giving-link"
          >
            <ShieldCheck className="w-4 h-4" aria-hidden="true" />
            Giving & Contributions
          </Link>
        )}
      </div>

      {/* Role-aware banner */}
      {isAdminLike && user && (
        <div className="bg-ocean-50 border border-ocean-200 rounded-lg p-4 mb-6 text-sm text-ocean-800">
          <p className="font-medium mb-1 flex items-center gap-2">
            <ShieldCheck className="w-4 h-4" />
            Administrator view
          </p>
          <p>
            You are browsing Alumni Giving as an administrator. Only approved alumni can submit contributions.
            Use <span className="font-medium">Giving & Contributions</span> to manage items and verify submissions.
          </p>
        </div>
      )}
      {isPending && user && (
        <div className="bg-amber-50 border border-amber-200 rounded-lg p-4 mb-6 text-sm text-amber-800">
          <p className="font-medium mb-1">Pending approval</p>
          <p>Your profile is pending approval. You can browse items but cannot contribute until approved.</p>
        </div>
      )}
      {isRejected && user && (
        <div className="bg-red-50 border border-red-200 rounded-lg p-4 mb-6 text-sm text-red-800">
          <p className="font-medium mb-1">Access restricted</p>
          <p>Your profile has been rejected. You cannot contribute to giving campaigns.</p>
        </div>
      )}
      {!isAdminLike && !isPending && !isRejected && !isEligibleContributor && user && (
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-4 mb-6 text-sm text-gray-700">
          <p className="font-medium mb-1">Alumni Giving</p>
          <p>This section is currently available to approved alumni only.</p>
        </div>
      )}

      {/* Items list */}
      {isLoading ? (
        <div className="space-y-4" aria-live="polite" aria-busy="true" role="status" data-testid="giving-items-loading">
          {[1, 2].map((i) => (
            <div key={i} className="bg-white rounded-lg border shadow-sm p-5 animate-pulse">
              <div className="h-5 bg-gray-200 rounded w-1/3 mb-2" />
              <div className="h-4 bg-gray-200 rounded w-2/3" />
            </div>
          ))}
        </div>
      ) : !items || items.length === 0 ? (
        <div className="bg-white rounded-lg border shadow-sm p-10 text-center" data-testid="giving-items-empty">
          <HeartHandshake className="w-10 h-10 text-gray-400 mx-auto mb-3" aria-hidden="true" />
          <p className="text-gray-900 font-medium mb-1">No active giving campaigns right now</p>
          <p className="text-gray-500 text-sm mb-4">
            New fundraising opportunities will appear here as they become available.
          </p>
          {isAdminLike && (
            <Link
              to="/admin/alumni-giving"
              className="inline-flex items-center gap-2 px-4 py-2 bg-ocean-600 text-white text-sm font-medium rounded-lg hover:bg-ocean-700 transition-colors"
            >
              <ShieldCheck className="w-4 h-4" aria-hidden="true" />
              Create a Campaign
            </Link>
          )}
        </div>
      ) : (
        <div className="space-y-4">
          {items.map((item) => {
            const pct =
              item.goal_amount && item.goal_amount > 0
                ? Math.min(100, Math.round(((item.total_raised || 0) / item.goal_amount) * 100))
                : 0;
            return (
              <div
                key={item.id}
                className="bg-white rounded-lg border shadow-sm p-5 hover:shadow-md transition-shadow"
              >
                <div className="flex flex-col md:flex-row md:items-start md:justify-between gap-4">
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-2 mb-1">
                      <span className="inline-flex items-center gap-1 text-xs font-medium px-2 py-0.5 rounded-full bg-ocean-50 text-ocean-700">
                        {itemPurposeTypeLabels[item.purpose_type] || item.purpose_type}
                      </span>
                      {item.ends_at && new Date(item.ends_at) < new Date(Date.now() + 7 * 24 * 60 * 60 * 1000) && (
                        <CountdownBadge endsAt={item.ends_at} />
                      )}
                    </div>
                    <h2 className="text-lg font-semibold text-gray-900">{item.title}</h2>
                    {item.description && (
                      <p className="text-sm text-gray-600 mt-1 line-clamp-2">{item.description}</p>
                    )}
                    {item.goal_amount && (
                      <div className="mt-3">
                        <div className="flex items-center justify-between text-xs text-gray-600 mb-1">
                          <span className="flex items-center gap-1">
                            <Target className="w-3 h-3" />
                            Goal: {item.currency === 'INR' ? '₹' : item.currency} {item.goal_amount}
                          </span>
                          <span>{pct}%</span>
                        </div>
                        <div
                          className="w-full bg-gray-200 rounded-full h-2"
                          role="progressbar"
                          aria-valuenow={pct}
                          aria-valuemin={0}
                          aria-valuemax={100}
                          aria-label={`Funding progress: ${pct}%`}
                          data-testid={`progress-${item.id}`}
                        >
                          <div
                            className="bg-ocean-600 h-2 rounded-full transition-all"
                            style={{ width: `${pct}%` }}
                          />
                        </div>
                        <p className="text-xs text-gray-500 mt-1">
                          {item.verified_contributor_count || 0} contributor(s) · {item.currency === 'INR' ? '₹' : item.currency} {item.total_raised || 0} raised
                        </p>
                      </div>
                    )}
                    {!item.goal_amount && (item.total_raised > 0 || item.verified_contributor_count > 0) && (
                      <p className="text-xs text-gray-500 mt-2">
                        {item.verified_contributor_count || 0} contributor(s) · {item.currency === 'INR' ? '₹' : item.currency} {item.total_raised || 0} raised
                      </p>
                    )}
                  </div>
                  <div className="flex-shrink-0">
                    <Link
                      to={`/alumni-giving/${item.id}`}
                      className={`inline-flex items-center gap-2 px-4 py-2 text-sm font-medium rounded-lg transition-colors ${
                        isEligibleContributor
                          ? 'bg-ocean-600 text-white hover:bg-ocean-700'
                          : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
                      }`}
                      aria-label={isEligibleContributor ? `Contribute to ${item.title}` : `View details for ${item.title}`}
                      data-testid={`item-action-${item.id}`}
                    >
                      {isEligibleContributor ? (
                        <>
                          Contribute <ArrowRight className="w-4 h-4" aria-hidden="true" />
                        </>
                      ) : (
                        <>
                          <Eye className="w-4 h-4" aria-hidden="true" /> View Details
                        </>
                      )}
                    </Link>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
