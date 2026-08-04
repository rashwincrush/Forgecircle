import React from 'react';
import { SparklesIcon } from '@heroicons/react/24/outline';
import * as Tooltip from '@radix-ui/react-tooltip';

/**
 * AITransparencyBadge — small reusable pill that labels AI-generated content.
 *
 * Props:
 *   size         {string}  — 'sm' | 'md' (default 'sm')
 *   showTooltip  {boolean} — whether to show a Radix tooltip on hover/focus
 *   tooltipText  {string}  — explanation of how AI generated this content
 *   className    {string}  — extra classes for the pill
 *
 * Accessibility:
 *   role="status", aria-label="AI-generated content"
 *   Tooltip is keyboard-focusable and announced by screen readers.
 */
export default function AITransparencyBadge({
  size = 'sm',
  showTooltip = false,
  tooltipText = '',
  className = '',
}) {
  const sizeClasses =
    size === 'md'
      ? 'text-xs px-2.5 py-1 gap-1.5'
      : 'text-[10px] px-2 py-0.5 gap-1';

  const iconSize = size === 'md' ? 'h-3.5 w-3.5' : 'h-3 w-3';

  const pill = (
    <span
      role="status"
      aria-label="AI-generated content"
      className={`inline-flex items-center rounded-full font-medium ${sizeClasses} ${className}`}
      style={{
        backgroundColor: 'var(--fc-accent-soft)',
        color: 'var(--fc-accent-text)',
      }}
    >
      <SparklesIcon className={iconSize} aria-hidden="true" />
      AI-generated
    </span>
  );

  if (!showTooltip || !tooltipText) return pill;

  // Self-contained Radix tooltip — includes its own Provider so it works
  // anywhere without requiring a global <TooltipProvider> wrapper.
  return (
    <Tooltip.Provider delayDuration={200}>
      <Tooltip.Root>
        <Tooltip.Trigger asChild>
          <span
            tabIndex={0}
            className="inline-flex cursor-help outline-none focus-visible:ring-2 focus-visible:ring-[var(--fc-accent)] rounded-full"
          >
            {pill}
          </span>
        </Tooltip.Trigger>
        <Tooltip.Portal>
          <Tooltip.Content
            sideOffset={6}
            className="z-50 max-w-xs rounded-lg bg-[var(--fc-text-heading)] px-3 py-2 text-xs text-[var(--fc-text-on-primary)] shadow-lg"
          >
            {tooltipText}
            <Tooltip.Arrow className="fill-[var(--fc-text-heading)]" />
          </Tooltip.Content>
        </Tooltip.Portal>
      </Tooltip.Root>
    </Tooltip.Provider>
  );
}
