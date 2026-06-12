import React from 'react';
import { Link } from 'react-router-dom';
import { useAlumniGivingItemsForEntity, itemPurposeTypeLabels } from '../../hooks/useAlumniGiving';
import { HeartHandshake, ArrowRight, Target } from 'lucide-react';

export default function LinkedGivingWidget({ entityType, entityId, compact = false }) {
  const { data: items, isLoading } = useAlumniGivingItemsForEntity(entityType, entityId);

  if (isLoading) {
    return (
      <div className="bg-gray-50 rounded-lg border p-4 animate-pulse">
        <div className="h-4 bg-gray-200 rounded w-1/3 mb-2" />
        <div className="h-3 bg-gray-200 rounded w-2/3" />
      </div>
    );
  }

  const activeItems = (items || []).filter((i) => i.status === 'active');
  if (activeItems.length === 0) return null;

  if (compact) {
    return (
      <div className="bg-blue-50 rounded-lg border border-blue-100 p-3">
        <div className="flex items-center gap-2 mb-2">
          <HeartHandshake className="w-4 h-4 text-blue-600" />
          <span className="text-sm font-semibold text-blue-900">Alumni Giving</span>
        </div>
        <div className="space-y-2">
          {activeItems.map((item) => (
            <Link
              key={item.id}
              to={`/alumni-giving/${item.id}`}
              className="flex items-center justify-between bg-white rounded border px-3 py-2 hover:bg-blue-50 transition-colors"
            >
              <div className="min-w-0">
                <p className="text-sm font-medium text-gray-900 truncate">{item.title}</p>
                <p className="text-xs text-gray-500">
                  {itemPurposeTypeLabels[item.purpose_type] || item.purpose_type}
                </p>
              </div>
              <ArrowRight className="w-4 h-4 text-gray-400 flex-shrink-0" />
            </Link>
          ))}
        </div>
      </div>
    );
  }

  return (
    <div className="bg-white rounded-lg border shadow-sm p-5">
      <div className="flex items-center gap-2 mb-4">
        <HeartHandshake className="w-5 h-5 text-blue-600" />
        <h3 className="text-base font-semibold text-gray-900">Support This {entityType === 'event' ? 'Event' : 'Group'}</h3>
      </div>
      <div className="space-y-3">
        {activeItems.map((item) => {
          const pct = item.goal_amount && item.goal_amount > 0
            ? Math.min(100, Math.round(((item.total_raised || 0) / item.goal_amount) * 100))
            : 0;
          return (
            <div key={item.id} className="border rounded-lg p-4 hover:border-blue-300 transition-colors">
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0">
                  <p className="text-sm font-semibold text-gray-900">{item.title}</p>
                  <p className="text-xs text-gray-500 mt-0.5">
                    {itemPurposeTypeLabels[item.purpose_type] || item.purpose_type}
                  </p>
                </div>
                <Link
                  to={`/alumni-giving/${item.id}`}
                  className="inline-flex items-center gap-1 text-sm font-medium text-blue-600 hover:text-blue-700 flex-shrink-0"
                >
                  Contribute <ArrowRight className="w-4 h-4" />
                </Link>
              </div>
              {item.goal_amount && (
                <div className="mt-3">
                  <div className="flex items-center justify-between text-xs text-gray-600 mb-1">
                    <span className="flex items-center gap-1">
                      <Target className="w-3 h-3" />
                      Goal: {item.currency === 'INR' ? '₹' : item.currency} {item.goal_amount}
                    </span>
                    <span>{pct}%</span>
                  </div>
                  <div className="w-full bg-gray-200 rounded-full h-2">
                    <div
                      className="bg-blue-600 h-2 rounded-full transition-all"
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                  <p className="text-xs text-gray-500 mt-1">
                    {item.verified_contributor_count || 0} contributor(s) · {item.currency === 'INR' ? '₹' : item.currency} {item.total_raised || 0} raised
                  </p>
                </div>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
}
