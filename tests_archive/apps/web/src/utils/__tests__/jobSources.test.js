/**
 * FC-014 P3: Unit tests for job source classification functions
 * FADOS V4 — @QAEngineer
 * Date: 2026-07-17
 *
 * Tests getOpportunitySource, getSourceType, getOpportunitySourceBadge, isReferralAvailable
 */

import {
  getOpportunitySource,
  getSourceType,
  getOpportunitySourceBadge,
  isReferralAvailable,
  isQuickLink,
  isInternal,
  coalesceAppUrl,
  isSafeExternalUrl,
} from '../jobs';

describe('getOpportunitySource', () => {
  it('returns "campus" when placement_drive_id is present', () => {
    expect(getOpportunitySource({ placement_drive_id: 'drive-1' })).toBe('campus');
  });

  it('returns "campus" even if job_origin is employer_posted (drive takes priority)', () => {
    expect(getOpportunitySource({ placement_drive_id: 'drive-1', job_origin: 'employer_posted' })).toBe('campus');
  });

  it('returns "alumni" when job_origin is alumni_shared', () => {
    expect(getOpportunitySource({ job_origin: 'alumni_shared' })).toBe('alumni');
  });

  it('returns "alumni" when shared_by_profile_id is present', () => {
    expect(getOpportunitySource({ shared_by_profile_id: 'profile-1' })).toBe('alumni');
  });

  it('returns "employer" when job_origin is employer_posted (no drive)', () => {
    expect(getOpportunitySource({ job_origin: 'employer_posted' })).toBe('employer');
  });

  it('returns "employer" when employer_owner_id is present (no drive)', () => {
    expect(getOpportunitySource({ employer_owner_id: 'owner-1' })).toBe('employer');
  });

  it('returns "unknown" for ambiguous/legacy records with no source metadata', () => {
    expect(getOpportunitySource({})).toBe('unknown');
    expect(getOpportunitySource({ title: 'Dev' })).toBe('unknown');
    expect(getOpportunitySource({ job_origin: null, shared_by_profile_id: null, employer_owner_id: null })).toBe('unknown');
  });

  it('returns "unknown" for null/undefined input', () => {
    expect(getOpportunitySource(null)).toBe('unknown');
    expect(getOpportunitySource(undefined)).toBe('unknown');
  });

  it('does NOT classify ambiguous job as employer (safety check)', () => {
    // Job with only application_url but no origin metadata should be unknown, not employer
    expect(getOpportunitySource({ application_url: 'https://example.com' })).toBe('unknown');
  });
});

describe('getSourceType', () => {
  it('returns "quick_link" when source_type is explicitly quick_link', () => {
    expect(getSourceType({ source_type: 'quick_link' })).toBe('quick_link');
  });

  it('returns "in_app" when source_type is explicitly in_app', () => {
    expect(getSourceType({ source_type: 'in_app' })).toBe('in_app');
  });

  it('returns "quick_link" when application_url is present and no source_type', () => {
    expect(getSourceType({ application_url: 'https://example.com' })).toBe('quick_link');
  });

  it('returns "quick_link" when external_url is present and no source_type', () => {
    expect(getSourceType({ external_url: 'https://example.com' })).toBe('quick_link');
  });

  it('returns "in_app" when no external URL and no source_type', () => {
    expect(getSourceType({ title: 'Dev' })).toBe('in_app');
  });

  it('returns "in_app" for null input', () => {
    expect(getSourceType(null)).toBe('in_app');
  });
});

describe('getOpportunitySourceBadge', () => {
  it('returns Campus Placement badge for campus source', () => {
    const badge = getOpportunitySourceBadge({ placement_drive_id: 'drive-1' });
    expect(badge.label).toBe('Campus Placement');
    expect(badge.className).toContain('purple');
  });

  it('returns Shared by Alumni badge for alumni source', () => {
    const badge = getOpportunitySourceBadge({ job_origin: 'alumni_shared' });
    expect(badge.label).toBe('Shared by Alumni');
    expect(badge.className).toContain('teal');
  });

  it('returns Verified Employer badge for employer source', () => {
    const badge = getOpportunitySourceBadge({ job_origin: 'employer_posted' });
    expect(badge.label).toBe('Verified Employer');
    expect(badge.className).toContain('blue');
  });

  it('returns Source pending verification badge for unknown source', () => {
    const badge = getOpportunitySourceBadge({});
    expect(badge.label).toBe('Source pending verification');
    expect(badge.className).toContain('gray');
  });

  it('returns "Source pending verification" badge for null input (treated as unknown)', () => {
    const badge = getOpportunitySourceBadge(null);
    expect(badge.label).toBe('Source pending verification');
    expect(badge.className).toContain('gray');
  });
});

