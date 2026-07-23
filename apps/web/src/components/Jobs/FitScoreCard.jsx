import React, { useState } from 'react';
import PropTypes from 'prop-types';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { retryWithBackoff } from '../../utils/retryWithBackoff';
import { jobAnalytics } from '../../utils/jobAnalytics';

const TIERS = [
  { min: 80, label: 'Strong match', color: 'text-green-700', bg: 'bg-green-50', border: 'border-green-200', bar: 'bg-green-500' },
  { min: 55, label: 'Good match',   color: 'text-blue-700',  bg: 'bg-blue-50',  border: 'border-blue-200',  bar: 'bg-blue-500'  },
  { min: 0,  label: 'Potential',    color: 'text-amber-700', bg: 'bg-amber-50', border: 'border-amber-200', bar: 'bg-amber-500' },
];

function getTier(pct) {
  return TIERS.find((t) => pct >= t.min) || TIERS[TIERS.length - 1];
}

export default function FitScoreCard({ jobId }) {
  const { user } = useAuth();
  const isCareerFitEnabled = useFeatureFlag('career_fit_enabled');
  const [state, setState] = useState('idle'); // idle | loading | done | error
  const [result, setResult] = useState(null);
  const [errorMsg, setErrorMsg] = useState('');

  const analyse = async () => {
    if (!user?.id) return;
    if (!isCareerFitEnabled) {
      setErrorMsg('Career Fit analysis is not available on your current plan');
      setState('error');
      return;
    }
    setState('loading');
    setErrorMsg('');
    try {
      const { data, error } = await retryWithBackoff(
        () => supabase.functions.invoke('check-job-fit', {
          body: { jobId, userId: user.id },
        }),
        {
          maxRetries: 2,
          baseDelay: 600,
          shouldRetry: (err) => {
            // Don't retry auth errors
            if (err?.status === 401 || err?.status === 403) return false;
            // Retry rate limits, network errors, 5xx
            if (err?.status === 429) return true;
            if (err?.name === 'AbortError' || err?.name === 'TypeError') return true;
            if (err?.message && /network|timeout|fetch|failed/i.test(err.message)) return true;
            if (err?.status >= 500) return true;
            return false;
          },
        }
      );
      if (error) throw error;
      if (data?.fallback) {
        setErrorMsg(data.message || 'Could not analyse fit. You can still apply.');
        setState('error');
        return;
      }
      setResult(data);
      setState('done');
      jobAnalytics.fitScoreChecked(jobId, data?.matchPercentage);
    } catch (err) {
      setErrorMsg('Could not analyse fit. You can still apply.');
      setState('error');
    }
  };

  if (state === 'idle') {
    return (
      <button
        onClick={analyse}
        className="w-full flex items-center justify-center gap-2 px-4 py-2 bg-indigo-50 border border-indigo-200 text-indigo-700 rounded-lg text-sm font-medium hover:bg-indigo-100 transition-colors"
      >
        <span>✨</span> Check my fit for this role
      </button>
    );
  }

  if (state === 'loading') {
    return (
      <div className="w-full flex items-center justify-center gap-2 px-4 py-3 bg-indigo-50 border border-indigo-200 rounded-lg text-sm text-indigo-600 animate-pulse">
        Analysing your profile…
      </div>
    );
  }

  if (state === 'error') {
    return (
      <div className="text-xs text-amber-700 bg-amber-50 border border-amber-200 rounded-lg px-3 py-2">
        {errorMsg}
      </div>
    );
  }

  if (!result) return null;

  const pct = result.matchPercentage ?? 0;
  const tier = getTier(pct);

  return (
    <div className={`rounded-lg border ${tier.border} ${tier.bg} p-4 space-y-3`}>
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2">
          <span className={`text-sm font-semibold ${tier.color}`}>Career Fit Score</span>
          <span className="text-[10px] text-gray-400 bg-gray-100 px-2 py-0.5 rounded-full">AI-generated</span>
        </div>
        <span className={`text-xl font-bold ${tier.color}`}>{pct}%</span>
      </div>

      {/* Progress bar */}
      <div className="w-full h-2 bg-white rounded-full overflow-hidden">
        <div className={`h-2 rounded-full ${tier.bar} transition-all`} style={{ width: `${pct}%` }} />
      </div>

      <p className={`text-xs ${tier.color} font-medium`}>{tier.label}</p>

      {result.summary && (
        <p className="text-xs text-gray-600">{result.summary}</p>
      )}

      {result.matchedSkills?.length > 0 && (
        <div>
          <p className="text-xs font-semibold text-gray-700 mb-1">You have</p>
          <div className="flex flex-wrap gap-1">
            {result.matchedSkills.map((s) => (
              <span key={s} className="inline-block px-2 py-0.5 bg-green-100 text-green-800 text-xs rounded-full">{s}</span>
            ))}
          </div>
        </div>
      )}

      {result.missingSkills?.length > 0 && (
        <div>
          <p className="text-xs font-semibold text-gray-700 mb-1">Growth areas</p>
          <div className="flex flex-wrap gap-1">
            {result.missingSkills.map((s) => (
              <span key={s} className="inline-block px-2 py-0.5 bg-amber-100 text-amber-800 text-xs rounded-full">{s}</span>
            ))}
          </div>
        </div>
      )}

      {result.suggestedActions?.length > 0 && (
        <div>
          <p className="text-xs font-semibold text-gray-700 mb-1">Suggested actions</p>
          <ul className="space-y-0.5">
            {result.suggestedActions.map((a) => (
              <li key={a} className="text-xs text-gray-600 flex gap-1"><span>•</span><span>{a}</span></li>
            ))}
          </ul>
        </div>
      )}

      <button
        onClick={() => setState('idle')}
        className="text-xs text-gray-400 hover:text-gray-600 underline"
      >
        Reset
      </button>
    </div>
  );
}

FitScoreCard.propTypes = {
  jobId: PropTypes.string.isRequired,
};
