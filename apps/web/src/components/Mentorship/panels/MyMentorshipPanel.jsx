import React, { useMemo } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useMentorshipRoleContext } from '../../../hooks/useMentorshipRoleContext';
import MyMentorsPanel from './MyMentorsPanel';
import MyMenteesPanel from './MyMenteesPanel';
import clsx from 'clsx';

/**
 * FC-UI-11: Consolidated "My Mentorship" panel.
 * Combines "My Mentors" (mentee view) and "My Mentees" (mentor view)
 * into a single tab with internal sub-tabs.
 *
 * Sub-tab visibility:
 *   - Mentee-capable users (students, approved mentees): see "My Mentors"
 *   - Approved mentors: see "My Mentees"
 *   - Dual-role: see both
 */
export default function MyMentorshipPanel({ sub, highlightRelationshipId }) {
  const [searchParams, setSearchParams] = useSearchParams();
  const roleContext = useMentorshipRoleContext();

  const { isMenteeApproved, hasMentorProfile, mentorStatus, isStudent } = roleContext;
  const isApprovedMentor = hasMentorProfile && mentorStatus === 'approved';

  // Determine which sub-tabs are available
  const availableSubs = useMemo(() => {
    const subs = [];
    if (isMenteeApproved || isStudent) subs.push('mentors');
    if (isApprovedMentor) subs.push('mentees');
    return subs;
  }, [isMenteeApproved, isStudent, isApprovedMentor]);

  // Determine effective sub-tab
  const effectiveSub = useMemo(() => {
    if (availableSubs.includes(sub)) return sub;
    return availableSubs[0] || 'mentors';
  }, [sub, availableSubs]);

  const handleSubChange = (newSub) => {
    const next = new URLSearchParams(searchParams);
    next.set('mySub', newSub);
    setSearchParams(next, { replace: true });
  };

  // If only one sub-tab available, skip the sub-tab bar
  const showSubTabs = availableSubs.length > 1;

  return (
    <div className="space-y-4">
      {showSubTabs && (
        <div className="border-b border-slate-200">
          <nav
            className="flex gap-1 -mb-px"
            role="tablist"
            aria-label="My Mentorship sections"
          >
            {availableSubs.map((subKey) => {
              const label = subKey === 'mentors' ? 'My Mentors' : 'My Mentees';
              const isActive = effectiveSub === subKey;
              return (
                <button
                  key={subKey}
                  onClick={() => handleSubChange(subKey)}
                  role="tab"
                  aria-selected={isActive}
                  className={clsx(
                    'inline-flex items-center px-4 py-2 text-sm font-medium border-b-2 transition-colors',
                    isActive
                      ? 'border-ocean-600 text-ocean-700'
                      : 'border-transparent text-slate-500 hover:text-slate-700 hover:border-slate-300'
                  )}
                >
                  {label}
                </button>
              );
            })}
          </nav>
        </div>
      )}

      {/* Render the active sub-panel */}
      {effectiveSub === 'mentors' && (isMenteeApproved || isStudent) && (
        <div role="tabpanel">
          <MyMentorsPanel highlightRelationshipId={highlightRelationshipId} />
        </div>
      )}

      {effectiveSub === 'mentees' && isApprovedMentor && (
        <div role="tabpanel">
          <MyMenteesPanel highlightRelationshipId={highlightRelationshipId} />
        </div>
      )}

      {/* Edge case: no sub-tabs available (shouldn't happen due to tab guard) */}
      {availableSubs.length === 0 && (
        <div className="bg-white rounded-lg border border-slate-200 p-8 text-center">
          <p className="text-slate-600">
            You don't have any active mentorship relationships yet.
          </p>
          <p className="text-sm text-slate-500 mt-2">
            Visit Discover to find a mentor, or set up your mentor profile from the Mentorship Profile tab.
          </p>
        </div>
      )}
    </div>
  );
}
