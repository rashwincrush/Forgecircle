import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  GraduationCap,
  Users,
  Clock,
  Briefcase,
  CalendarDays,
  TrendingUp,
} from 'lucide-react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import logger from '../../utils/logger';

const STAT_CARDS = [
  {
    key: 'alumniCount',
    label: 'Alumni',
    icon: GraduationCap,
    color: 'text-blue-600',
    bg: 'bg-blue-50',
    border: 'border-blue-200',
    hover: 'hover:border-blue-300 hover:bg-blue-100',
    link: '/admin/users',
  },
  {
    key: 'studentCount',
    label: 'Students',
    icon: Users,
    color: 'text-green-600',
    bg: 'bg-green-50',
    border: 'border-green-200',
    hover: 'hover:border-green-300 hover:bg-green-100',
    link: '/admin/users',
  },
  {
    key: 'pendingUsers',
    label: 'Pending Users',
    icon: Clock,
    color: 'text-amber-600',
    bg: 'bg-amber-50',
    border: 'border-amber-200',
    hover: 'hover:border-amber-300 hover:bg-amber-100',
    link: '/admin/users',
  },
  {
    key: 'pendingJobs',
    label: 'Pending Jobs',
    icon: Briefcase,
    color: 'text-red-600',
    bg: 'bg-red-50',
    border: 'border-red-200',
    hover: 'hover:border-red-300 hover:bg-red-100',
    link: '/jobs',
  },
  {
    key: 'eventsThisMonth',
    label: 'Events',
    icon: CalendarDays,
    color: 'text-purple-600',
    bg: 'bg-purple-50',
    border: 'border-purple-200',
    hover: 'hover:border-purple-300 hover:bg-purple-100',
    link: '/events',
  },
  {
    key: 'newThisWeek',
    label: 'New This Week',
    icon: TrendingUp,
    color: 'text-indigo-600',
    bg: 'bg-indigo-50',
    border: 'border-indigo-200',
    hover: 'hover:border-indigo-300 hover:bg-indigo-100',
    link: '/admin/users',
  },
];

