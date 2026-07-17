import {
  ROLE_LABELS,
  ROLE_OPTIONS,
  isAdminLike,
  isAdmin,
  isEmployer,
  isRole,
  isPlacementStaff,
  PLACEMENT_STAFF_ROLES,
  getRoleHomePath,
} from '../roles';

describe('roles.js', () => {
  const ALL_ROLES = ['alumni', 'student', 'employer', 'admin', 'super_admin', 'placement_officer'];

  describe('ROLE_LABELS', () => {
    it('provides a human-readable label for every known role', () => {
      ALL_ROLES.forEach((role) => {
        expect(ROLE_LABELS[role]).toEqual(expect.any(String));
        expect(ROLE_LABELS[role].length).toBeGreaterThan(0);
      });
    });

    it('returns expected labels for specific roles', () => {
      expect(ROLE_LABELS.alumni).toBe('Alumni');
      expect(ROLE_LABELS.super_admin).toBe('Super Admin');
      expect(ROLE_LABELS.placement_officer).toBe('Placement Officer');
    });
  });

  describe('ROLE_OPTIONS', () => {
    it('is an array of {label, value} objects covering all roles', () => {
      expect(Array.isArray(ROLE_OPTIONS)).toBe(true);
      const values = ROLE_OPTIONS.map((o) => o.value);
      ALL_ROLES.forEach((role) => {
        expect(values).toContain(role);
      });
    });

    it('each option has a matching label from ROLE_LABELS', () => {
      ROLE_OPTIONS.forEach((opt) => {
        expect(opt).toEqual(expect.any(Object));
        expect(typeof opt.label).toBe('string');
        expect(typeof opt.value).toBe('string');
        expect(opt.label).toBe(ROLE_LABELS[opt.value]);
      });
    });

    it('includes placement_officer (invite-only but still listed)', () => {
      const values = ROLE_OPTIONS.map((o) => o.value);
      expect(values).toContain('placement_officer');
    });
  });

  describe('isAdminLike', () => {
    it('returns true for admin, super_admin, and placement_officer', () => {
      expect(isAdminLike('admin')).toBe(true);
      expect(isAdminLike('super_admin')).toBe(true);
      expect(isAdminLike('placement_officer')).toBe(true);
    });

    it('returns false for non-admin roles', () => {
      expect(isAdminLike('alumni')).toBe(false);
      expect(isAdminLike('student')).toBe(false);
      expect(isAdminLike('employer')).toBe(false);
    });

    it('returns false for null, undefined, and unknown roles', () => {
      expect(isAdminLike(null)).toBe(false);
      expect(isAdminLike(undefined)).toBe(false);
      expect(isAdminLike('')).toBe(false);
      expect(isAdminLike('root')).toBe(false);
    });
  });

  describe('isAdmin', () => {
    it('returns true for admin and super_admin only', () => {
      expect(isAdmin('admin')).toBe(true);
      expect(isAdmin('super_admin')).toBe(true);
    });

    it('returns false for placement_officer (not a full admin)', () => {
      expect(isAdmin('placement_officer')).toBe(false);
    });

    it('returns false for non-admin roles and falsy input', () => {
      expect(isAdmin('employer')).toBe(false);
      expect(isAdmin('student')).toBe(false);
      expect(isAdmin(null)).toBe(false);
      expect(isAdmin(undefined)).toBe(false);
    });
  });

  describe('isEmployer', () => {
    it('returns true only for employer', () => {
      expect(isEmployer('employer')).toBe(true);
    });

    it('returns false for every other role and falsy input', () => {
      ['alumni', 'student', 'admin', 'super_admin', 'placement_officer'].forEach((r) => {
        expect(isEmployer(r)).toBe(false);
      });
      expect(isEmployer(null)).toBe(false);
      expect(isEmployer(undefined)).toBe(false);
    });
  });

  describe('isRole', () => {
    it('returns true for every known role string', () => {
      ALL_ROLES.forEach((r) => {
        expect(isRole(r)).toBe(true);
      });
    });

    it('returns false for non-string values', () => {
      expect(isRole(123)).toBe(false);
      expect(isRole(null)).toBe(false);
      expect(isRole(undefined)).toBe(false);
      expect(isRole({ role: 'admin' })).toBe(false);
      expect(isRole(['admin'])).toBe(false);
    });

    it('returns false for unknown / attacker-supplied role strings', () => {
      expect(isRole('root')).toBe(false);
      expect(isRole('superuser')).toBe(false);
      expect(isRole('ADMIN')).toBe(false); // case-sensitive
      expect(isRole(' admin ')).toBe(false);
      expect(isRole('')).toBe(false);
    });
  });

  describe('isPlacementStaff', () => {
    it('matches PLACEMENT_STAFF_ROLES exactly', () => {
      PLACEMENT_STAFF_ROLES.forEach((r) => {
        expect(isPlacementStaff(r)).toBe(true);
      });
    });

    it('returns false for non-staff roles and falsy input', () => {
      expect(isPlacementStaff('alumni')).toBe(false);
      expect(isPlacementStaff('student')).toBe(false);
      expect(isPlacementStaff('employer')).toBe(false);
      expect(isPlacementStaff(null)).toBe(false);
      expect(isPlacementStaff(undefined)).toBe(false);
    });

    it('is consistent with isAdminLike', () => {
      ALL_ROLES.forEach((r) => {
        expect(isPlacementStaff(r)).toBe(isAdminLike(r));
      });
    });
  });

  describe('PLACEMENT_STAFF_ROLES', () => {
    it('contains admin, super_admin, and placement_officer', () => {
      expect(PLACEMENT_STAFF_ROLES).toEqual(
        expect.arrayContaining(['admin', 'super_admin', 'placement_officer'])
      );
    });

    it('does not contain student, alumni, or employer', () => {
      expect(PLACEMENT_STAFF_ROLES).not.toContain('student');
      expect(PLACEMENT_STAFF_ROLES).not.toContain('alumni');
      expect(PLACEMENT_STAFF_ROLES).not.toContain('employer');
    });
  });

  describe('getRoleHomePath', () => {
    it('returns a distinct dashboard path for each known role', () => {
      const paths = ALL_ROLES.map((r) => getRoleHomePath(r));
      // All paths should be unique per role
      expect(new Set(paths).size).toBe(ALL_ROLES.length);
      paths.forEach((p) => {
        expect(p.startsWith('/')).toBe(true);
        expect(p.endsWith('-dashboard')).toBe(true);
      });
    });

    it('returns expected paths for specific roles', () => {
      expect(getRoleHomePath('super_admin')).toBe('/super-admin-dashboard');
      expect(getRoleHomePath('admin')).toBe('/admin-dashboard');
      expect(getRoleHomePath('placement_officer')).toBe('/placement-dashboard');
      expect(getRoleHomePath('employer')).toBe('/employer-dashboard');
      expect(getRoleHomePath('student')).toBe('/student-dashboard');
      expect(getRoleHomePath('alumni')).toBe('/alumni-dashboard');
    });

    it('falls back to alumni dashboard for null/undefined/unknown roles', () => {
      expect(getRoleHomePath(null)).toBe('/alumni-dashboard');
      expect(getRoleHomePath(undefined)).toBe('/alumni-dashboard');
      expect(getRoleHomePath('unknown')).toBe('/alumni-dashboard');
      expect(getRoleHomePath('')).toBe('/alumni-dashboard');
    });
  });
});
