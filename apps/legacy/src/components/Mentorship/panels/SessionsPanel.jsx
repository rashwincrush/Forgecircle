/**
 * SessionsPanel — Consolidated view for appointments, plans, and programs.
 * FC-UI-06: Merges three former tabs (Appointments, Plans, Programs) into one
 * "Sessions" tab with internal sub-navigation.
 *
 * Sub-tabs: Appointments | Plans | Programs
 * Uses URL ?sessionsSub=... for deep-linkable state.
 */
import React, { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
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
      {/* Header */}
      <div>
        <h2 className="text-xl font-bold text-slate-900">Sessions</h2>
        <p className="text-sm text-slate-600 mt-1">
          Manage your appointments, mentorship plans, and programs.
        </p>
      </div>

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
  );
}
