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

const STAT_CARDS = [
  {
    key: 'alumniCount',
    label: 'Alumni',
    icon: GraduationCap,
    color: 'text-blue-600',
    bg: 'bg-blue-50',
    border: 'border-blue-200',
    hover: 'hover:border-blue-300 hover:bg-blue-100',
    link: '/admin/settings?tab=users',
  },
  {
    key: 'studentCount',
    label: 'Students',
    icon: Users,
    color: 'text-green-600',
    bg: 'bg-green-50',
    border: 'border-green-200',
    hover: 'hover:border-green-300 hover:bg-green-100',
    link: '/admin/settings?tab=users',
  },
  {
    key: 'pendingUsers',
    label: 'Pending Users',
    icon: Clock,
    color: 'text-amber-600',
    bg: 'bg-amber-50',
    border: 'border-amber-200',
    hover: 'hover:border-amber-300 hover:bg-amber-100',
    link: '/admin/settings?tab=users',
  },
  {
    key: 'pendingJobs',
    label: 'Pending Jobs',
    icon: Briefcase,
    color: 'text-red-600',
    bg: 'bg-red-50',
    border: 'border-red-200',
    hover: 'hover:border-red-300 hover:bg-red-100',
    link: '/admin/jobs',
  },
  {
    key: 'eventsThisMonth',
    label: 'Events',
    icon: CalendarDays,
    color: 'text-purple-600',
    bg: 'bg-purple-50',
    border: 'border-purple-200',
    hover: 'hover:border-purple-300 hover:bg-purple-100',
    link: '/admin/events',
  },
  {
    key: 'newThisWeek',
    label: 'New This Week',
    icon: TrendingUp,
    color: 'text-indigo-600',
    bg: 'bg-indigo-50',
    border: 'border-indigo-200',
    hover: 'hover:border-indigo-300 hover:bg-indigo-100',
    link: '/admin/settings?tab=users',
  },
];

const TYPE_STYLES = {
  positive: { bg: 'bg-green-50', border: 'border-green-200', icon: '✅', text: 'text-green-800' },
  warning:  { bg: 'bg-amber-50',  border: 'border-amber-200',  icon: '⚠️', text: 'text-amber-800'  },
  insight:  { bg: 'bg-blue-50',   border: 'border-blue-200',   icon: '💡', text: 'text-blue-800'   },
};

export default function AdminNarrativeCard() {
  const { user } = useAuth();
  const [state, setState] = useState('loading');
  const [narrative, setNarrative] = useState(null);

  useEffect(() => {
    if (!user?.id) return;
    fetchNarrative();
  }, [user?.id]);

  const fetchNarrative = async () => {
    setState('loading');
    try {
      const { data, error } = await supabase.functions.invoke('admin-narrative', {
        body: { adminId: user.id },
      });
      if (error) throw error;
      if (data?.fallback || data?.error) throw new Error(data.message || 'Narrative unavailable');
      setNarrative(data);
      setState('done');
    } catch {
      setState('error');
    }
  };

  if (state === 'loading') {
    return (
      <div className="glass-card rounded-lg p-6 animate-pulse space-y-4">
        <div className="h-5 bg-gray-200 rounded w-1/3" />
        <div className="grid grid-cols-3 sm:grid-cols-6 gap-3">
          {Array.from({ length: 6 }).map((_, i) => (
            <div key={i} className="h-20 bg-gray-200 rounded-lg" />
          ))}
        </div>
        <div className="h-12 bg-gray-200 rounded w-full" />
        <div className="h-12 bg-gray-200 rounded w-full" />
      </div>
    );
  }

  if (state === 'error' || !narrative) {
    return null;
  }

  const stats = narrative.stats || {};
  const hasStats = Object.keys(stats).length > 0;
  const userName = user?.user_metadata?.first_name || user?.email?.split('@')[0] || 'Admin';

  return (
    <div className="glass-card rounded-lg p-6 space-y-4">
      {/* Header with personalized greeting from backend */}
      <div className="flex items-center justify-between">
        <h2 className="text-lg font-semibold text-gray-900">
          {narrative.greeting || `Good morning, ${userName}`}
        </h2>
        <span className="text-xs text-gray-400">
          {narrative.generatedAt
            ? new Date(narrative.generatedAt).toLocaleTimeString('en-IN', {
                hour: '2-digit',
                minute: '2-digit',
              })
            : ''}
        </span>
      </div>

      {/* Real-time stat cards — clickable */}
      {hasStats && (
        <div className="grid grid-cols-3 sm:grid-cols-6 gap-3">
          {STAT_CARDS.map((card) => {
            const value = stats[card.key] ?? 0;
            const Icon = card.icon;
            return (
              <Link
                key={card.key}
                to={card.link}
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
      )}

      {/* AI-generated narrative sections (contextual insights) */}
      {Array.isArray(narrative.sections) && narrative.sections.length > 0 && (
        <div className="space-y-2">
          {narrative.sections.map((section, i) => {
            const style = TYPE_STYLES[section.type] || TYPE_STYLES.insight;
            return (
              <div
                key={i}
                className={`rounded-lg border ${style.border} ${style.bg} px-4 py-3 flex items-start gap-3`}
              >
                <span className="text-base mt-0.5">{style.icon}</span>
                <div className="flex-1 min-w-0">
                  <p className={`text-sm ${style.text}`}>{section.text}</p>
                  {section.cta && section.ctaLink && (
                    <Link
                      to={section.ctaLink}
                      className="inline-block mt-1 text-xs font-medium text-indigo-600 hover:underline"
                    >
                      {section.cta} →
                    </Link>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}

      <button
        onClick={fetchNarrative}
        className="text-xs text-gray-400 hover:text-gray-600 underline flex items-center gap-1"
      >
        Refresh briefing
      </button>
    </div>
  );
}
