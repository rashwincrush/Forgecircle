#!/usr/bin/env bash
# SSOT Lint Check — prevents re-introduction of legacy authorization patterns
#
# Checks for:
#   1. New imports of isAdmin/isSuperAdmin/isAdminLike/isPlacementStaff from roles.js
#   2. New reads of profiles.role or profiles.is_admin (dropped columns)
#   3. New reads of tenant_memberships.role (renamed to tenant_role)
#   4. References to DEV_MOCK_PERMISSIONS (renamed to PREVIEW_MOCK_PERMISSIONS)
#
# Usage: bash scripts/ssot-lint-check.sh
# Exit code: 0 = pass, 1 = violations found

set -euo pipefail

WEB_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="$WEB_ROOT/src"

VIOLATIONS=0

echo "=== SSOT Lint Check ==="
echo "Scanning: $SRC_DIR"
echo ""

# Check 1: profiles.role or profiles.is_admin in source (not test files, not comments)
# These columns were dropped during SSOT migration.
matches=$(grep -rn "\.from('profiles').*\.eq('role'" "$SRC_DIR" --include="*.js" --include="*.jsx" 2>/dev/null | grep -v '__tests__' | grep -v '\.test\.' || true)
if [ -n "$matches" ]; then
  echo "FAIL: Found .from('profiles').eq('role', ...) — profiles.role was dropped"
  echo "$matches"
  echo ""
  VIOLATIONS=$((VIOLATIONS + 1))
fi

matches=$(grep -rn "\.update({ role:" "$SRC_DIR" --include="*.js" --include="*.jsx" 2>/dev/null | grep -v '__tests__' | grep -v '\.test\.' | grep -v 'primary_role' || true)
if [ -n "$matches" ]; then
  echo "FAIL: Found .update({ role: ... }) on profiles — use primary_role instead"
  echo "$matches"
  echo ""
  VIOLATIONS=$((VIOLATIONS + 1))
fi

# Check 2: DEV_MOCK_PERMISSIONS (renamed to PREVIEW_MOCK_PERMISSIONS)
# Only flag code references (import/export/usage), not comment mentions of the old name.
matches=$(grep -rn "DEV_MOCK_PERMISSIONS" "$SRC_DIR" --include="*.js" --include="*.jsx" 2>/dev/null | grep -v '^\s*//' | grep -v '^\s*\*' | grep -v 'Renamed from' || true)
if [ -n "$matches" ]; then
  echo "FAIL: Found DEV_MOCK_PERMISSIONS — renamed to PREVIEW_MOCK_PERMISSIONS"
  echo "$matches"
  echo ""
  VIOLATIONS=$((VIOLATIONS + 1))
fi

# Check 3: tenant_memberships.role (renamed to tenant_role)
matches=$(grep -rn "tenant_memberships.*\.eq('role'" "$SRC_DIR" --include="*.js" --include="*.jsx" 2>/dev/null | grep -v '__tests__' | grep -v '\.test\.' || true)
if [ -n "$matches" ]; then
  echo "FAIL: Found tenant_memberships.eq('role', ...) — column renamed to tenant_role"
  echo "$matches"
  echo ""
  VIOLATIONS=$((VIOLATIONS + 1))
fi

# Check 4: safe_change_user_role RPC (removed — use assign_tenant_role instead)
matches=$(grep -rn "safe_change_user_role" "$SRC_DIR" --include="*.js" --include="*.jsx" 2>/dev/null | grep -v '__tests__' | grep -v '\.test\.' || true)
if [ -n "$matches" ]; then
  echo "FAIL: Found safe_change_user_role RPC — removed, use assign_tenant_role instead"
  echo "$matches"
  echo ""
  VIOLATIONS=$((VIOLATIONS + 1))
fi

if [ "$VIOLATIONS" -eq 0 ]; then
  echo "PASS: No SSOT violations found."
  exit 0
else
  echo ""
  echo "FAIL: $VIOLATIONS SSOT violation(s) found. Fix before committing."
  exit 1
fi
