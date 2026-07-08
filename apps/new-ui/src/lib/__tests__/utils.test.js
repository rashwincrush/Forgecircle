import { cn } from '@/lib/utils';

describe('cn utility', () => {
  test('merges class names', () => {
    expect(cn('foo', 'bar')).toBe('foo bar');
  });

  test('handles empty strings', () => {
    expect(cn('foo', '', 'bar')).toBe('foo bar');
  });

  test('handles conditional classes', () => {
    expect(cn('base', true && 'active', false && 'inactive')).toBe('base active');
  });

  test('handles undefined and null', () => {
    expect(cn('base', undefined, null, 'end')).toBe('base end');
  });

  test('deduplicates via tailwind-merge', () => {
    expect(cn('px-2 py-1', 'px-4')).toBe('py-1 px-4');
  });

  test('handles no arguments', () => {
    expect(cn()).toBe('');
  });
});
