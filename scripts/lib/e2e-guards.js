#!/usr/bin/env node
/**
 * Shared E2E safety guards for seed/cleanup scripts.
 *
 * Rules enforced:
 *   - Dry-run by default. No writes/deletes unless --apply is passed.
 *   - --apply requires E2E_TEST_MODE=true.
 *   - --apply requires a RUN_ID (via --run-id or RUN_ID env).
 *   - --apply against a Supabase URL requires a non-production-looking URL.
 *
 * This module does not perform any database operations. It only validates that
 * a caller has explicitly opted into test mode and scoping.
 */

const PRODUCTION_URL_PATTERNS = [
  /circle\.forgeash\.in/i,
  /forgeash\.in/i,
];

function isProductionLikeUrl(url) {
  return PRODUCTION_URL_PATTERNS.some((pattern) => pattern.test(url));
}

function parseArgs(argv) {
  const runIdIndex = argv.indexOf('--run-id');
  const runId = runIdIndex !== -1 ? argv[runIdIndex + 1] : undefined;
  const apply = argv.includes('--apply');
  return { runId, apply };
}

function getSupabaseUrl() {
  return (
    process.env.SUPABASE_URL ||
    process.env.E2E_SUPABASE_URL ||
    process.env.REACT_APP_SUPABASE_URL ||
    ''
  );
}

function validateE2EOperation({
  scriptName,
  argv,
  requireSupabaseUrl = false,
  actionDescription = 'operation',
}) {
  const { runId, apply } = parseArgs(argv);
  const effectiveRunId = runId || process.env.RUN_ID || 'none';

  if (!apply) {
    return {
      ok: true,
      mode: 'dry-run',
      apply: false,
      runId: effectiveRunId,
      message: `[${scriptName}] DRY-RUN. No ${actionDescription} will be performed. Pass --apply with E2E_TEST_MODE=true and --run-id to execute.`,
    };
  }

  if (process.env.E2E_TEST_MODE !== 'true') {
    return {
      ok: false,
      mode: 'refused',
      apply: true,
      runId: effectiveRunId,
      message: `[${scriptName}] REFUSED: --apply requires E2E_TEST_MODE=true.`,
    };
  }

  if (effectiveRunId === 'none') {
    return {
      ok: false,
      mode: 'refused',
      apply: true,
      runId: effectiveRunId,
      message: `[${scriptName}] REFUSED: --apply requires --run-id <id> or RUN_ID env.`,
    };
  }

  if (requireSupabaseUrl) {
    const supabaseUrl = getSupabaseUrl();
    if (!supabaseUrl) {
      return {
        ok: false,
        mode: 'refused',
        apply: true,
        runId: effectiveRunId,
        message: `[${scriptName}] REFUSED: --apply requires SUPABASE_URL, E2E_SUPABASE_URL, or REACT_APP_SUPABASE_URL.`,
      };
    }
    if (isProductionLikeUrl(supabaseUrl)) {
      return {
        ok: false,
        mode: 'refused',
        apply: true,
        runId: effectiveRunId,
        message: `[${scriptName}] REFUSED: target URL looks production-like: ${supabaseUrl}`,
      };
    }
  }

  return {
    ok: true,
    mode: 'apply',
    apply: true,
    runId: effectiveRunId,
    message: `[${scriptName}] APPLY mode accepted. Run ID: ${effectiveRunId}. Real ${actionDescription} implementation is not yet provided; exiting safely.`,
  };
}

function validateE2EEnv({
  scriptName,
  requireSupabaseUrl = false,
  actionDescription = 'operation',
}) {
  const runId = process.env.RUN_ID || process.env.E2E_RUN_ID || '';

  if (process.env.E2E_TEST_MODE !== 'true') {
    return {
      ok: false,
      mode: 'refused',
      runId: runId || 'none',
      message: `[${scriptName}] REFUSED: ${actionDescription} requires E2E_TEST_MODE=true.`,
    };
  }

  if (!runId) {
    return {
      ok: false,
      mode: 'refused',
      runId: 'none',
      message: `[${scriptName}] REFUSED: ${actionDescription} requires RUN_ID or E2E_RUN_ID env.`,
    };
  }

  if (requireSupabaseUrl) {
    const supabaseUrl = getSupabaseUrl();
    if (!supabaseUrl) {
      return {
        ok: false,
        mode: 'refused',
        runId,
        message: `[${scriptName}] REFUSED: ${actionDescription} requires SUPABASE_URL, E2E_SUPABASE_URL, or REACT_APP_SUPABASE_URL.`,
      };
    }
    if (isProductionLikeUrl(supabaseUrl)) {
      return {
        ok: false,
        mode: 'refused',
        runId,
        message: `[${scriptName}] REFUSED: target URL looks production-like: ${supabaseUrl}`,
      };
    }
  }

  return {
    ok: true,
    mode: 'apply',
    runId,
    message: `[${scriptName}] E2E env validated. Run ID: ${runId}.`,
  };
}

function exitWithStatus(result, exitIfApplyMissing = true) {
  if (result.apply && exitIfApplyMissing) {
    console.error(result.message);
    process.exit(1);
  }
  console.warn(result.message);
  process.exit(0);
}

module.exports = {
  isProductionLikeUrl,
  parseArgs,
  getSupabaseUrl,
  validateE2EOperation,
  validateE2EEnv,
  exitWithStatus,
};
