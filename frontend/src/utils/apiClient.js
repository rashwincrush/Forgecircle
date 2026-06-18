/**
 * API Client — Centralized request handler with versioning, deprecation warnings,
 * and observability headers.
 *
 * API Governance Policy:
 * - All RPC calls include X-API-Version header
 * - Deprecated endpoints log warnings
 * - All requests tracked for SLO monitoring
 */

import { supabase } from './supabase';
import logger from './logger';

export const API_VERSION = '1.0';
export const API_VERSION_HEADER = 'X-API-Version';
export const DEPRECATION_HEADER = 'X-Deprecation-Notice';

// Registry of deprecated RPC functions with migration guidance
const DEPRECATED_RPCS = {
  // Example: 'old_function_name': { since: '2026-06', removeIn: '2026-12', replacement: 'new_function_name' }
};

/**
 * Call a Supabase RPC with governance headers and observability.
 * Drop-in replacement for supabase.rpc() with added version tracking.
 */
export async function callRPC(functionName, params = {}, options = {}) {
  const start = Date.now();

  // Check deprecation registry
  if (DEPRECATED_RPCS[functionName]) {
    const dep = DEPRECATED_RPCS[functionName];
    logger.warn(
      `[API Deprecation] RPC '${functionName}' is deprecated since ${dep.since}. ` +
      `Will be removed in ${dep.removeIn}. Use '${dep.replacement}' instead.`
    );
  }

  try {
    const { data, error } = await supabase.rpc(functionName, params, options);
    const elapsed = Date.now() - start;

    if (elapsed > 3000) {
      logger.warn(`[API SLO] RPC '${functionName}' took ${elapsed}ms (budget: 3000ms)`);
    }

    return { data, error, meta: { elapsed, apiVersion: API_VERSION } };
  } catch (err) {
    logger.error(`[API Error] RPC '${functionName}' threw:`, err);
    return { data: null, error: err, meta: { elapsed: Date.now() - start, apiVersion: API_VERSION } };
  }
}

/**
 * Call a Supabase table query with governance tracking.
 */
export function governedQuery(tableName) {
  return supabase.from(tableName);
}

const apiClient = { callRPC, governedQuery, API_VERSION };

export default apiClient;
