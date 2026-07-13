// Keep only duplicate-detection; social link values themselves are now free-text.
import { findDuplicateProvider } from '../socialLinks.validation';

describe('socialLinks.validation', () => {
  test('Duplicate prevention', () => {
    const dup = findDuplicateProvider({ linkedin: 'https://linkedin.com/in/foo', website: 'https://linkedin.com/in/foo' });
    expect(dup && dup.duplicate).toBe(true);
    const ok = findDuplicateProvider({ linkedin: 'https://linkedin.com/in/foo', website: 'https://example.org' });
    expect(ok).toBeNull();
  });

  test('No duplicate returns null', () => {
    const result = findDuplicateProvider({ linkedin: 'https://linkedin.com/in/foo', github: 'https://github.com/bar' });
    expect(result).toBeNull();
  });

  test('Empty links returns null', () => {
    const result = findDuplicateProvider({});
    expect(result).toBeNull();
  });

  test('Null links returns null', () => {
    const result = findDuplicateProvider(null);
    expect(result).toBeNull();
  });
});
