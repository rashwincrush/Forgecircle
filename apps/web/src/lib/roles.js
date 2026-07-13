// Re-export from utils/roles.js — the single source of truth for app roles.
// This file exists for backward compatibility with imports from '../../lib/roles'.
// Do not add new exports here; add them to utils/roles.js instead.
export {
  ROLE_LABELS,
  ROLE_OPTIONS,
  isAdminLike,
  isAdmin,
  isEmployer,
  isRole,
  isPlacementStaff,
  getRoleHomePath,
} from '../utils/roles';
