/**
 * SessionsPanel — Consolidated view for appointments, plans, and programs.
 * FC-UI-06: Merges three former tabs (Appointments, Plans, Programs) into one
 * "Sessions" tab with internal sub-navigation.
 *
 * Prototype alignment: Includes a visual mini-calendar above the sub-tabs
 * showing the current month with event indicators.
 *
 * Sub-tabs: Appointments | Plans | Programs
 * Uses URL ?sessionsSub=... for deep-linkable state.
 */
import React, { useState, useMemo } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '../../../utils/supabase';
import { useAuth } from '../../../contexts/AuthContext';
import {
  CalendarDaysIcon,
  ClipboardDocumentListIcon,
  SparklesIcon,
} from '@heroicons/react/24/outline';
import MentorshipAppointmentsPanel from './MentorshipAppointmentsPanel';
import MentorshipPlansPanel from './MentorshipPlansPanel';
import MentorshipProgramsPanel from './MentorshipProgramsPanel';

const SUB_TABS = [
  { key: 'appointments', label: 'Appointments', icon: CalendarDaysIcon },
  { key: 'plans', label: 'Plans', icon: ClipboardDocumentListIcon },
  { key: 'programs', label: 'Programs', icon: SparklesIcon },
];

// Visual mini-calendar matching the prototype's calendar grid pattern
function MiniCalendar() {
  const { user } = useAuth();
  const today = new Date();
  const [viewMonth, setViewMonth] = useState(today.getMonth());
  const [viewYear, setViewYear] = useState(today.getFullYear());

  // Fetch sessions for this month to mark event days
  const { data: sessions = [] } = useQuery({
    queryKey: ['sessions-calendar', user?.id, viewYear, viewMonth],
    queryFn: async () => {
      if (!user?.id) return [];
      const monthStart = new Date(viewYear, viewMonth, 1).toISOString();
      const monthEnd = new Date(viewYear, viewMonth + 1, 0, 23, 59, 59).toISOString();
      const { data, error } = await supabase
        .from('mentorship_requests')
        .select('scheduled_start_time')
        .eq('status', 'accepted')
        .eq('is_video_session_scheduled', true)
        .gte('scheduled_start_time', monthStart)
        .lte('scheduled_start_time', monthEnd)
        .or(`mentor_id.eq.${user.id},mentee_id.eq.${user.id}`);
      if (error) throw error;
      return data || [];
    },
    enabled: !!user?.id,
    staleTime: 60 * 1000,
  });

  const eventDays = useMemo(() => {
    const days = new Set();
    sessions.forEach((s) => {
      if (s.scheduled_start_time) {
        const d = new Date(s.scheduled_start_time);
        days.add(d.getDate());
      }
    });
    return days;
  }, [sessions]);

  const monthName = new Date(viewYear, viewMonth).toLocaleString('en-US', { month: 'long', year: 'numeric' });
  const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
  const firstDayOffset = new Date(viewYear, viewMonth, 1).getDay() - 1; // Mon=0
  const adjustedOffset = firstDayOffset < 0 ? 6 : firstDayOffset;
  const todayDate = today.getDate();
  const isCurrentMonth = today.getMonth() === viewMonth && today.getFullYear() === viewYear;

  const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  const cells = [];
  // Empty cells for offset
  for (let i = 0; i < adjustedOffset; i++) cells.push(null);
  // Day cells
  for (let d = 1; d <= daysInMonth; d++) {
    cells.push(d);
  }

  const prevMonth = () => {
    if (viewMonth === 0) { setViewMonth(11); setViewYear(viewYear - 1); }
    else setViewMonth(viewMonth - 1);
  };
  const nextMonth = () => {
    if (viewMonth === 11) { setViewMonth(0); setViewYear(viewYear + 1); }
    else setViewMonth(viewMonth + 1);
  };

  return (
    <div className="bg-white rounded-lg border border-slate-200 shadow-sm p-5">
      <div className="flex items-center justify-between mb-4">
        <h3 className="text-base font-semibold text-slate-900">{monthName}</h3>
        <div className="flex gap-1">
          <button onClick={prevMonth} className="w-7 h-7 rounded-md border border-slate-300 bg-white text-slate-600 hover:bg-slate-50 text-sm">‹</button>
          <button onClick={nextMonth} className="w-7 h-7 rounded-md border border-slate-300 bg-white text-slate-600 hover:bg-slate-50 text-sm">›</button>
        </div>
      </div>
      <div className="grid grid-cols-7 gap-1.5 text-center">
        {weekdays.map((wd, i) => (
          <span key={i} className="text-[10px] font-bold text-slate-400 h-7 flex items-center justify-center">{wd}</span>
        ))}
        {cells.map((day, i) => (
          <span
            key={i}
            className={`h-7 flex items-center justify-center text-xs rounded-full ${
              day === null
                ? ''
                : isCurrentMonth && day === todayDate
                  ? 'bg-ocean-600 text-white font-bold'
                  : eventDays.has(day)
                    ? 'ring-2 ring-inset ring-teal-500 text-teal-700 font-bold'
                    : 'text-slate-600 hover:bg-slate-100'
            }`}
          >
            {day || ''}
          </span>
        ))}
      </div>
    </div>
  );
}

