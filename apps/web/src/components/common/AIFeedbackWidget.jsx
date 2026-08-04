import React, { useState } from 'react';
import { HandThumbUpIcon, HandThumbDownIcon } from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';

/**
 * AIFeedbackWidget — lets users give thumbs-up / thumbs-down feedback on
 * AI-generated output. On thumbs-down, a small text input appears for
 * the user to explain what was wrong.
 *
 * Props:
 *   featureName  {string} — e.g. "job-post-assistant" (used in console log)
 *   outputId     {string} — optional identifier for the specific AI output
 *   className    {string} — extra classes for the wrapper
 *
 * Accessibility:
 *   All buttons have aria-labels; the text input is labelled; the widget
 *   is fully keyboard navigable.
 */
export default function AIFeedbackWidget({
  featureName = 'ai-feature',
  outputId = '',
  className = '',
}) {
  const [feedback, setFeedback] = useState(null); // null | 'up' | 'down'
  const [showTextInput, setShowTextInput] = useState(false);
  const [comment, setComment] = useState('');
  const [submitted, setSubmitted] = useState(false);

  const handleThumbsUp = () => {
    setFeedback('up');
    setShowTextInput(false);
    setSubmitted(true);
    // eslint-disable-next-line no-console
    console.log('[AI Feedback]', { featureName, outputId, rating: 'up', comment: '' });
    toast.success('Thanks for your feedback!');
  };

  const handleThumbsDown = () => {
    setFeedback('down');
    setShowTextInput(true);
  };

  const handleSubmitComment = (e) => {
    e.preventDefault();
    setSubmitted(true);
    // eslint-disable-next-line no-console
    console.log('[AI Feedback]', {
      featureName,
      outputId,
      rating: 'down',
      comment: comment.trim(),
    });
    toast.success('Thanks for your feedback!');
  };

  if (submitted && feedback === 'up') {
    return (
      <p className={`text-xs text-slate-500 ${className}`} role="status">
        Thanks — you rated this positively.
      </p>
    );
  }

  if (submitted && feedback === 'down') {
    return (
      <p className={`text-xs text-slate-500 ${className}`} role="status">
        Thanks — your feedback helps us improve.
      </p>
    );
  }

  return (
    <div className={`flex flex-col gap-2 ${className}`}>
      <div className="flex items-center gap-2">
        <span className="text-xs text-slate-500">Was this helpful?</span>
        <button
          type="button"
          onClick={handleThumbsUp}
          aria-label="Rate AI output as helpful (thumbs up)"
          aria-pressed={feedback === 'up'}
          className={`inline-flex items-center justify-center rounded-md p-1.5 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-accent)] ${
            feedback === 'up'
              ? 'bg-emerald-100 text-emerald-700'
              : 'text-slate-400 hover:bg-slate-100 hover:text-slate-600'
          }`}
        >
          <HandThumbUpIcon className="h-4 w-4" aria-hidden="true" />
        </button>
        <button
          type="button"
          onClick={handleThumbsDown}
          aria-label="Rate AI output as not helpful (thumbs down)"
          aria-pressed={feedback === 'down'}
          className={`inline-flex items-center justify-center rounded-md p-1.5 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-accent)] ${
            feedback === 'down'
              ? 'bg-rose-100 text-rose-700'
              : 'text-slate-400 hover:bg-slate-100 hover:text-slate-600'
          }`}
        >
          <HandThumbDownIcon className="h-4 w-4" aria-hidden="true" />
        </button>
      </div>

      {showTextInput && (
        <form onSubmit={handleSubmitComment} className="flex flex-col gap-2">
          <label
            htmlFor={`ai-feedback-comment-${featureName}`}
            className="text-xs text-slate-500"
          >
            What was wrong?
          </label>
          <textarea
            id={`ai-feedback-comment-${featureName}`}
            value={comment}
            onChange={(e) => setComment(e.target.value)}
            rows={2}
            placeholder="Tell us what the AI got wrong…"
            className="w-full rounded-lg border border-slate-300 px-3 py-1.5 text-sm text-slate-700 placeholder:text-slate-400 focus:border-[var(--fc-accent)] focus:ring-2 focus:ring-[var(--fc-accent)] focus:outline-none resize-none"
          />
          <button
            type="submit"
            className="self-start rounded-lg bg-[var(--fc-text-heading)] px-3 py-1.5 text-xs font-medium text-[var(--fc-text-on-primary)] hover:bg-black transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-accent)] focus-visible:ring-offset-2"
          >
            Submit feedback
          </button>
        </form>
      )}
    </div>
  );
}