export default function AdminNarrativeCard() {
  const { user } = useAuth();
  const [stats, setStats] = useState(null);
  const [statsLoading, setStatsLoading] = useState(true);
  const [narrative, setNarrative] = useState(null);
  const [narrativeState, setNarrativeState] = useState('idle'); // idle | loading | done | error
  const isAiEnabled = useFeatureFlag('ai_features_enabled');

  // Fetch stats directly from Supabase (always available, no rate limit)
  useEffect(() => {
    if (!user?.id) return;
    fetchStats();
  }, [user?.id]);

  // Fetch AI narrative separately (optional, can fail)
  useEffect(() => {
    if (!user?.id || !isAiEnabled) return;
    fetchNarrative();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user?.id, isAiEnabled]); // intentionally omitting fetchNarrative — defined in component body, stable

  const fetchStats = async () => {
    setStatsLoading(true);
    try {
      const now = new Date().toISOString();
      const weekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();
      const monthAhead = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString();

      const [
        { count: alumniCount },
        { count: studentCount },
        { count: pendingUsers },
        { count: pendingJobs },
        { count: eventsThisMonth },
        { count: newThisWeek },
      ] = await Promise.all([
        supabase.from('profiles_with_roles').select('*', { count: 'exact', head: true }).eq('effective_role', 'alumni').eq('is_deleted', false),
        supabase.from('profiles_with_roles').select('*', { count: 'exact', head: true }).eq('effective_role', 'student').eq('is_deleted', false),
        supabase.from('profiles').select('*', { count: 'exact', head: true }).eq('approval_status', 'pending').is('is_deleted', false),
        supabase.from('jobs').select('*', { count: 'exact', head: true }).eq('approval_status', 'pending'),
        supabase.from('events').select('*', { count: 'exact', head: true }).gte('start_at', now).lt('start_at', monthAhead),
        supabase.from('profiles').select('*', { count: 'exact', head: true }).gte('created_at', weekAgo).eq('is_deleted', false),
      ]);

      setStats({
        alumniCount: alumniCount ?? 0,
        studentCount: studentCount ?? 0,
        pendingUsers: pendingUsers ?? 0,
        pendingJobs: pendingJobs ?? 0,
        eventsThisMonth: eventsThisMonth ?? 0,
        newThisWeek: newThisWeek ?? 0,
      });
    } catch (err) {
      logger.error('Failed to load admin stats:', err);
      // Stats stay null; component will show loading state for stats
    } finally {
      setStatsLoading(false);
    }
  };

  const fetchNarrative = async () => {
    setNarrativeState('loading');
    try {
      const { data, error } = await supabase.functions.invoke('admin-narrative', {
        body: { adminId: user.id },
      });
      if (error) throw error;
      if (data?.fallback || data?.error) {
        // Graceful fallback: keep the default greeting and stat cards
        logger.log('Admin narrative fallback:', data.message || 'Narrative unavailable');
        setNarrativeState('error');
        return;
      }
      setNarrative(data);
      setNarrativeState('done');
    } catch (err) {
      logger.warn('Admin narrative fetch failed:', err);
      setNarrativeState('error');
    }
  };

  const userName = user?.user_metadata?.first_name || user?.email?.split('@')[0] || 'Admin';
  const greeting = narrative?.greeting || `Good morning, ${userName}`;

  return (
    <div className="glass-card rounded-lg p-6 space-y-4">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2">
          <h2 className="text-lg font-semibold text-gray-900">{greeting}</h2>
          {/* P0-SEC: AI-generated content label for transparency */}
          {narrative?.greeting && (
            <span className="text-[10px] text-gray-500 bg-gray-100 px-2 py-0.5 rounded-full">
              AI-generated
            </span>
          )}
        </div>
        <span className="text-xs text-gray-400">
          {narrative?.generatedAt
            ? new Date(narrative.generatedAt).toLocaleTimeString('en-IN', {
                hour: '2-digit',
                minute: '2-digit',
              })
            : ''}
        </span>
      </div>

      {/* Stat cards — always rendered, independent of AI narrative */}
      {statsLoading ? (
        <div className="grid grid-cols-3 sm:grid-cols-6 gap-3 animate-pulse">
          {Array.from({ length: 6 }).map((_, i) => (
            <div key={i} className="h-20 bg-gray-200 rounded-lg" />
          ))}
        </div>
      ) : stats ? (
        <div className="grid grid-cols-3 sm:grid-cols-6 gap-3">
          {STAT_CARDS.map((card) => {
            const value = stats[card.key] ?? 0;
            const Icon = card.icon;
            return (
              <Link
                key={card.key}
                to={card.link}
                data-testid={`stat-card-${card.key}`}
                className={`
                  rounded-lg border ${card.border} ${card.bg} ${card.hover}
                  p-3 text-center transition-all duration-150 cursor-pointer
                  hover:shadow-sm active:scale-[0.98]
                `}
                title={`View ${card.label}`}
              >
                <div className="flex items-center justify-center mb-1.5">
                  <Icon className={`w-4 h-4 ${card.color}`} />
                </div>
                <div className={`text-2xl font-bold ${card.color}`}>{value}</div>
                <div className="text-xs text-gray-600 font-medium mt-0.5">{card.label}</div>
              </Link>
            );
          })}
        </div>
      ) : null}

      {/* Briefing banners — generated client-side from real stats so numbers always match the cards above */}
      {!statsLoading && stats && (
        <div className="space-y-2">
          {stats.newThisWeek > 0 && (
            <div className="rounded-lg border border-green-200 bg-green-50 px-4 py-3 flex items-start gap-3">
              <span className="text-base mt-0.5">✅</span>
              <div className="flex-1 min-w-0">
                <p className="text-sm text-green-800">
                  <strong>{stats.newThisWeek}</strong> new {stats.newThisWeek === 1 ? 'user' : 'users'} this week!
                </p>
                <Link to="/admin/users" className="inline-block mt-1 text-xs font-medium text-indigo-600 hover:underline">
                  Review registrations →
                </Link>
              </div>
            </div>
          )}
          {stats.pendingJobs > 0 && (
            <div className="rounded-lg border border-amber-200 bg-amber-50 px-4 py-3 flex items-start gap-3">
              <span className="text-base mt-0.5">⚠️</span>
              <div className="flex-1 min-w-0">
                <p className="text-sm text-amber-800">
                  <strong>{stats.pendingJobs}</strong> pending {stats.pendingJobs === 1 ? 'job' : 'jobs'} need approval
                </p>
                <Link to="/admin/settings?tab=content&type=jobs&status=pending" className="inline-block mt-1 text-xs font-medium text-indigo-600 hover:underline">
                  Review and approve →
                </Link>
              </div>
            </div>
          )}
          {stats.pendingUsers > 0 && (
            <div className="rounded-lg border border-blue-200 bg-blue-50 px-4 py-3 flex items-start gap-3">
              <span className="text-base mt-0.5">💡</span>
              <div className="flex-1 min-w-0">
                <p className="text-sm text-blue-800">
                  <strong>{stats.pendingUsers}</strong> pending {stats.pendingUsers === 1 ? 'user' : 'users'} need review
                </p>
                <Link to="/admin/users?status=pending" className="inline-block mt-1 text-xs font-medium text-indigo-600 hover:underline">
                  View all →
                </Link>
              </div>
            </div>
          )}
          {stats.pendingUsers === 0 && stats.pendingJobs === 0 && stats.newThisWeek === 0 && (
            <div className="rounded-lg border border-gray-200 bg-gray-50 px-4 py-3">
              <p className="text-sm text-gray-500">All caught up! Nothing needs your attention right now.</p>
            </div>
          )}
        </div>
      )}

      {/* AI greeting source indicator */}
      {narrativeState === 'error' && (
        <div className="text-xs text-gray-400">
          AI greeting unavailable. Showing default greeting.
        </div>
      )}
    </div>
  );
}