export default function SessionsPanel() {
  const [searchParams, setSearchParams] = useSearchParams();
  const subParam = searchParams.get('sessionsSub');
  const activeSub = SUB_TABS.some((s) => s.key === subParam) ? subParam : 'appointments';

  const handleSubChange = (key) => {
    const next = new URLSearchParams(searchParams);
    next.set('sessionsSub', key);
    setSearchParams(next, { replace: true });
  };

  return (
    <div className="space-y-6">
      {/* Header — prototype eyebrow + section copy pattern */}
      <div className="flex items-start justify-between gap-3">
        <div>
          <p className="text-[11px] font-extrabold uppercase tracking-[0.12em] text-ocean-600 mb-1.5">Sessions and plans</p>
          <h2 className="text-xl font-bold text-slate-900">Your mentorship calendar</h2>
          <p className="text-sm text-slate-600 mt-1 max-w-2xl">
            Schedule, prepare, and record outcomes for every conversation.
          </p>
        </div>
      </div>

      {/* Mini calendar + sub-tabs layout (prototype session-layout pattern) */}
      <div className="grid grid-cols-1 lg:grid-cols-[300px_1fr] gap-4">
        {/* Visual calendar (prototype calendar-panel pattern) */}
        <div className="hidden lg:block">
          <MiniCalendar />
        </div>

        {/* Sub-tabs + content */}
        <div className="space-y-4">
          {/* Internal sub-tabs */}
          <div className="border-b border-slate-200">
            <nav className="flex gap-1 -mb-px overflow-x-auto" aria-label="Sessions sub-tabs">
              {SUB_TABS.map((s) => {
                const isActive = activeSub === s.key;
                const Icon = s.icon;
                return (
                  <button
                    key={s.key}
                    onClick={() => handleSubChange(s.key)}
                    className={`whitespace-nowrap inline-flex items-center gap-1.5 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
                      isActive
                        ? 'border-ocean-500 text-ocean-600'
                        : 'border-transparent text-slate-500 hover:text-slate-700 hover:border-slate-300'
                    }`}
                    aria-current={isActive ? 'page' : undefined}
                  >
                    <Icon className="w-4 h-4" />
                    {s.label}
                  </button>
                );
              })}
            </nav>
          </div>

          {/* Sub-panel content */}
          <div>
            {activeSub === 'appointments' && <MentorshipAppointmentsPanel />}
            {activeSub === 'plans' && <MentorshipPlansPanel />}
            {activeSub === 'programs' && <MentorshipProgramsPanel />}
          </div>
        </div>
      </div>
    </div>
  );
}
