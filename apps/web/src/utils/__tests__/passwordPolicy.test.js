import { validatePassword, checkPasswordBreach } from '../passwordPolicy';

describe('passwordPolicy.js', () => {
  describe('validatePassword', () => {
    it('rejects passwords shorter than 12 characters', () => {
      const result = validatePassword('Short1!');
      expect(result.ok).toBe(false);
      expect(result.message).toMatch(/12 characters/i);
    });

    it('rejects empty or null passwords', () => {
      expect(validatePassword('').ok).toBe(false);
      expect(validatePassword(null).ok).toBe(false);
      expect(validatePassword(undefined).ok).toBe(false);
    });

    it('rejects passwords missing lowercase letters', () => {
      const result = validatePassword('ALLUPPER12345!');
      expect(result.ok).toBe(false);
      // Message lists all required character classes
      expect(result.message).toMatch(/abcdefghijklmnop/i);
    });

    it('rejects passwords missing uppercase letters', () => {
      const result = validatePassword('alllower12345!');
      expect(result.ok).toBe(false);
      expect(result.message).toMatch(/ABCDEFGH/i);
    });

    it('rejects passwords missing digits', () => {
      const result = validatePassword('NoDigitsHere!!');
      expect(result.ok).toBe(false);
      expect(result.message).toMatch(/0123456789/i);
    });

    it('rejects passwords missing symbols', () => {
      const result = validatePassword('NoSymbols12345');
      expect(result.ok).toBe(false);
      expect(result.message).toMatch(/!@#|character of each/i);
    });

    it('rejects passwords containing the email username', () => {
      const result = validatePassword('ashwin12345A!', 'ashwin@example.com');
      expect(result.ok).toBe(false);
      expect(result.message).toMatch(/email|username/i);
    });

    it('rejects passwords containing common words', () => {
      const result = validatePassword('password12345A!');
      expect(result.ok).toBe(false);
      expect(result.message).toMatch(/common/i);
    });

    it('accepts a strong password meeting all criteria', () => {
      const result = validatePassword('K7m#vP9nLx2Q', 'user@example.com');
      expect(result.ok).toBe(true);
    });

    it('accepts a strong password with symbols from the allowed set', () => {
      const result = validatePassword('MyP@ssw0rd!2026xyz', 'test@example.com');
      expect(result.ok).toBe(true);
    });
  });

  describe('checkPasswordBreach', () => {
    let mockFetch;

    beforeEach(() => {
      mockFetch = jest.fn();
      global.fetch = mockFetch;
      // jsdom does not provide crypto.subtle — mock it
      if (!global.crypto) global.crypto = {};
      if (!global.crypto.subtle) global.crypto.subtle = {};
      global.crypto.subtle.digest = jest.fn(async (_alg, buf) => {
        const text = new TextDecoder().decode(buf);
        // Deterministic fake hash: first 40 hex chars of a simple hash
        let h = 0;
        for (let i = 0; i < text.length; i++) h = ((h << 5) - h + text.charCodeAt(i)) | 0;
        const hex = Math.abs(h).toString(16).toUpperCase().padStart(8, '0').repeat(5).substring(0, 40);
        const arr = new Uint8Array(20);
        for (let i = 0; i < 20; i++) arr[i] = parseInt(hex.substring(i * 2, i * 2 + 2), 16);
        return arr.buffer;
      });
    });

    afterEach(() => {
      jest.restoreAllMocks();
    });

    it('returns breached:true for a known-breached password', async () => {
      // Compute the mock hash for "password" to know the suffix
      const { default: crypto } = {};
      const buf = new TextEncoder().encode('password');
      let h = 0;
      for (let i = 0; i < 'password'.length; i++) h = ((h << 5) - h + 'password'.charCodeAt(i)) | 0;
      const hex = Math.abs(h).toString(16).toUpperCase().padStart(8, '0').repeat(5).substring(0, 40);
      const suffix = hex.substring(5);
      mockFetch.mockResolvedValue({
        ok: true,
        text: async () => `${suffix}:3303003\n`,
      });
      const result = await checkPasswordBreach('password');
      expect(result.breached).toBe(true);
      expect(result.count).toBe(3303003);
    });

    it('returns breached:false when password is not in breach database', async () => {
      mockFetch.mockResolvedValue({
        ok: true,
        text: async () => 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA:1\n',
      });
      const result = await checkPasswordBreach('Zx9!qWeRtYuIoP#2026');
      expect(result.breached).toBe(false);
      expect(result.count).toBe(0);
    });

    it('returns warning when HIBP API is unavailable (non-ok response)', async () => {
      mockFetch.mockResolvedValue({ ok: false, text: async () => '' });
      const result = await checkPasswordBreach('SomePass123!');
      expect(result.breached).toBe(false);
      expect(result.warning).toBeDefined();
      expect(result.warning).toMatch(/unavailable|caution/i);
    });

    it('returns warning when fetch throws an error', async () => {
      mockFetch.mockRejectedValue(new Error('Network error'));
      const result = await checkPasswordBreach('SomePass123!');
      expect(result.breached).toBe(false);
      expect(result.warning).toBeDefined();
      expect(result.warning).toMatch(/failed|caution/i);
    });

    it('only sends the first 5 chars of SHA-1 hash to HIBP API (k-anonymity)', async () => {
      mockFetch.mockResolvedValue({
        ok: true,
        text: async () => '',
      });
      await checkPasswordBreach('TestPass123!');
      expect(mockFetch).toHaveBeenCalledTimes(1);
      const calledUrl = mockFetch.mock.calls[0][0];
      // URL should be https://api.pwnedpasswords.com/range/XXXXX (5 hex chars)
      expect(calledUrl).toMatch(/^https:\/\/api\.pwnedpasswords\.com\/range\/[A-F0-9]{5}$/);
    });
  });
});
