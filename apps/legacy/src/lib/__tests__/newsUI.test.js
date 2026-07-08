/**
 * News UI Helpers — Unit Tests
 * FADOS V4 — @QAEngineer + @SecurityAudit
 * Date: 2026-06-16
 */

import { getCategoryStyle, estimateReadingTime, formatRelativeTime, shimmer } from '../newsUI';

describe('newsUI helpers', () => {
  describe('getCategoryStyle', () => {
    it('returns default style for unknown category', () => {
      const style = getCategoryStyle('Unknown Category');
      expect(style.bg).toBe('bg-ocean-100');
      expect(style.text).toBe('text-ocean-700');
    });

    it('returns exact style for known categories', () => {
      expect(getCategoryStyle('Events & Reunions').bg).toBe('bg-purple-100');
      expect(getCategoryStyle('Institutional News').bg).toBe('bg-emerald-100');
      expect(getCategoryStyle('Career & Jobs').bg).toBe('bg-amber-100');
      expect(getCategoryStyle('Alumni Stories').bg).toBe('bg-rose-100');
      expect(getCategoryStyle('Giving').bg).toBe('bg-sky-100');
    });

    it('returns default style for null/undefined', () => {
      expect(getCategoryStyle(null).bg).toBe('bg-ocean-100');
      expect(getCategoryStyle(undefined).bg).toBe('bg-ocean-100');
      expect(getCategoryStyle('').bg).toBe('bg-ocean-100');
    });
  });

  describe('estimateReadingTime', () => {
    it('returns 1 for empty content', () => {
      expect(estimateReadingTime('')).toBe(1);
      expect(estimateReadingTime(null)).toBe(1);
      expect(estimateReadingTime(undefined)).toBe(1);
    });

    it('returns 1 for short content (< 200 words)', () => {
      const words = Array(100).fill('word').join(' ');
      expect(estimateReadingTime(words)).toBe(1);
    });

    it('returns 2 for ~400 words', () => {
      const words = Array(400).fill('word').join(' ');
      expect(estimateReadingTime(words)).toBe(2);
    });

    it('strips HTML tags before counting', () => {
      const html = '<p>word '.repeat(100) + '</p>';
      expect(estimateReadingTime(html)).toBe(1);
    });

    it('rounds correctly', () => {
      const words = Array(300).fill('word').join(' ');
      expect(estimateReadingTime(words)).toBe(2);
    });
  });

  describe('formatRelativeTime', () => {
    it('returns empty string for null/undefined', () => {
      expect(formatRelativeTime(null)).toBe('');
      expect(formatRelativeTime(undefined)).toBe('');
    });

    it('returns "just now" for < 60 seconds', () => {
      const now = new Date().toISOString();
      expect(formatRelativeTime(now)).toBe('just now');
    });

    it('returns minutes for < 1 hour', () => {
      const date = new Date(Date.now() - 5 * 60 * 1000).toISOString();
      expect(formatRelativeTime(date)).toBe('5 mins ago');
    });

    it('returns hours for < 1 day', () => {
      const date = new Date(Date.now() - 3 * 60 * 60 * 1000).toISOString();
      expect(formatRelativeTime(date)).toBe('3 hours ago');
    });

    it('returns days for < 1 week', () => {
      const date = new Date(Date.now() - 2 * 24 * 60 * 60 * 1000).toISOString();
      expect(formatRelativeTime(date)).toBe('2 days ago');
    });

    it('returns weeks for < 1 month', () => {
      const date = new Date(Date.now() - 2 * 7 * 24 * 60 * 60 * 1000).toISOString();
      expect(formatRelativeTime(date)).toBe('2 weeks ago');
    });

    it('returns months for < 1 year', () => {
      const date = new Date(Date.now() - 2 * 30 * 24 * 60 * 60 * 1000).toISOString();
      expect(formatRelativeTime(date)).toBe('2 months ago');
    });

    it('returns years for >= 1 year', () => {
      const date = new Date(Date.now() - 2 * 365 * 24 * 60 * 60 * 1000).toISOString();
      expect(formatRelativeTime(date)).toBe('2 years ago');
    });
  });

  describe('shimmer', () => {
    it('returns default gradient', () => {
      const result = shimmer();
      expect(result).toContain('linear-gradient');
      expect(result).toContain('#f3f4f6');
      expect(result).toContain('#e5e7eb');
    });

    it('returns custom gradient when colors provided', () => {
      const result = shimmer('#111', '#222');
      expect(result).toContain('#111');
      expect(result).toContain('#222');
    });
  });
});
