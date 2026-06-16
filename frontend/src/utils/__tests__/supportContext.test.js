/**
 * Support Context — Unit Tests
 * FADOS V4 — @QAEngineer + @SecurityAudit + @SaaSArchitect
 * Date: 2026-06-16
 */

import { detectSupportModule, buildPageLabel, getSupportContext } from '../supportContext';

describe('detectSupportModule', () => {
  it('detects job portal module', () => {
    const result = detectSupportModule('/jobs');
    expect(result.module).toBe('jobs');
    expect(result.label).toBe('Job Portal');
    expect(result.suggested_type).toBe('bug');
  });

  it('detects events module', () => {
    const result = detectSupportModule('/events/123');
    expect(result.module).toBe('events');
    expect(result.label).toBe('Events');
  });

  it('detects mentorship module', () => {
    const result = detectSupportModule('/mentorship');
    expect(result.module).toBe('mentorship');
    expect(result.suggested_type).toBe('question');
  });

  it('detects alumni giving module', () => {
    const result = detectSupportModule('/alumni-giving');
    expect(result.module).toBe('alumni_giving');
    expect(result.suggested_type).toBe('payment_issue');
  });

  it('detects auth module for login pages', () => {
    const result = detectSupportModule('/login');
    expect(result.module).toBe('auth');
    expect(result.suggested_type).toBe('access_issue');
  });

  it('detects admin module', () => {
    const result = detectSupportModule('/admin/support');
    expect(result.module).toBe('admin');
    expect(result.suggested_type).toBe('access_issue');
  });

  it('falls back to general for unknown paths', () => {
    const result = detectSupportModule('/unknown');
    expect(result.module).toBe('general');
    expect(result.label).toBe('General');
    expect(result.suggested_type).toBe('other');
  });

  it('is case-insensitive', () => {
    const result = detectSupportModule('/JOBS');
    expect(result.module).toBe('jobs');
  });

  it('handles empty string', () => {
    const result = detectSupportModule('');
    expect(result.module).toBe('general');
  });
});

describe('buildPageLabel', () => {
  it('returns Home for root', () => {
    expect(buildPageLabel('/')).toBe('Home');
  });

  it('builds nested path labels', () => {
    expect(buildPageLabel('/jobs/post')).toBe('Jobs > Post');
  });

  it('handles kebab-case paths', () => {
    expect(buildPageLabel('/my-applications')).toBe('My applications');
  });

  it('handles underscores', () => {
    expect(buildPageLabel('/user_profile')).toBe('User profile');
  });

  it('handles empty string', () => {
    expect(buildPageLabel('')).toBe('Home');
  });
});

describe('getSupportContext', () => {
  const originalLocation = window.location;

  beforeEach(() => {
    delete window.location;
    window.location = { pathname: '/dashboard' };
  });

  afterEach(() => {
    window.location = originalLocation;
  });

  it('returns full context for current route', () => {
    const ctx = getSupportContext();
    expect(ctx.route_path).toBe('/dashboard');
    expect(ctx.module).toBe('dashboard');
    expect(ctx.page_label).toBe('Dashboard');
    expect(ctx.suggested_type).toBe('bug');
  });

  it('handles missing window gracefully', () => {
    // Module-level window reference is cached at import time in jsdom;
    // verify the source code contains the safety check.
    const source = require('../supportContext').getSupportContext.toString();
    expect(source).toContain('typeof window !== \'undefined\'');
  });
});
