import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { findMentorMatch } from '../../api/mentorship';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import AITransparencyBadge from '../common/AITransparencyBadge';

function getPhaseLabel(week) {
  if (week <= 4) return { label: 'Foundation', color: 'bg-emerald-100 text-emerald-700' };
  if (week <= 8) return { label: 'Growth', color: 'bg-blue-100 text-blue-700' };
  return { label: 'Achievement', color: 'bg-ocean-100 text-ocean-700' };
}

export default function MentorMatchCard() {
  const { user } = useAuth();
  const isMentorMatchAiEnabled = useFeatureFlag('mentor_match_ai_enabled');
  const navigate = useNavigate();
  const [state, setState] = useState('idle'); // idle | loading | done | no_match | error
  const [result, setResult] = useState(null);
  const [errorMsg, setErrorMsg] = useState('');
  const [expandedWeek, setExpandedWeek] = useState(null);

  const findMatch = async () => {
    if (!user?.id) return;
    if (!isMentorMatchAiEnabled) {
      setErrorMsg('AI mentor matching is not available on your current plan');
      setState('error');
      return;
    }
    setState('loading');
    setErrorMsg('');
    try {
      const data = await findMentorMatch(user.id);
      if (data?.fallback) {
        setErrorMsg(data.message || 'Mentor matching unavailable. Browse all mentors.');
        setState('error');
        return;
      }
      if (data?.noMatch) {
        setState('no_match');
        setErrorMsg(data.message || 'We are still finding your perfect mentor.');
        return;
      }
      setResult(data);
      setState('done');
    } catch (err) {
      setErrorMsg('Mentor matching unavailable. Browse all mentors.');
      setState('error');
    }
  };

  const toggleWeek = (week) => {
    setExpandedWeek(expandedWeek === week ? null : week);
  };

  if (state === 'idle') {
    return (
      <div className="bg-gradient-to-br from-ocean-50 to-ocean-100 border border-ocean-200 rounded-xl p-6 text-center space-y-3">
        <div className="text-3xl">🎯</div>
        <h3 className="text-base font-semibold text-gray-900">AI Mentor Match</h3>
        <p className="text-sm text-gray-600">
          Let our AI find the best mentor from the alumni community and build a personalised 12-week growth plan for you.
        </p>
        <button
          onClick={findMatch}
          className="w-full px-4 py-2 bg-ocean-500 text-white rounded-lg text-sm font-medium hover:bg-ocean-600 transition-colors"
        >
          Find My Perfect Mentor
        </button>
        <button
          onClick={() => navigate('/mentorship?tab=discover')}
          className="w-full px-4 py-2 border border-gray-300 text-gray-700 rounded-lg text-sm hover:bg-gray-50 transition-colors"
        >
          Browse all mentors
        </button>
      </div>
    );
  }

  if (state === 'loading') {
    return (
      <div className="bg-ocean-50 border border-ocean-200 rounded-xl p-6 text-center animate-pulse">
        <p className="text-sm text-ocean-700 font-medium">Finding your perfect mentor…</p>
        <p className="text-xs text-ocean-500 mt-1">Analysing profiles and building your 12-week blueprint</p>
      </div>
    );
  }

  if (state === 'error' || state === 'no_match') {
    return (
      <div className="bg-slate-50 border border-slate-200 rounded-xl p-4 space-y-3">
        <p className="text-sm text-slate-800">{errorMsg}</p>
        <div className="flex gap-2">
          <button onClick={() => setState('idle')} className="flex-1 px-3 py-2 border border-gray-300 text-gray-700 rounded-lg text-xs hover:bg-gray-50">Try again</button>
          <button onClick={() => navigate('/mentorship?tab=discover')} className="flex-1 px-3 py-2 bg-ocean-500 text-white rounded-lg text-xs hover:bg-ocean-600">Browse mentors</button>
        </div>
      </div>
    );
  }

  if (!result) return null;

  return (
    <div className="bg-white border border-ocean-200 border-l-4 border-l-ocean-600 rounded-xl p-5 space-y-4 shadow-sm">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <div className="flex items-center gap-2">
            <h3 className="text-sm font-semibold text-gray-900">Your AI Mentor Match</h3>
            <AITransparencyBadge
              showTooltip
              tooltipText="Mentor matches are AI-recommended based on your profile and interests."
            />
          </div>
          {result.mentorName && (
            <p className="text-xs text-gray-500">{result.mentorName} · {result.mentorHeadline || 'Alumni Mentor'}</p>
          )}
        </div>
        <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-ocean-100 text-ocean-700">
          {result.compatibilityScore || result.matchScore || 0}% match
        </span>
      </div>

      {result.matchReason && (
        <div className="bg-ocean-50 rounded-lg p-3">
          <p className="text-sm text-gray-700">{result.matchReason}</p>
        </div>
      )}

      {/* 12-Week Plan Accordion */}
      {result.twelveWeekPlan?.length > 0 && (
        <div>
          <p className="text-xs font-semibold text-gray-700 mb-2">12-Week Blueprint</p>
          <div className="space-y-1 max-h-64 overflow-y-auto pr-1">
            {result.twelveWeekPlan.map((w) => {
              const phase = getPhaseLabel(w.week);
              const isExpanded = expandedWeek === w.week;
              return (
                <div key={w.week} className="border border-gray-200 rounded-lg overflow-hidden">
                  <button
                    onClick={() => toggleWeek(w.week)}
                    className="w-full flex items-center justify-between px-3 py-2 bg-gray-50 hover:bg-gray-100 transition-colors text-left"
                  >
                    <div className="flex items-center gap-2">
                      <span className={`text-[10px] px-1.5 py-0.5 rounded font-medium ${phase.color}`}>{phase.label}</span>
                      <span className="text-xs font-medium text-gray-800">Week {w.week}: {w.topic}</span>
                    </div>
                    <svg className={`w-4 h-4 text-gray-500 transition-transform ${isExpanded ? 'rotate-180' : ''}`} fill="none" stroke="currentColor" viewBox="0 0 24 24">
                      <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M19 9l-7 7-7-7" />
                    </svg>
                  </button>
                  {isExpanded && (
                    <div className="px-3 py-2 bg-white">
                      {w.milestone && (
                        <p className="text-xs text-gray-600 mb-2"><span className="font-medium">🎯 Milestone:</span> {w.milestone}</p>
                      )}
                      {w.suggestedQuestions?.length > 0 && (
                        <div>
                          <p className="text-[10px] font-medium text-gray-500 uppercase tracking-wide mb-1">Suggested Questions</p>
                          <ul className="space-y-1">
                            {w.suggestedQuestions.map((q, i) => (
                              <li key={i} className="text-xs text-gray-600 flex gap-1.5">
                                <span className="text-ocean-400">•</span>
                                <span>{q}</span>
                              </li>
                            ))}
                          </ul>
                        </div>
                      )}
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* Conversation Starters */}
      {result.conversationStarters?.length > 0 && (
        <div>
          <p className="text-xs font-semibold text-gray-700 mb-1">Conversation Starters</p>
          <ul className="space-y-1">
            {result.conversationStarters.slice(0, 2).map((s, i) => (
              <li key={i} className="text-xs text-gray-600 flex gap-1">
                <span className="text-ocean-400">"</span>
                <span className="italic">{s}</span>
                <span className="text-ocean-400">"</span>
              </li>
            ))}
          </ul>
        </div>
      )}

      {/* Actions */}
      <div className="flex gap-2 pt-2 border-t border-gray-100">
        <button
          onClick={() => navigate(`/mentorship/mentor/${result.mentorId}`)}
          className="flex-1 px-4 py-2 bg-ocean-500 text-white rounded-lg text-sm font-medium hover:bg-ocean-600 transition-colors"
        >
          View Mentor Profile
        </button>
        <button
          onClick={() => setState('idle')}
          className="px-3 py-2 border border-gray-300 text-gray-600 rounded-lg text-sm hover:bg-gray-50"
        >
          Reset
        </button>
      </div>
    </div>
  );
}
