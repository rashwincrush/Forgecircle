import React, { useState } from 'react';
import { toneRewrite } from '../../api/tone';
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
 *   ariaLabel    {string}   — aria-label for the textarea
 *   maxLength    {number}   — optional max character limit (enforces + shows count + inline error)
 *   id           {string}   — optional id for the textarea (used for aria-describedby)
 */
export default function ToneAssistant({
  value,
  onChange,
  context = 'message',
  placeholder = 'Write your message…',
  rows = 5,
  className = '',
  ariaLabel = 'Type a message',
  maxLength,
  id,
}) {
  const { user } = useAuth();
  const isAiEnabled = useFeatureFlag('ai_features_enabled');
  const [tone, setTone] = useState('professional');
  const [state, setState] = useState('idle'); // idle | loading | done | error
  const [rewritten, setRewritten] = useState('');
  const [changesMade, setChangesMade] = useState('');
  const [touched, setTouched] = useState(false);

  const limitError = maxLength && value.length > maxLength
    ? `Note must be at most ${maxLength} characters.`
    : '';

  const handleChange = (e) => {
    onChange(e.target.value);
  };

  const handleBlur = () => {
    setTouched(true);
  };

  const countId = id ? `${id}-count` : undefined;
  const errorId = id ? `${id}-error` : undefined;
  const describedBy = limitError && touched ? errorId : countId;

  const rewrite = async () => {
    if (!isAiEnabled) return;
    if (!value?.trim()) return;
    setState('loading');
    try {
      const data = await toneRewrite({ text: value, tone, userId: user?.id, context });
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
        onChange={handleChange}
        onBlur={handleBlur}
        placeholder={placeholder}
        rows={rows}
        maxLength={maxLength}
        aria-label={ariaLabel}
        aria-invalid={!!limitError}
        aria-describedby={describedBy}
        className={`w-full border rounded-lg px-3 py-2 text-sm resize-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent ${
          limitError ? 'border-red-400 ring-1 ring-red-400' : 'border-gray-300'
        }`}
      />
      {maxLength && (
        <p id={countId} className="text-xs text-gray-500">
          {value.length}/{maxLength}
        </p>
      )}
      {limitError && touched && (
        <p id={errorId} role="alert" className="text-xs text-red-600">
          {limitError}
        </p>
      )}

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
              <span className="text-[10px] text-gray-400 bg-gray-100 px-2 py-0.5 rounded-full" role="note" aria-label="This text was generated by AI — review before saving">AI-generated — review before saving</span>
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
        <p className="text-xs text-slate-700">Could not rewrite. Your original text is fine.</p>
      )}
    </div>
  );
}
