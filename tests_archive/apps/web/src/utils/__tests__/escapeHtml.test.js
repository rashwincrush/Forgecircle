/**
 * escapeHtml — Unit Tests
 * FADOS V4 — @SecurityAudit + @QAEngineer
 * Date: 2026-06-16
 */

import { escapeHtml, stripHtml } from '../escapeHtml';

describe('escapeHtml', () => {
  it('returns empty string for null/undefined', () => {
    expect(escapeHtml(null)).toBe('');
    expect(escapeHtml(undefined)).toBe('');
  });

  it('escapes script tags', () => {
    const input = '<script>alert("xss")</script>';
    expect(escapeHtml(input)).toBe('&lt;script&gt;alert(&quot;xss&quot;)&lt;/script&gt;');
  });

  it('escapes HTML entities', () => {
    const input = '<div class="test">A & B</div>';
    expect(escapeHtml(input)).toBe('&lt;div class=&quot;test&quot;&gt;A &amp; B&lt;/div&gt;');
  });

  it('returns plain text unchanged', () => {
    expect(escapeHtml('Hello World')).toBe('Hello World');
  });

  it('escapes angle brackets only', () => {
    expect(escapeHtml('5 < 10 > 3')).toBe('5 &lt; 10 &gt; 3');
  });
});

describe('stripHtml', () => {
  it('removes all HTML tags', () => {
    expect(stripHtml('<p>Hello</p>')).toBe('Hello');
    expect(stripHtml('<div><span>Text</span></div>')).toBe('Text');
  });

  it('returns plain text unchanged', () => {
    expect(stripHtml('No HTML here')).toBe('No HTML here');
  });

  it('handles nested tags', () => {
    expect(stripHtml('<a href="http://evil.com"><script>alert(1)</script></a>')).toBe('alert(1)');
  });

  it('returns empty string for null/undefined', () => {
    expect(stripHtml(null)).toBe('');
    expect(stripHtml(undefined)).toBe('');
  });
});
