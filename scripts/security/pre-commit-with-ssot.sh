#!/bin/bash
# P1-SEC: Pre-commit secret scanning hook
# Install: cp scripts/security/pre-commit-secret-scan.sh .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
#
# Prevents accidental commits of secrets, API keys, and credentials

set -e

# File extensions to skip (binary, images, etc.)
SKIP_EXTENSIONS=(png jpg jpeg gif svg ico pdf doc docx xls xlsx zip tar gz lock)

# Get staged files
STAGED_FILES=$(git diff --cached --name-only --diff-filter=ACM)

FOUND_SECRETS=0

for file in $STAGED_FILES; do
  # Skip files in skip extensions
  ext="${file##*.}"
  skip=false
  for skip_ext in "${SKIP_EXTENSIONS[@]}"; do
    if [[ "$ext" == "$skip_ext" ]]; then
      skip=true
      break
    fi
  done
  if $skip; then
    continue
  fi

  # Skip .env.example files (they contain placeholders, not real secrets)
  if [[ "$file" == *".env.example" ]] || [[ "$file" == *".env.sample" ]]; then
    continue
  fi

  # Check if file exists (deleted files won't)
  if [[ ! -f "$file" ]]; then
    continue
  fi

  # Check for secret patterns in added lines
  while IFS= read -r line; do
    # Stripe keys, GitHub tokens, Google API keys, Slack tokens
    if echo "$line" | grep -qE 'sk_live_[0-9a-zA-Z]{20,}|sk_test_[0-9a-zA-Z]{20,}|ghp_[0-9a-zA-Z]{36}|AIza[0-9a-zA-Z_\-]{35}|xox[baprs]-[0-9a-zA-Z-]{10,}'; then
      echo "SECURITY ALERT: Potential secret found in $file"
      echo "  Line: $line"
      FOUND_SECRETS=$((FOUND_SECRETS + 1))
    fi
  done < <(git diff --cached -- "$file" | grep '^+' | grep -v '^+++')
done

if [[ $FOUND_SECRETS -gt 0 ]]; then
  echo ""
  echo "COMMIT BLOCKED: $FOUND_SECRETS potential secret(s) detected in staged changes."
  echo "Remove the secrets and try again. If this is a false positive, use --no-verify to bypass."
  exit 1
fi

# ============================================================================
# SSOT Lint Check — prevents re-introduction of legacy authorization patterns
# ============================================================================
# Only run if web source files are staged
WEB_STAGED=$(echo "$STAGED_FILES" | grep -E '^apps/web/src/.*\.(js|jsx)$' || true)
if [[ -n "$WEB_STAGED" ]]; then
  REPO_ROOT="$(git rev-parse --show-toplevel)"
  SSOT_CHECK="$REPO_ROOT/apps/web/scripts/ssot-lint-check.sh"
  if [[ -f "$SSOT_CHECK" ]]; then
    echo "Running SSOT lint check..."
    if ! bash "$SSOT_CHECK"; then
      echo ""
      echo "COMMIT BLOCKED: SSOT violations detected."
      echo "Fix the legacy patterns above or use --no-verify to bypass."
      exit 1
    fi
  fi
fi

exit 0
