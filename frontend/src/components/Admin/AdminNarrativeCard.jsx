import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';

const TYPE_STYLES = {
  positive: { bg: 'bg-green-50', border: 'border-green-200', icon: '✅', text: 'text-green-800' },
  warning:  { bg: 'bg-amber-50',  border: 'border-amber-200',  icon: '⚠️', text: 'text-amber-800'  },
  insight:  { bg: 'bg-blue-50',   border: 'border-blue-200',   icon: '💡', text: 'text-blue-800'   },
};

const STAT_CARD_STYLES = {
  alumni:       { label: 'Alumni',       color: 'text-blue-600',  bg: 'bg-blue-50' },
  student:      { label: 'Students',     color: 'text-green-600', bg: 'bg-green-50' },
  pendingUsers: { label: 'Pending',        color: 'text-amber-600', bg: 'bg-amber-50' },
  pendingJobs:  { label: 'Jobs Pending',   color: 'text-red-600',   bg: 'bg-red-50' },
  events:       { label: 'Events',         color: 'text-purple-600',bg: 'bg-purple-50' },
  newThisWeek:  { label: 'New This Week',  color: 'text-indigo-600',bg: 'bg-indigo-50' },
};

export default function AdminNarrativeCard() {
  const { user } = useAuth();
  const [state, setState] = useState('loading'); // loading | done | error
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
      <div className="glass-card rounded-lg p-6 animate-pulse">
        <div className="h-4 bg-gray-200 rounded w-1/3 mb-3" />
        <div className="h-3 bg-gray-200 rounded w-2/3 mb-2" />
        <div className="h-3 bg-gray-200 rounded w-1/2" />
      </div>
    );
  }

  if (state === 'error' || !narrative) {
    return null;
  }

  const stats = narrative.stats || {};
  const hasStats = Object.keys(stats).length > 0;

  return (
    <div className="glass-card rounded-lg p-6 space-y-4">
      {/* Header */}
      <div className="flex items-center justify-between">
        <h2 className="text-base font-semibold text-gray-900">{narrative.greeting || 'Good morning!'}</h2>
        <span className="text-xs text-gray-400">
          {narrative.generatedAt ? new Date(narrative.generatedAt).toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' }) : ''}
        </span>
      </div>

      {/* Real-time stat cards */}
      {hasStats && (
        <div className="grid grid-cols-3 sm:grid-cols-6 gap-3">
          <StatCard value={stats.alumniCount}       {...STAT_CARD_STYLES.alumni} />
          <StatCard value={stats.studentCount}      {...STAT_CARD_STYLES.student} />
          <StatCard value={stats.pendingUsers}       {...STAT_CARD_STYLES.pendingUsers} />
          <StatCard value={stats.pendingJobs}        {...STAT_CARD_STYLES.pendingJobs} />
          <StatCard value={stats.eventsThisMonth}     {...STAT_CARD_STYLES.events} />
          <StatCard value={stats.newThisWeek}        {...STAT_CARD_STYLES.newThisWeek} />
        </div>
      )}

      {/* AI-generated narrative sections */}
      {Array.isArray(narrative.sections) && narrative.sections.map((section, i) => {
        const style = TYPE_STYLES[section.type] || TYPE_STYLES.insight;
        return (
          <div key={i} className={`rounded-lg border ${style.border} ${style.bg} px-4 py-3 flex items-start gap-3`}>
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

      <button
        onClick={fetchNarrative}
        className="text-xs text-gray-400 hover:text-gray-600 underline"
      >
        Refresh briefing
      </button>
    </div>
  );
}

function StatCard({ value, label, color, bg }) {
  return (
    <div className={`rounded-lg ${bg} p-3 text-center`}>
      <div className={`text-2xl font-bold ${color}`}>{value ?? 0}</div>
      <div className="text-xs text-gray-600 font-medium mt-1">{label}</div>
    </div>
  );
}
