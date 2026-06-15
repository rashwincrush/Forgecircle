/**
 * Accessibility utilities for WCAG 2.2 AA compliance
 */

/**
 * Announce a message to screen readers via an ARIA live region.
 * Usage: announceToScreenReader('Message sent successfully');
 */
export function announceToScreenReader(message, priority = 'polite') {
  const el = document.createElement('div');
  el.setAttribute('aria-live', priority);
  el.setAttribute('aria-atomic', 'true');
  el.className = 'sr-only';
  document.body.appendChild(el);

  // Small delay ensures the element is in the DOM before text is set
  setTimeout(() => {
    el.textContent = message;
    setTimeout(() => {
      if (document.body.contains(el)) document.body.removeChild(el);
    }, 3000);
  }, 50);
}

/**
 * Trap focus within a modal/dialog for keyboard accessibility.
 * Returns cleanup function.
 */
export function trapFocus(containerEl) {
  const focusable = containerEl.querySelectorAll(
    'a[href], button:not([disabled]), textarea, input, select, [tabindex]:not([tabindex="-1"])'
  );
  const first = focusable[0];
  const last = focusable[focusable.length - 1];

  const handler = (e) => {
    if (e.key !== 'Tab') return;
    if (e.shiftKey) {
      if (document.activeElement === first) { e.preventDefault(); last?.focus(); }
    } else {
      if (document.activeElement === last) { e.preventDefault(); first?.focus(); }
    }
  };

  containerEl.addEventListener('keydown', handler);
  return () => containerEl.removeEventListener('keydown', handler);
}
