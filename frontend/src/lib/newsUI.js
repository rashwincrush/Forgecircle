/**
 * News UI Helpers — Pure frontend presentation utilities
 * No API logic. No backend coupling.
 */

const CATEGORY_PALETTE = {
  default: { bg: 'bg-ocean-100', text: 'text-ocean-700', border: 'border-ocean-200', accent: 'bg-ocean-500', soft: 'bg-ocean-50' },
  'Events & Reunions': { bg: 'bg-purple-100', text: 'text-purple-700', border: 'border-purple-200', accent: 'bg-purple-500', soft: 'bg-purple-50' },
  'Institutional News': { bg: 'bg-emerald-100', text: 'text-emerald-700', border: 'border-emerald-200', accent: 'bg-emerald-500', soft: 'bg-emerald-50' },
  'Career & Jobs': { bg: 'bg-amber-100', text: 'text-amber-700', border: 'border-amber-200', accent: 'bg-amber-500', soft: 'bg-amber-50' },
  'Alumni Stories': { bg: 'bg-rose-100', text: 'text-rose-700', border: 'border-rose-200', accent: 'bg-rose-500', soft: 'bg-rose-50' },
  'Giving': { bg: 'bg-sky-100', text: 'text-sky-700', border: 'border-sky-200', accent: 'bg-sky-500', soft: 'bg-sky-50' },
};

export function getCategoryStyle(name) {
  if (!name) return CATEGORY_PALETTE.default;
  return CATEGORY_PALETTE[name] || CATEGORY_PALETTE.default;
}

export function estimateReadingTime(content) {
  if (!content) return 1;
  const text = content.replace(/<[^>]*>/g, ' ');
  const words = text.trim().split(/\s+/).filter(Boolean).length;
  return Math.max(1, Math.round(words / 200));
}

export function formatRelativeTime(dateString) {
  if (!dateString) return '';
  const date = new Date(dateString);
  const now = new Date();
  const seconds = Math.floor((now - date) / 1000);
  if (seconds < 60) return 'just now';
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `${minutes} min${minutes > 1 ? 's' : ''} ago`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours} hour${hours > 1 ? 's' : ''} ago`;
  const days = Math.floor(hours / 24);
  if (days < 7) return `${days} day${days > 1 ? 's' : ''} ago`;
  const weeks = Math.floor(days / 7);
  if (weeks < 4) return `${weeks} week${weeks > 1 ? 's' : ''} ago`;
  const months = Math.floor(days / 30);
  if (months < 12) return `${months} month${months > 1 ? 's' : ''} ago`;
  const years = Math.floor(days / 365);
  return `${years} year${years > 1 ? 's' : ''} ago`;
}

export function shimmer(baseColor = '#f3f4f6', highlightColor = '#e5e7eb') {
  return `linear-gradient(90deg, ${baseColor} 25%, ${highlightColor} 50%, ${baseColor} 75%)`;
}
