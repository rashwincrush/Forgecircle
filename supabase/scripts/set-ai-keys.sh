#!/usr/bin/env bash
# ─── ForgeCircle AI Provider Keys — Interactive Setter ───────────────────────
# Prompts for each API key one by one and sets it as a Supabase secret.
# You can skip any provider — the fallback chain handles missing keys.
#
# Usage:  bash supabase/scripts/set-ai-keys.sh
#
# Prerequisites:
#   - Supabase CLI installed (npm install -g supabase)
#   - Logged in: supabase login
#   - Linked to project: supabase link --project-ref <your-ref>
#
set -euo pipefail

# ─── Colors ─────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m' # No Color

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}  ForgeCircle AI Provider Keys — Interactive Setup${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  Fallback chain: ${GREEN}Groq${NC} → ${GREEN}OpenRouter${NC} → ${GREEN}Cerebras${NC} → ${GREEN}Together AI${NC}"
echo -e "  You need at least ${BOLD}one${NC} key. Others are optional (skip to add later)."
echo ""

# ─── Check prerequisites ────────────────────────────────────────────────────
if ! command -v supabase &> /dev/null; then
  echo -e "${RED}✗ Supabase CLI not found. Install it first:${NC}"
  echo "    npm install -g supabase"
  exit 1
fi

# Check if logged in / linked
if ! supabase projects list &> /dev/null 2>&1; then
  echo -e "${RED}✗ Not logged in or no project linked.${NC}"
  echo "    supabase login"
  echo "    supabase link --project-ref <your-project-ref>"
  exit 1
fi
echo -e "${GREEN}✓ Supabase CLI ready${NC}"
echo ""

# ─── Track what's been set ──────────────────────────────────────────────────
SET_COUNT=0

# ─── Helper: prompt and set a key ───────────────────────────────────────────
set_key() {
  local env_name="$1"
  local display_name="$2"
  local url="$3"
  local model="$4"
  local is_required="$5"

  echo -e "${CYAN}──────────────────────────────────────────────────────────${NC}"
  echo -e "${BOLD}${display_name}${NC}"
  echo -e "  Get key: ${url}"
  echo -e "  Model:   ${model}"
  if [ "$is_required" = "true" ]; then
    echo -e "  Status:  ${RED}required${NC}"
  else
    echo -e "  Status:  ${YELLOW}optional (press Enter to skip)${NC}"
  fi
  echo ""

  while true; do
    if [ "$is_required" = "true" ]; then
      echo -n "  Paste your ${display_name} API key: "
    else
      echo -n "  Paste your ${display_name} API key (or Enter to skip): "
    fi
    read -r KEY_VALUE

    # Skip if empty and optional
    if [ -z "$KEY_VALUE" ]; then
      if [ "$is_required" = "true" ]; then
        echo -e "${RED}  ✗ This key is required. Please enter it.${NC}"
        echo ""
        continue
      else
        echo -e "${YELLOW}  ⊘ Skipped ${display_name}${NC}"
        echo ""
        return 0
      fi
    fi

    # Basic validation — check it's not obviously wrong
    if [ ${#KEY_VALUE} -lt 10 ]; then
      echo -e "${RED}  ✗ Key looks too short. Check you copied the full key.${NC}"
      echo ""
      continue
    fi

    # Set the secret
    echo -e "  Setting Supabase secret ${env_name}..."
    if supabase secrets set "${env_name}=${KEY_VALUE}" 2>&1 | grep -qi "error\|fail"; then
      echo -e "${RED}  ✗ Failed to set ${env_name}. Check Supabase CLI output above.${NC}"
      echo ""
      continue
    fi

    echo -e "${GREEN}  ✓ ${env_name} set successfully${NC}"
    SET_COUNT=$((SET_COUNT + 1))
    echo ""
    return 0
  done
}

# ─── Prompt for each provider ───────────────────────────────────────────────
set_key "GROQ_API_KEY" \
  "1/4 — Groq (Primary)" \
  "https://console.groq.com/keys" \
  "llama-3.3-70b-versatile" \
  "true"

set_key "OPENROUTER_API_KEY" \
  "2/4 — OpenRouter (Fallback 1)" \
  "https://openrouter.ai/keys" \
  "meta-llama/llama-3.3-70b-instruct:free" \
  "false"

set_key "CEREBRAS_API_KEY" \
  "3/4 — Cerebras (Fallback 2)" \
  "https://cloud.cerebras.ai/" \
  "llama-3.3-70b" \
  "false"

set_key "TOGETHER_API_KEY" \
  "4/4 — Together AI (Fallback 3)" \
  "https://api.together.ai/settings/api-keys" \
  "meta-llama/Llama-3.3-70B-Instruct-Turbo" \
  "false"

# ─── Summary ────────────────────────────────────────────────────────────────
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}  Summary${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "  Keys set: ${GREEN}${SET_COUNT}/4${NC}"
echo ""

if [ "$SET_COUNT" -eq 0 ]; then
  echo -e "${RED}  ✗ No keys set. AI features will return fallback responses.${NC}"
  echo "  Re-run this script when you have at least one key."
  exit 1
elif [ "$SET_COUNT" -lt 4 ]; then
  echo -e "${YELLOW}  ⚠ Partial setup. ${SET_COUNT} provider(s) active.${NC}"
  echo "  Add more later for redundancy:"
  echo "    bash supabase/scripts/set-ai-keys.sh"
else
  echo -e "${GREEN}  ✓ All 4 providers configured! Full fallback chain active.${NC}"
fi

echo ""
echo -e "  Next step — deploy the Edge Functions:"
echo -e "    ${BOLD}bash supabase/scripts/deploy-ai-functions.sh${NC}"
echo ""
