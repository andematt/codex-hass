#!/usr/bin/env bash
set -euo pipefail

start_script="codex/rootfs/usr/local/bin/codex-start"
session_script="codex/rootfs/usr/local/bin/codex-session"
apparmor_profile="codex/apparmor.txt"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

# Startup auto-update must install into the same persistent npm prefix used by
# interactive sessions. The default root npm global prefix writes to /usr, which
# Home Assistant AppArmor does not allow at runtime and which can be shadowed by
# the user's persistent prefix later.
grep -q 'auto_update_npm_prefix=' "$start_script" || \
  fail "codex-start should define a persistent auto-update npm prefix"
grep -q 'NPM_CONFIG_PREFIX="\$auto_update_npm_prefix"' "$start_script" || \
  fail "codex-start auto-update should pass NPM_CONFIG_PREFIX"
grep -q 'PATH="\$auto_update_npm_bin:' "$start_script" || \
  fail "codex-start should prefer the auto-updated codex binary on PATH"

# Sessions already use /data/codex-home/users/anonymous/.local/bin on PATH, so
# AppArmor must allow executing npm-installed shims and Node package files there.
grep -q '/data/\*\* ixmr,' "$apparmor_profile" || \
  fail "AppArmor should allow executing and mapping binaries installed in the persistent npm prefix"

grep -q 'user_npm_prefix="\${CODEX_AUTO_UPDATE_NPM_PREFIX:-' "$session_script" || \
  fail "codex-session should use the startup auto-update prefix when provided"

echo "PASS: Codex npm auto-update uses a writable executable persistent prefix"
