import React from 'react';
import { Link } from 'react-router-dom';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import { useAlumniGivingLeaderboard, itemPurposeTypeLabels } from '../hooks/useAlumniGiving';
import { ArrowLeft, Trophy, TrendingUp, Users, Target } from 'lucide-react';

export default function GivingLeaderboardPage() {
  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const { data: leaderboard, isLoading } = useAlumniGivingLeaderboard(20);

  if (!hubEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-10">
        <h1 className="text-2xl font-bold text-gray-900 mb-4">Giving Leaderboard</h1>
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 text-center">
          <p className="text-gray-600">The Contributions hub is not enabled yet.</p>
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
        <h1 className="text-2xl font-bold text-gray-900">Giving Leaderboard</h1>
        <p className="text-gray-600 mt-1">Top campaigns by community contributions.</p>
      </div>

      {isLoading ? (
        <div className="space-y-3">
          {[1, 2, 3].map((i) => (
            <div key={i} className="bg-white rounded-lg border shadow-sm p-4 animate-pulse">
              <div className="h-4 bg-gray-200 rounded w-1/3 mb-2" />
              <div className="h-3 bg-gray-200 rounded w-1/2" />
            </div>
          ))}
        </div>
      ) : !leaderboard || leaderboard.length === 0 ? (
        <div className="bg-white rounded-lg border shadow-sm p-10 text-center">
          <TrendingUp className="w-10 h-10 text-gray-400 mx-auto mb-3" />
          <p className="text-gray-900 font-medium mb-1">No campaigns with contributions yet</p>
          <p className="text-gray-500 text-sm">
            Campaigns will appear here once they receive their first contribution.
          </p>
        </div>
      ) : (
        <div className="space-y-3">
          {leaderboard.map((entry) => {
            const pct = entry.pct_complete || 0;
            return (
              <div
                key={entry.giving_item_id}
                className="bg-white rounded-lg border shadow-sm p-4 hover:shadow-md transition-shadow"
              >
                <div className="flex items-start gap-4">
                  <div className="flex-shrink-0">
                    <div className={`w-10 h-10 rounded-full flex items-center justify-center text-sm font-bold ${
                      entry.rank === 1
                        ? 'bg-yellow-100 text-yellow-700'
                        : entry.rank === 2
                        ? 'bg-gray-100 text-gray-700'
                        : entry.rank === 3
                        ? 'bg-orange-100 text-orange-700'
                        : 'bg-blue-50 text-blue-700'
                    }`}>
                      {entry.rank === 1 ? (
                        <Trophy className="w-5 h-5" />
                      ) : (
                        <span>#{entry.rank}</span>
                      )}
                    </div>
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
                      <div>
                        <Link
                          to={`/alumni-giving/${entry.giving_item_id}`}
                          className="text-base font-semibold text-gray-900 hover:text-blue-600"
                        >
                          {entry.item_title}
                        </Link>
                        <p className="text-xs text-gray-500 mt-0.5">
                          {itemPurposeTypeLabels[entry.purpose_type] || entry.purpose_type}
                        </p>
                      </div>
                      <div className="text-right">
                        <p className="text-lg font-bold text-gray-900">
                          {entry.currency === 'INR' ? '₹' : entry.currency} {entry.total_raised}
                        </p>
                      </div>
                    </div>
                    <div className="mt-2 flex flex-wrap items-center gap-4 text-xs text-gray-500">
                      <span className="flex items-center gap-1">
                        <Users className="w-3.5 h-3.5" />
                        {entry.contributor_count} contributor(s)
                      </span>
                      {entry.goal_amount && (
                        <span className="flex items-center gap-1">
                          <Target className="w-3.5 h-3.5" />
                          {pct}% of {entry.currency === 'INR' ? '₹' : entry.currency} {entry.goal_amount} goal
                        </span>
                      )}
                      {entry.days_active && (
                        <span>{entry.days_active} day(s) active</span>
                      )}
                    </div>
                    {entry.goal_amount && (
                      <div className="mt-2 w-full bg-gray-200 rounded-full h-1.5">
                        <div
                          className="bg-blue-600 h-1.5 rounded-full transition-all"
                          style={{ width: `${Math.min(100, pct)}%` }}
                        />
                      </div>
                    )}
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
