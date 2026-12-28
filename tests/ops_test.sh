#!/usr/bin/env bash
#
# Tests for skills/popsink-ops/scripts/ops: the release it reads, the Repair
# branch it prints, and the writes it refuses. No instance needed: a fake
# `popsink` helper answers GET /config/version from $FAKE_RELEASE (empty: the
# 404 of an instance older than the route) and logs every other call.
#
#   tests/ops_test.sh
#
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# A copy of the skill, so the fixture runbooks below never land in the real one.
mkdir -p "$WORK/skills"
cp -R "$ROOT/skills/popsink-ops" "$WORK/skills/popsink-ops"
OPS=$WORK/skills/popsink-ops/scripts/ops
RUNBOOKS=$WORK/skills/popsink-ops/runbooks

cat >"$WORK/popsink" <<'EOF'
#!/usr/bin/env bash
if [ "$1 $2" = "GET /config/version" ]; then
  [ -n "${FAKE_RELEASE:-}" ] || { echo "popsink: HTTP 404 on GET /config/version" >&2; exit 1; }
  printf '{"version":"%s","chart_version":null,"workers":[]}\n' "$FAKE_RELEASE"
  exit 0
fi
echo "$*" >>"$FAKE_LOG"
EOF
chmod +x "$WORK/popsink"
export POPSINK_BIN=$WORK/popsink FAKE_LOG=$WORK/calls.log
export POPSINK_OPS_CONFIG=$WORK/ops.conf
echo "autonomy=repair-reversible" >"$POPSINK_OPS_CONFIG"
unset POPSINK_OPS_RELEASE POPSINK_OPS_CONFIRMED

# A runbook that may restart alone, and one bounded to old releases.
cat >"$RUNBOOKS/fixture-repair.md" <<'EOF'
---
id: fixture-repair
mode: repair
action: POST /connectors/{connector_id}/restart reversible
---
EOF
cat >"$RUNBOOKS/fixture-old-only.md" <<'EOF'
---
id: fixture-old-only
mode: repair
applies_to: "<2026.10.13"
action: POST /connectors/{connector_id}/restart reversible
---
EOF
cat >"$RUNBOOKS/fixture-patch-release.md" <<'EOF'
---
id: fixture-patch-release
mode: repair
applies_to: ">2026.12.09"
action: POST /connectors/{connector_id}/restart reversible
---
EOF

failures=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n%s\n' "$1" "$2" | sed '2,$s/^/     /'; failures=$((failures + 1)); }

# expect <name> <expected exit> <grep pattern that must match> <grep pattern that must not match|-> -- <command...>
expect() {
  local name=$1 code=$2 want=$3 refuse=$4 out status
  shift 5
  : >"$FAKE_LOG"
  out=$("$@" 2>&1); status=$?
  if [ "$status" != "$code" ]; then fail "$name" "exit $status, expected $code: $out"; return; fi
  if [ -n "$want" ] && ! printf '%s' "$out" | grep -qE -- "$want"; then fail "$name" "missing /$want/ in: $out"; return; fi
  if [ "$refuse" != - ] && printf '%s' "$out" | grep -qE -- "$refuse"; then fail "$name" "unexpected /$refuse/ in: $out"; return; fi
  pass "$name"
}

# --- ops version
FAKE_RELEASE=2026.12.23 expect "version: read from the instance" 0 '^2026\.12\.23$' - -- "$OPS" version
FAKE_RELEASE= expect "version: unknown on an instance without the route, says why" 1 'unknown — .*helm list' - -- "$OPS" version
FAKE_RELEASE= POPSINK_OPS_RELEASE=2026.11.01 expect "version: the human's release when the route is missing" 0 '^2026\.11\.01$' - -- "$OPS" version

# --- ops repair: the two branches of schema-registry-timeout
FAKE_RELEASE=2026.11.01 expect "repair: before 2026.11.26, rows lost and the upgrade named" 0 \
  'lost those.*|upgrade to data-plane 2026\.11\.26' 'no row is missing' -- "$OPS" repair schema-registry-timeout
FAKE_RELEASE=2026.11.26 expect "repair: from 2026.11.26, nothing to replay" 0 \
  'no row is missing' 'lost those|upgrade to data-plane' -- "$OPS" repair schema-registry-timeout
FAKE_RELEASE=2026.12.09.1 expect "repair: a patch release compares by field" 0 \
  'no row is missing' 'lost those' -- "$OPS" repair schema-registry-timeout
FAKE_RELEASE=2026.11.01 expect "repair: the common steps print on every release" 0 \
  'ops act schema-registry-timeout POST' - -- "$OPS" repair schema-registry-timeout
FAKE_RELEASE= expect "repair: unknown release prints every branch, reason first" 0 \
  'Release unknown: .*helm list' - -- "$OPS" repair schema-registry-timeout
out=$(FAKE_RELEASE= "$OPS" repair schema-registry-timeout 2>&1)
if printf '%s' "$out" | grep -q 'lost those' && printf '%s' "$out" | grep -q 'no row is missing'; then
  pass "repair: unknown release shows both branches"
else
  fail "repair: unknown release shows both branches" "$out"
fi

# --- ops act: the release gates the write
FAKE_RELEASE=2026.12.23 expect "act: a known release lets a reversible repair go alone" 0 '' - -- \
  "$OPS" act fixture-repair POST /connectors/c1/restart
grep -q 'POST /connectors/c1/restart' "$FAKE_LOG" && pass "act: the call reached the instance" || fail "act: the call reached the instance" "$(cat "$FAKE_LOG")"
FAKE_RELEASE= expect "act: an unknown release never acts alone, and says why" 2 \
  "needs the human's yes .*release unknown: .*helm list" - -- "$OPS" act fixture-repair POST /connectors/c1/restart
[ ! -s "$FAKE_LOG" ] && pass "act: nothing sent on an unknown release" || fail "act: nothing sent on an unknown release" "$(cat "$FAKE_LOG")"
FAKE_RELEASE= POPSINK_OPS_CONFIRMED=1 expect "act: an unknown release still acts on the human's yes" 0 '' - -- \
  "$OPS" act fixture-repair POST /connectors/c1/restart
FAKE_RELEASE=2026.12.23 POPSINK_OPS_CONFIRMED=1 expect "act: outside applies_to, refused even on a yes" 2 \
  'holds only on releases <2026\.10\.13, not on 2026\.12\.23' - -- "$OPS" act fixture-old-only POST /connectors/c1/restart
FAKE_RELEASE= POPSINK_OPS_CONFIRMED=1 expect "act: a bounded runbook on an unknown release, refused" 2 \
  'holds only on releases <2026\.10\.13, and the release is unknown' - -- "$OPS" act fixture-old-only POST /connectors/c1/restart
FAKE_RELEASE=2026.10.01 expect "act: inside applies_to, allowed" 0 '' - -- \
  "$OPS" act fixture-old-only POST /connectors/c1/restart
FAKE_RELEASE=2026.12.09 POPSINK_OPS_CONFIRMED=1 expect "act: >2026.12.09 refuses 2026.12.09" 2 'holds only' - -- \
  "$OPS" act fixture-patch-release POST /connectors/c1/restart
FAKE_RELEASE=2026.12.09.1 expect "act: >2026.12.09 allows 2026.12.09.1" 0 '' - -- \
  "$OPS" act fixture-patch-release POST /connectors/c1/restart

if [ "$failures" -gt 0 ]; then
  printf '\n%s failed\n' "$failures"
  exit 1
fi
printf '\nall passed\n'
