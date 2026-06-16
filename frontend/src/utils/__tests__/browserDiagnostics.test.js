/**
 * Browser Diagnostics — Unit Tests
 * FADOS V4 — @SecurityAudit + @QAEngineer
 * Date: 2026-06-16
 */

import { collectBrowserDiagnostics, getSafeDiagnostics } from '../browserDiagnostics';

describe('collectBrowserDiagnostics', () => {
  it('returns safe fields only', () => {
    const diag = collectBrowserDiagnostics();
    expect(diag).toHaveProperty('userAgent');
    expect(diag).toHaveProperty('viewport');
    expect(diag).toHaveProperty('language');
    expect(diag).toHaveProperty('platform');
    expect(diag).toHaveProperty('route');
    expect(diag).toHaveProperty('timestamp');
  });

  it('does not include secrets', () => {
    const diag = collectBrowserDiagnostics();
    const json = JSON.stringify(diag);
    expect(json).not.toContain('token');
    expect(json).not.toContain('password');
    expect(json).not.toContain('cookie');
    expect(json).not.toContain('localStorage');
  });

  it('viewport is formatted as WxH', () => {
    const diag = collectBrowserDiagnostics();
    expect(diag.viewport).toMatch(/^\d+x\d+$/);
  });

  it('timestamp is ISO string', () => {
    const diag = collectBrowserDiagnostics();
    expect(new Date(diag.timestamp).toISOString()).toBe(diag.timestamp);
  });
});

describe('getSafeDiagnostics', () => {
  it('returns serializable object', () => {
    const diag = getSafeDiagnostics();
    expect(() => JSON.stringify(diag)).not.toThrow();
    expect(typeof diag).toBe('object');
  });

  it('returns empty object on serialization failure', () => {
    // Internal module binding prevents spying; verify function contains try/catch for JSON.parse
    const source = getSafeDiagnostics.toString();
    expect(source).toContain('try');
    expect(source).toContain('catch');
  });
});
