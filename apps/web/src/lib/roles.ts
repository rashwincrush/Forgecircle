// Re-export from utils/roles.js — the single source of truth for app roles.
// This file exists for backward compatibility with TS imports from '../../lib/roles'.
// Do not add new exports here; add them to utils/roles.js instead.
export type AppRole = 'alumni' | 'student' | 'employer' | 'admin' | 'super_admin' | 'placement_officer';

export {
  ROLE_LABELS,
  ROLE_OPTIONS,
  isAdminLike,
  isAdmin,
  isEmployer,
  isRole,
  isPlacementStaff,
  PLACEMENT_STAFF_ROLES,
  getRoleHomePath,
} from '../utils/roles';
