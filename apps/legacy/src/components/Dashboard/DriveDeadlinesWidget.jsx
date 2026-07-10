/**
 * DriveDeadlinesWidget — PLM-09
 *
 * Shows upcoming placement drive deadlines on the student dashboard.
 * Fetches open drives and displays those closing within 7 days.
 */

import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { CalendarDaysIcon, ClockIcon } from '@heroicons/react/24/outline';
import { fetchOpenPlacementDrives } from '../../api/placementApi';
import { useAuth } from '../../contexts/AuthContext';

export default function DriveDeadlinesWidget() {
  const { user } = useAuth();
  const [drives, setDrives] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const load = async () => {
      if (!user?.id) return;
      const { data, error } = await fetchOpenPlacementDrives();
      if (!error && data) {
        setDrives(data || []);
      }
      setLoading(false);
    };
    load();
  }, [user?.id]);

  if (loading) {
    return (
      <div className="glass-card rounded-lg p-4" data-testid="drive-deadlines-widget">
        <div className="animate-pulse">
          <div className="h-4 bg-gray-200 rounded w-1/3 mb-3"></div>
          <div className="h-8 bg-gray-100 rounded mb-2"></div>
          <div className="h-8 bg-gray-100 rounded"></div>
        </div>
      </div>
    );
  }

  // Filter drives closing within 7 days
  const now = new Date();
  const sevenDaysFromNow = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000);

  const upcomingDrives = drives
    .filter((drive) => {
      if (!drive.close_at) return false;
      const closeDate = new Date(drive.close_at);
      return closeDate > now && closeDate <= sevenDaysFromNow;
    })
    .sort((a, b) => new Date(a.close_at) - new Date(b.close_at))
    .slice(0, 5);

  if (upcomingDrives.length === 0) {
    return (
      <div className="glass-card rounded-lg p-4" data-testid="drive-deadlines-widget">
        <div className="flex items-center gap-2 mb-2">
          <CalendarDaysIcon className="h-5 w-5 text-indigo-600" aria-hidden="true" />
          <h3 className="text-sm font-semibold text-gray-900">Upcoming Drive Deadlines</h3>
        </div>
        <p className="text-sm text-gray-500">No drives closing in the next 7 days.</p>
        <Link to="/placement" className="mt-2 inline-block text-xs font-medium text-indigo-600 hover:text-indigo-800">
          View all placement drives →
        </Link>
      </div>
    );
  }

  const getDeadlineInfo = (closeAt) => {
    const closeDate = new Date(closeAt);
    const diffMs = closeDate.getTime() - now.getTime();
    const diffHours = Math.floor(diffMs / (1000 * 60 * 60));
    const diffDays = Math.floor(diffHours / 24);
    if (diffDays >= 1) return { text: `${diffDays} day${diffDays !== 1 ? 's' : ''} left`, urgent: false };
    if (diffHours >= 1) return { text: `${diffHours} hour${diffHours !== 1 ? 's' : ''} left`, urgent: true };
    return { text: 'Closing soon!', urgent: true };
  };

  return (
    <div className="glass-card rounded-lg p-4" data-testid="drive-deadlines-widget">
      <div className="flex items-center gap-2 mb-3">
        <CalendarDaysIcon className="h-5 w-5 text-indigo-600" aria-hidden="true" />
        <h3 className="text-sm font-semibold text-gray-900">Upcoming Drive Deadlines</h3>
      </div>
      <ul className="space-y-2">
        {upcomingDrives.map((drive) => {
          const info = getDeadlineInfo(drive.close_at);
          return (
            <li key={drive.id} className="flex items-center justify-between py-2 border-b border-gray-100 last:border-0">
              <div className="flex-1 min-w-0">
                <Link
                  to="/placement"
                  className="text-sm font-medium text-gray-900 hover:text-indigo-600 truncate block"
                >
                  {drive.title}
                </Link>
                <p className="text-xs text-gray-500">
                  {drive.companies?.name || '—'} · Closes {new Date(drive.close_at).toLocaleDateString()}
                </p>
              </div>
              <span
                className={`ml-2 inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-xs font-medium flex-shrink-0 ${
                  info.urgent
                    ? 'bg-red-100 text-red-800'
                    : 'bg-amber-100 text-amber-800'
                }`}
              >
                <ClockIcon className="h-3 w-3" aria-hidden="true" />
                {info.text}
              </span>
            </li>
          );
        })}
      </ul>
      <Link to="/placement" className="mt-3 inline-block text-xs font-medium text-indigo-600 hover:text-indigo-800">
        View all placement drives →
      </Link>
    </div>
  );
}
