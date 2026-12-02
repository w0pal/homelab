#!/bin/sh
# Read-only health check for homelab auto-commit and AI model availability.
# Usage: watch -n 30 ./scripts/health-check.sh
#        ./scripts/health-check.sh
set -u
REPO=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$REPO" || exit 1

HERMES=${HERMES:-$(command -v hermes || true)}
CURL=$(command -v curl || true)
NODE=${NODE:-$(command -v node || echo /home/tomori/.nix-profile/bin/node)}
BANSOS_CLI=${BANSOS_CLI:-/home/tomori/.npm-global/lib/node_modules/bansos-router/dist/cli/index.js}

OK=0
FAIL=0

check() {
  # $1 = label, $2 = condition (0=pass)
  if [ "$2" -eq 0 ]; then
    printf '  %-28s %s\n' "$1" "OK"
  else
    printf '  %-28s %s\n' "$1" "FAIL"
    FAIL=$((FAIL + 1))
  fi
  OK=$((OK + 1))
}

printf '%s\n' "=== homelab health check === $(date '+%Y-%m-%d %H:%M:%S %Z')"
printf '%s\n' ""

# Git
printf '%s\n' '--- git ---'
BRANCH=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD)
HEAD=$(git rev-parse --short HEAD)
UPSTREAM=$(git rev-parse --short '@{upstream}' 2>/dev/null || echo '?')
DIRTY=$(git status --porcelain -uall)
AHEAD_BEHIND=""
if git rev-parse --verify --quiet '@{upstream}' >/dev/null 2>&1; then
  AB=$(git rev-list --left-right --count '@{upstream}...HEAD')
  set -- $AB
  AHEAD_BEHIND="ahead=$2 behind=$1"
fi
printf '  branch: %s  head: %s  upstream: %s  %s\n' "$BRANCH" "$HEAD" "$UPSTREAM" "$AHEAD_BEHIND"
if [ -z "$DIRTY" ]; then
  printf '  working tree: clean\n'
else
  printf '  working tree: %s dirty path(s)\n' "$(printf '%s\n' "$DIRTY" | wc -l | tr -d ' ')"
fi
check "HEAD == upstream" $([ "$HEAD" = "$UPSTREAM" ] && echo 0 || echo 1)
check "working tree clean" $([ -z "$DIRTY" ] && echo 0 || echo 1)

# Cron
printf '%s\n' ""
printf '%s\n' '--- GitOps cron ---'
if [ -n "$HERMES" ] && [ -x "$HERMES" ]; then
  JOB_ID=$("$HERMES" cron list 2>/dev/null | awk '/^  [0-9a-f]+ \[/{id=$1} /Name: +homelab-ai-gitops/{print id; exit}')
  if [ -n "$JOB_ID" ]; then
    STATUS=$("$HERMES" cron list 2>/dev/null | grep "$JOB_ID" | grep -oE '\[(active|paused)\]' | tr -d '[]')
    LAST=$("$HERMES" cron runs "$JOB_ID" --limit 1 2>/dev/null | awk 'NR==1{print $2}')
    ERRORS=$("$HERMES" cron runs "$JOB_ID" --limit 3 2>/dev/null | grep -ciE '429|404|Connection error|limit reached')
    printf '  job: %s  status: %s  last run: %s  recent errors: %s\n' "$JOB_ID" "$STATUS" "$LAST" "$ERRORS"
    check "cron active" $([ "$STATUS" = "active" ] && echo 0 || echo 1)
    check "last run completed" $([ "$LAST" = "completed" ] && echo 0 || echo 1)
    check "no recent errors" $([ "$ERRORS" -eq 0 ] && echo 0 || echo 1)
    # Doctor
    DOC=$("$HERMES" cron doctor 2>&1 | grep -c 'no issues')
    check "cron doctor" $([ "$DOC" -gt 0 ] && echo 0 || echo 1)
  else
    printf '  homelab-ai-gitops: NOT REGISTERED\n'
    check "cron registered" 1
  fi
else
  printf '  hermes not found\n'
  check "hermes available" 1
fi

# bansosd
printf '%s\n' ""
printf '%s\n' '--- bansosd (model router) ---'
if [ -n "$CURL" ]; then
  CODE=$("$CURL" -sS -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:17070/v1/models 2>/dev/null || printf '000')
  printf '  port 17070: HTTP %s\n' "$CODE"
  check "bansosd up" $([ "$CODE" = "200" ] && echo 0 || echo 1)
fi
# Check for rate-limit hits in recent log
if [ -f /home/tomori/.bansos/logs/bansosd.log ]; then
  # Only hard failures count; a fallback line with status=429 means the router
  # recovered by switching model, so it must not mark the check as failed.
  RL=$(tail -n 30 /home/tomori/.bansos/logs/bansosd.log | grep -E '429|limit reached|Sign up for free' | grep -cv 'fallback used')
  printf '  recent 429/rate-limit hits: %s\n' "$RL"
  check "no rate limits" $([ "$RL" -eq 0 ] && echo 0 || echo 1)
fi

# Model ping (lightweight) - only run if there are changes to commit
# (skipped when clean to save API tokens)
printf '%s\n' ""
printf '%s\n' '--- model ping ---'
if [ -n "$CURL" ]; then
  # Skip model ping if git is clean and synced (no work to do)
  if [ -n "$DIRTY" ] || [ "$HEAD" != "$UPSTREAM" ]; then
    PING=$("$CURL" -sS --max-time 20 http://127.0.0.1:17070/v1/chat/completions \
      -H 'content-type: application/json' \
      -H 'authorization: Bearer bansos' \
      -d '{"model":"nvidia/nemotron-3.5-lightning:free","messages":[{"role":"user","content":"Reply OK"}],"max_tokens":5}' 2>/dev/null)
    if printf '%s' "$PING" | grep -q '"choices"'; then
      printf '  model ping: OK (got response)\n'
      check "model reachable" 0
    elif printf '%s' "$PING" | grep -q '429\|limit reached'; then
      printf '  model ping: RATE LIMITED\n'
      check "model reachable" 1
    else
      printf '  model ping: %s\n' "$(printf '%s' "$PING" | head -c 80)"
      check "model reachable" 1
    fi
  else
    printf '  model ping: skipped (clean, nothing to commit)\n'
    check "model reachable" 0
  fi
fi

# Summary
printf '%s\n' ""
if [ "$FAIL" -eq 0 ]; then
  printf '%s\n' "ALL CHECKS PASSED ($OK checks)"
else
  printf '%s\n' "FAILED: $FAIL of $OK checks failed"
fi
