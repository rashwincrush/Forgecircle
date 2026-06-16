/**
 * Support Actions — Unit Tests
 * FADOS V4 — @QAEngineer + @SecurityAudit + @SaaSArchitect
 * Date: 2026-06-16
 */

import { getActionsForRole, getActionById, ALL_ACTIONS } from '../supportActions';

describe('getActionsForRole', () => {
  it('returns global actions for alumni', () => {
    const actions = getActionsForRole('alumni');
    expect(actions.some((a) => a.id === 'report_bug')).toBe(true);
    expect(actions.some((a) => a.id === 'view_my_tickets')).toBe(true);
    expect(actions.some((a) => a.id === 'search_help')).toBe(true);
  });

  it('returns global actions for student', () => {
    const actions = getActionsForRole('student');
    expect(actions.some((a) => a.id === 'report_bug')).toBe(true);
    expect(actions.some((a) => a.id === 'ask_question')).toBe(true);
  });

  it('returns global actions for employer', () => {
    const actions = getActionsForRole('employer');
    expect(actions.some((a) => a.id === 'report_bug')).toBe(true);
  });

  it('returns admin actions for admin', () => {
    const actions = getActionsForRole('admin');
    expect(actions.some((a) => a.id === 'pending_approvals')).toBe(true);
    // Bugs & Issues tracker is super_admin only
    expect(actions.some((a) => a.id === 'open_bugs_tracker')).toBe(false);
  });

  it('returns super_admin actions for super_admin', () => {
    const actions = getActionsForRole('super_admin');
    expect(actions.some((a) => a.id === 'open_feedback_report')).toBe(true);
    expect(actions.some((a) => a.id === 'open_bugs_tracker')).toBe(true);
    expect(actions.some((a) => a.id === 'pending_approvals')).toBe(true);
  });

  it('filters by route context', () => {
    const actions = getActionsForRole('student', '/jobs');
    expect(actions.some((a) => a.id === 'my_job_applications')).toBe(true);
    expect(actions.some((a) => a.id === 'my_mentorship_requests_student')).toBe(false);
  });

  it('returns empty array for null role', () => {
    expect(getActionsForRole(null)).toEqual([]);
    expect(getActionsForRole(undefined)).toEqual([]);
  });

  it('does not return admin actions for alumni', () => {
    const actions = getActionsForRole('alumni');
    expect(actions.some((a) => a.id === 'open_support_queue')).toBe(false);
    expect(actions.some((a) => a.id === 'pending_approvals')).toBe(false);
  });

  it('has unique action IDs', () => {
    const ids = ALL_ACTIONS.map((a) => a.id);
    const uniqueIds = new Set(ids);
    expect(ids.length).toBe(uniqueIds.size);
  });

  it('every action has required fields', () => {
    ALL_ACTIONS.forEach((action) => {
      expect(action.id).toBeTruthy();
      expect(action.label).toBeTruthy();
      expect(action.roles).toBeInstanceOf(Array);
      expect(action.roles.length).toBeGreaterThan(0);
      expect(action.actionType).toMatch(/^(route|form|contact)$/);
    });
  });
});

describe('getActionById', () => {
  it('returns action for valid ID', () => {
    const action = getActionById('report_bug');
    expect(action).toBeDefined();
    expect(action.label).toBe('Report a Bug');
  });

  it('returns undefined for invalid ID', () => {
    expect(getActionById('nonexistent')).toBeUndefined();
  });

  it('returns undefined for empty string', () => {
    expect(getActionById('')).toBeUndefined();
  });
});
