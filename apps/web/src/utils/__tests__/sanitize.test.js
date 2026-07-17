/* eslint-disable no-script-url -- Test file intentionally contains javascript: URLs to verify sanitizer rejects them */
import {
  escapeHtml,
  stripHtml,
  sanitizeText,
  sanitizeUrl,
  sanitizeJobDescription,
  truncateText,
  sanitizeSearchQuery,
} from '../sanitize';

describe('sanitize.js', () => {
  describe('escapeHtml', () => {
    it('escapes all HTML-special characters', () => {
      expect(escapeHtml('<script>alert("x")</script>')).toBe(
        '&lt;script&gt;alert(&quot;x&quot;)&lt;&#x2F;script&gt;'
      );
    });

    it('escapes &, <, >, ", \', /, `, =', () => {
      expect(escapeHtml('&<>"\'/`=')).toBe('&amp;&lt;&gt;&quot;&#39;&#x2F;&#x60;&#x3D;');
    });

    it('returns empty string for null, undefined, empty, or non-string input', () => {
      expect(escapeHtml(null)).toBe('');
      expect(escapeHtml(undefined)).toBe('');
      expect(escapeHtml('')).toBe('');
      expect(escapeHtml(123)).toBe('');
      expect(escapeHtml({})).toBe('');
    });

    it('leaves safe text unchanged', () => {
      expect(escapeHtml('Hello World')).toBe('Hello World');
    });
  });

  describe('stripHtml', () => {
    it('removes script tags and their content', () => {
      expect(stripHtml('<script>alert("bad")</script>safe')).toBe('safe');
    });

    it('removes style tags and their content', () => {
      expect(stripHtml('<style>body{color:red}</style>text')).toBe('text');
    });

    it('removes all other HTML tags but keeps inner text', () => {
      expect(stripHtml('<p>Hello <b>World</b></p>')).toBe('Hello World');
    });

    it('returns empty string for null, undefined, empty, or non-string input', () => {
      expect(stripHtml(null)).toBe('');
      expect(stripHtml(undefined)).toBe('');
      expect(stripHtml('')).toBe('');
      expect(stripHtml(123)).toBe('');
    });
  });

  describe('sanitizeText', () => {
    it('removes <script> tags and their content', () => {
      expect(sanitizeText('hello <script>alert(1)</script>world')).toBe('hello world');
    });

    it('removes inline event handlers (quoted and unquoted)', () => {
      expect(sanitizeText('<img src=x onerror="alert(1)">')).toBe('<img src=x >');
      expect(sanitizeText('<div onclick=alert(1)>x</div>')).toBe('<div >x</div>');
    });

    it('strips javascript: scheme', () => {
      expect(sanitizeText('javascript:alert(1)')).toBe('alert(1)');
    });

    it('strips data: and vbscript: schemes', () => {
      expect(sanitizeText('data:text/html,<script>')).toBe('text/html,<script>');
      expect(sanitizeText('vbscript:msgbox(1)')).toBe('msgbox(1)');
    });

    it('returns empty string for null, undefined, empty, or non-string input', () => {
      expect(sanitizeText(null)).toBe('');
      expect(sanitizeText(undefined)).toBe('');
      expect(sanitizeText('')).toBe('');
      expect(sanitizeText(123)).toBe('');
    });

    it('trims surrounding whitespace', () => {
      expect(sanitizeText('  hello  ')).toBe('hello');
    });

    it('leaves ordinary text intact', () => {
      expect(sanitizeText('Just a normal sentence.')).toBe('Just a normal sentence.');
    });
  });

  describe('sanitizeUrl', () => {
    it('returns valid:true with empty url for null/undefined/empty/non-string', () => {
      [null, undefined, '', '   '].forEach((v) => {
        expect(sanitizeUrl(v)).toEqual({ valid: true, url: '' });
      });
      expect(sanitizeUrl(123)).toEqual({ valid: true, url: '' });
    });

    it('accepts http and https URLs', () => {
      expect(sanitizeUrl('https://example.com')).toEqual({ valid: true, url: 'https://example.com' });
      expect(sanitizeUrl('http://example.com/path?q=1')).toEqual({
        valid: true,
        url: 'http://example.com/path?q=1',
      });
    });

    it('accepts mailto URLs by default', () => {
      expect(sanitizeUrl('mailto:user@example.com')).toEqual({
        valid: true,
        url: 'mailto:user@example.com',
      });
    });

    it('prepends https:// to schemeless URLs', () => {
      expect(sanitizeUrl('example.com')).toEqual({ valid: true, url: 'https://example.com' });
    });

    it('rejects javascript: URLs (case-insensitive) with an error', () => {
      const r = sanitizeUrl('javascript:alert(1)');
      expect(r.valid).toBe(false);
      expect(r.url).toBe('');
      expect(r.error).toMatch(/javascript:/i);
    });

    it('rejects data:, vbscript:, and file: URLs', () => {
      ['data:text/html,<x>', 'vbscript:msgbox(1)', 'file:///etc/passwd'].forEach((u) => {
        const r = sanitizeUrl(u);
        expect(r.valid).toBe(false);
        expect(r.error).toEqual(expect.any(String));
      });
    });

    it('rejects schemes not in allowedSchemes', () => {
      const r = sanitizeUrl('ftp://example.com', ['http', 'https']);
      expect(r.valid).toBe(false);
      expect(r.error).toMatch(/http, https/);
    });

    it('respects a custom allowedSchemes list', () => {
      expect(sanitizeUrl('ftp://files.example.com', ['ftp']).valid).toBe(true);
    });

    it('trims leading/trailing whitespace before validating', () => {
      expect(sanitizeUrl('  https://example.com  ')).toEqual({
        valid: true,
        url: 'https://example.com',
      });
    });
  });

  describe('sanitizeJobDescription', () => {
    it('returns empty string for null, undefined, empty, or non-string input', () => {
      expect(sanitizeJobDescription(null)).toBe('');
      expect(sanitizeJobDescription(undefined)).toBe('');
      expect(sanitizeJobDescription('')).toBe('');
      expect(sanitizeJobDescription(123)).toBe('');
    });

    it('preserves safe formatting tags', () => {
      const out = sanitizeJobDescription('<p>Hello <strong>World</strong></p>');
      expect(out).toContain('<p>');
      expect(out).toContain('<strong>');
      expect(out).toContain('Hello');
      expect(out).toContain('World');
    });

    it('strips <script> tags entirely (XSS)', () => {
      const out = sanitizeJobDescription('<p>ok</p><script>alert(1)</script>');
      expect(out.toLowerCase()).not.toContain('<script');
      expect(out.toLowerCase()).not.toContain('alert(1)');
      expect(out).toContain('ok');
    });

    it('strips dangerous event handler attributes (XSS)', () => {
      const out = sanitizeJobDescription('<p onclick="alert(1)">text</p>');
      expect(out.toLowerCase()).not.toContain('onclick');
      expect(out.toLowerCase()).not.toContain('alert');
      expect(out).toContain('text');
    });

    it('strips javascript: hrefs from anchor tags', () => {
      const out = sanitizeJobDescription('<a href="javascript:alert(1)">click</a>');
      expect(out.toLowerCase()).not.toContain('javascript:');
      expect(out).toContain('click');
    });

    it('removes disallowed tags but keeps safe inner text', () => {
      const out = sanitizeJobDescription('<iframe src="evil"></iframe><p>safe</p>');
      expect(out.toLowerCase()).not.toContain('<iframe');
      expect(out).toContain('safe');
    });
  });

  describe('truncateText', () => {
    it('returns empty string for null/undefined/empty/non-string', () => {
      expect(truncateText(null)).toBe('');
      expect(truncateText(undefined)).toBe('');
      expect(truncateText('')).toBe('');
      expect(truncateText(123)).toBe('');
    });

    it('returns text unchanged when within the limit', () => {
      expect(truncateText('short', 200)).toBe('short');
    });

    it('truncates long text and appends ellipsis', () => {
      const long = 'a'.repeat(300);
      const out = truncateText(long, 50);
      expect(out.length).toBeLessThanOrEqual(53); // 50 + '...'
      expect(out.endsWith('...')).toBe(true);
    });

    it('breaks at a word boundary when possible', () => {
      const long = 'word '.repeat(50); // words separated by spaces
      const out = truncateText(long, 30);
      expect(out.endsWith('...')).toBe(true);
      // Should not break in the middle of a word: the char before '...' must be a space
      // or the ellipsis follows a complete word (not a partial 'wor').
      expect(out.slice(0, -3)).not.toMatch(/wor$/);
    });
  });

  describe('sanitizeSearchQuery', () => {
    it('returns empty string for null/undefined/empty/non-string', () => {
      expect(sanitizeSearchQuery(null)).toBe('');
      expect(sanitizeSearchQuery(undefined)).toBe('');
      expect(sanitizeSearchQuery('')).toBe('');
      expect(sanitizeSearchQuery(123)).toBe('');
    });

    it('trims surrounding whitespace', () => {
      expect(sanitizeSearchQuery('  query  ')).toBe('query');
    });

    it('removes null bytes (injection defense)', () => {
      expect(sanitizeSearchQuery('foo\0bar')).toBe('foobar');
    });

    it('limits length to 200 characters', () => {
      const long = 'a'.repeat(500);
      expect(sanitizeSearchQuery(long).length).toBe(200);
    });

    it('preserves ordinary search text', () => {
      expect(sanitizeSearchQuery('software engineer')).toBe('software engineer');
    });

    it('does not mangle SQL-injection-looking input (defense in depth; Supabase parameterizes)', () => {
      // The function should not crash and should return trimmed, null-byte-free text.
      const q = "'; DROP TABLE users; --";
      const out = sanitizeSearchQuery(q);
      expect(out).toBe(q.trim());
      expect(out).not.toContain('\0');
    });
  });
});
