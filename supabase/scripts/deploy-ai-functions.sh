#!/usr/bin/env bash
# ─── ForgeCircle AI Edge Functions — Deployment Script ──────────────────────
# Deploys all 8 AI Edge Functions.
# Run set-ai-keys.sh FIRST to configure provider API keys.
#
# Usage:
#   1. Set keys:    bash supabase/scripts/set-ai-keys.sh
#   2. Deploy:      bash supabase/scripts/deploy-ai-functions.sh
#
# Prerequisites:
#   - Supabase CLI installed (npm install -g supabase)
#   - Logged in: supabase login
#   - Linked to project: supabase link --project-ref <your-ref>
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FUNCTIONS_DIR="$REPO_ROOT/supabase/functions"

echo "═══════════════════════════════════════════════════════════════"
echo "  ForgeCircle AI Edge Functions — Deployment"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# ─── Check prerequisites ────────────────────────────────────────────────────
if ! command -v supabase &> /dev/null; then
  echo "✗ Supabase CLI not found. Install it first:"
  echo "    npm install -g supabase"
  exit 1
fi

if ! supabase projects list &> /dev/null 2>&1; then
  echo "✗ Not logged in or no project linked."
  echo "    supabase login"
  echo "    supabase link --project-ref <your-project-ref>"
  exit 1
fi
echo "✓ Supabase CLI ready"
echo ""

# ─── Deploy all AI Edge Functions ───────────────────────────────────────────
echo "▶ Deploying 8 AI Edge Functions..."

AI_FUNCTIONS=(
  "check-job-fit"
  "find-mentor-match"
  "generate-profile"
  "generate-alert-suggestions"
  "admin-narrative"
  "tone-rewrite"
  "ai-job-post-assistant"
  "smart-digest-summary"
)

SUCCESS_COUNT=0
FAIL_COUNT=0

for func in "${AI_FUNCTIONS[@]}"; do
  echo "  Deploying $func..."
  if supabase functions deploy "$func" --no-verify-jwt 2>&1 | grep -q "Deployed\|deployed\|Function"; then
    echo "    ✓ $func deployed"
    SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
  else
    echo "    ✗ $func failed (check output above)"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  fi
done

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  Deployment Summary"
echo "═══════════════════════════════════════════════════════════════"
echo "  Functions deployed: $SUCCESS_COUNT/${#AI_FUNCTIONS[@]}"
echo "  Functions failed:   $FAIL_COUNT/${#AI_FUNCTIONS[@]}"
echo ""

if [ "$FAIL_COUNT" -gt 0 ]; then
  echo "  ⚠ Some functions failed. Check the output above."
  echo "  Common issues:"
  echo "    - Not logged in: supabase login"
  echo "    - Project not linked: supabase link --project-ref <ref>"
  exit 1
fi

echo "  ✓ All AI Edge Functions deployed successfully!"
echo ""
echo "  Next steps:"
echo "    1. Verify with smoke test: cd apps/web && npx playwright test tests/e2e/ai-edge-smoke.spec.ts"
echo "    2. Test from UI: Job Fit card, Mentor Match, Profile Genie, Tone Assistant, Admin Narrative, Notifications digest"
echo ""
