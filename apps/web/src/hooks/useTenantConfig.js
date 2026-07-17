/**
 * useTenantConfig — Backward-compatible re-export of the tenant hooks.
 *
 * The canonical implementation now lives in `contexts/TenantContext.js` so
 * layout components can consume tenant state from a provider (TenantProvider).
 * This file is kept to avoid breaking existing imports.
 */

export {
  useTenantConfig,
  useTenantPlan,
  DEFAULT_TENANT_ID,
} from '../contexts/TenantContext';
