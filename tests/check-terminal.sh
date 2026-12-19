#!/usr/bin/env bash
set -euo pipefail

root="$(pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Exercise the launcher without the container's absolute paths or a real login.
sed -e 's|^source /etc/codex.bashrc$|:|' \
    -e 's|/usr/local/bin/codex-merge-config|./unused-merge-config|g' \
    -e 's|^exec bash --rcfile .*|exit 0|' \
    "$root/codex/rootfs/usr/local/bin/codex-shell" > "$tmp/launcher"
cat > "$tmp/codex" <<'EOF'
#!/usr/bin/env bash
set -eu
if [[ "$*" == '--no-daemon --help' ]]; then
  exit "$probe_status"
fi
printf '%s\n' "$*" "$SQLITE_TMPDIR" >> "$HOME/launches"
touch "$SQLITE_TMPDIR/probe"
# Force one retry so it must use the same launch options.
[[ -e "$HOME/retry" ]] && exit 0
touch "$HOME/retry"
exit 1
EOF
chmod +x "$tmp/codex"

for probe_status in 0 1; do
  home="$tmp/home-$probe_status"
  mkdir "$home"
  HOME="$home" CODEX_WORK_DIR="$tmp" PATH="$tmp:$PATH" probe_status="$probe_status" \
    bash "$tmp/launcher" <<< '' >/dev/null
  args='--no-alt-screen'
  if [[ "$probe_status" == 0 ]]; then args+=' --no-daemon'; fi
  printf '%s\n' "$args" "$home/.sqlite-tmp" "$args" "$home/.sqlite-tmp" | diff - "$home/launches"
  test -f "$home/.sqlite-tmp/probe"
  test "$(find "$home/.sqlite-tmp" -type d -perm 700)" = "$home/.sqlite-tmp"
done

grep -Fxq 'set -g mouse off' codex/Dockerfile
grep -Fq -- '-t macOptionClickForcesSelection=true' codex/rootfs/usr/local/bin/codex-start
echo 'PASS: inline launches, daemon compatibility, SQLite scratch space and terminal selection settings'
