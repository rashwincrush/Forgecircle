import React, { useState } from 'react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';

const TONES = [
  { value: 'professional', label: 'Professional' },
  { value: 'friendly',     label: 'Friendly'     },
  { value: 'concise',      label: 'Concise'      },
  { value: 'confident',    label: 'Confident'    },
];

/**
 * ToneAssistant — drop-in component to rewrite any textarea content.
 * Props:
 *   value        {string}   — current textarea value
 *   onChange     {fn}       — called with new string when user accepts rewrite
 *   context      {string}   — 'message' | 'mentorship_request' (affects prompt framing)
 *   placeholder  {string}   — textarea placeholder
 *   rows         {number}   — textarea rows
 *   className    {string}   — extra classes for outer wrapper
 */
export default function ToneAssistant({
  value,
  onChange,
  context = 'message',
  placeholder = 'Write your message…',
  rows = 5,
  className = '',
  ariaLabel = 'Type a message',
}) {
  const { user } = useAuth();
  const isAiEnabled = useFeatureFlag('ai_features_enabled');
  const [tone, setTone] = useState('professional');
  const [state, setState] = useState('idle'); // idle | loading | done | error
  const [rewritten, setRewritten] = useState('');
  const [changesMade, setChangesMade] = useState('');

  const rewrite = async () => {
    if (!isAiEnabled) return;
    if (!value?.trim()) return;
    setState('loading');
    try {
      const { data, error } = await supabase.functions.invoke('tone-rewrite', {
        body: { text: value, tone, userId: user?.id, context },
      });
      if (error) throw error;
      if (data?.fallback) throw new Error(data.message);
      setRewritten(data.rewritten || '');
      setChangesMade(data.changesMade || '');
      setState('done');
    } catch {
      setState('error');
    }
  };

  const accept = () => {
    onChange(rewritten);
    setRewritten('');
    setChangesMade('');
    setState('idle');
  };

  const dismiss = () => {
    setRewritten('');
    setChangesMade('');
    setState('idle');
  };

  return (
    <div className={`space-y-2 ${className}`}>
      <textarea
        data-testid="message-input"
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        rows={rows}
        aria-label={ariaLabel}
        className="w-full border border-gray-300 rounded-lg px-3 py-2 text-sm resize-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
      />

      {/* Tone toolbar */}
      {isAiEnabled && (
        <div className="flex items-center gap-2 flex-wrap">
          <span className="text-xs text-gray-500">Say it better:</span>
          <div className="flex gap-1">
            {TONES.map((t) => (
              <button
                key={t.value}
                type="button"
                onClick={() => setTone(t.value)}
                className={`px-2 py-0.5 rounded-full text-xs border transition-colors ${
                  tone === t.value
                    ? 'bg-indigo-600 text-white border-indigo-600'
                    : 'bg-white text-gray-600 border-gray-300 hover:border-indigo-400'
                }`}
              >
                {t.label}
              </button>
            ))}
          </div>
          <button
            type="button"
            onClick={rewrite}
            disabled={!value?.trim() || state === 'loading'}
            className="ml-auto px-3 py-1 bg-indigo-50 border border-indigo-200 text-indigo-700 rounded-lg text-xs font-medium hover:bg-indigo-100 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
          >
            {state === 'loading' ? 'Rewriting…' : '✨ Rewrite'}
          </button>
        </div>
      )}

      {/* Suggestion */}
      {state === 'done' && rewritten && (
        <div className="rounded-lg bg-indigo-50 border border-indigo-200 p-3 space-y-2">
          <div className="flex items-start justify-between gap-2">
            <div className="flex items-center gap-2">
              <p className="text-xs font-semibold text-indigo-700">Suggested rewrite</p>
              <span className="text-[10px] text-gray-400 bg-gray-100 px-2 py-0.5 rounded-full">AI-generated — review before saving</span>
            </div>
            {changesMade && <p className="text-xs text-gray-500 italic">{changesMade}</p>}
          </div>
          <p className="text-sm text-gray-800 leading-relaxed">{rewritten}</p>
          <div className="flex gap-2">
            <button
              type="button"
              onClick={accept}
              className="px-3 py-1 bg-indigo-600 text-white rounded-lg text-xs font-medium hover:bg-indigo-700"
            >
              Use this
            </button>
            <button
              type="button"
              onClick={dismiss}
              className="px-3 py-1 border border-gray-300 text-gray-600 rounded-lg text-xs hover:bg-gray-50"
            >
              Keep mine
            </button>
          </div>
        </div>
      )}

      {state === 'error' && (
        <p className="text-xs text-amber-700">Could not rewrite. Your original text is fine.</p>
      )}
    </div>
  );
}