describe('isReferralAvailable', () => {
  it('returns true when referral_available is true', () => {
    expect(isReferralAvailable({ referral_available: true })).toBe(true);
  });

  it('returns true when referral_contact_id is present', () => {
    expect(isReferralAvailable({ referral_contact_id: 'contact-1' })).toBe(true);
  });

  it('returns true when referral_status is "available"', () => {
    expect(isReferralAvailable({ referral_status: 'available' })).toBe(true);
  });

  it('returns false for alumni-shared job without explicit referral data', () => {
    // Being shared by alumni does NOT imply a referral is available
    expect(isReferralAvailable({ job_origin: 'alumni_shared' })).toBe(false);
  });

  it('returns false for null input', () => {
    expect(isReferralAvailable(null)).toBe(false);
  });

  it('returns false for empty object', () => {
    expect(isReferralAvailable({})).toBe(false);
  });
});

describe('isQuickLink / isInternal', () => {
  it('isQuickLink returns true when application_url present', () => {
    expect(isQuickLink({ application_url: 'https://example.com' })).toBe(true);
  });

  it('isQuickLink returns true when external_url present', () => {
    expect(isQuickLink({ external_url: 'https://example.com' })).toBe(true);
  });

  it('isQuickLink returns false for in-app jobs', () => {
    expect(isQuickLink({ title: 'Dev' })).toBe(false);
  });

  it('isInternal returns true for in-app jobs', () => {
    expect(isInternal({ title: 'Dev' })).toBe(true);
  });

  it('isInternal returns false for quick-link jobs', () => {
    expect(isInternal({ application_url: 'https://example.com' })).toBe(false);
  });
});

describe('coalesceAppUrl', () => {
  it('returns application_url when present', () => {
    expect(coalesceAppUrl({ application_url: 'https://a.com' })).toBe('https://a.com');
  });

  it('falls back to external_url', () => {
    expect(coalesceAppUrl({ external_url: 'https://b.com' })).toBe('https://b.com');
  });

  it('falls back to apply_url', () => {
    expect(coalesceAppUrl({ apply_url: 'https://c.com' })).toBe('https://c.com');
  });

  it('returns empty string for null input', () => {
    expect(coalesceAppUrl(null)).toBe('');
  });

  it('returns empty string when no URL fields present', () => {
    expect(coalesceAppUrl({ title: 'Dev' })).toBe('');
  });

  it('trims whitespace', () => {
    expect(coalesceAppUrl({ application_url: '  https://a.com  ' })).toBe('https://a.com');
  });
});

describe('isSafeExternalUrl', () => {
  it('returns true for https URLs', () => {
    expect(isSafeExternalUrl('https://example.com')).toBe(true);
  });

  it('returns true for http URLs', () => {
    expect(isSafeExternalUrl('http://example.com')).toBe(true);
  });

  it('returns false for javascript: URLs', () => {
    expect(isSafeExternalUrl('javascript:alert(1)')).toBe(false);
  });

  it('returns false for data: URLs', () => {
    expect(isSafeExternalUrl('data:text/html,<script>alert(1)</script>')).toBe(false);
  });

  it('returns false for null/empty input', () => {
    expect(isSafeExternalUrl(null)).toBe(false);
    expect(isSafeExternalUrl('')).toBe(false);
    expect(isSafeExternalUrl('   ')).toBe(false);
  });

  it('returns false for invalid URLs', () => {
    expect(isSafeExternalUrl('not-a-url')).toBe(false);
  });
});
