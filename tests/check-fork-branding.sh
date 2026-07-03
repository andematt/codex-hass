#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

require_contains() {
  local file="$1"
  local expected="$2"
  grep -Fq "$expected" "$file" || fail "$file should contain: $expected"
}

require_absent() {
  local file="$1"
  local unexpected="$2"
  if grep -Fq "$unexpected" "$file"; then
    fail "$file should not contain: $unexpected"
  fi
}

require_contains repository.yaml "name: Andematt Codex App"
require_contains repository.yaml "url: https://github.com/andematt/codex-hass"
require_contains repository.yaml "maintainer: andematt"

require_contains codex/config.yaml "name: Codex (andematt)"
require_contains codex/config.yaml "url: https://github.com/andematt/codex-hass"
require_contains codex/config.yaml "image: ghcr.io/andematt/codex-hass"
require_contains codex/config.yaml "panel_title: Codex (andematt)"

require_contains codex/Dockerfile 'LABEL maintainer="andematt"'
require_contains codex/Dockerfile 'LABEL org.opencontainers.image.source="https://github.com/andematt/codex-hass"'
require_contains codex/build.yaml 'org.opencontainers.image.source: "https://github.com/andematt/codex-hass"'

for file in repository.yaml codex/config.yaml codex/Dockerfile codex/build.yaml README.md codex/README.md .github/workflows/publish-codex.yml; do
  require_absent "$file" "kecksdigital/codex-hass"
  require_absent "$file" "Kecks Digital"
done

echo "PASS: fork branding distinguishes the andematt add-on in Home Assistant"
