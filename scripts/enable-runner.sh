#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -f .env ]] || { echo 'Run scripts/init.sh first' >&2; exit 1; }
[[ $(uname -m) == aarch64 ]] || { echo 'Requires native aarch64' >&2; exit 1; }
umask 077
mkdir -p secrets
if [[ ! -s secrets/runner-token ]]; then
  read -rsp 'Paste the trusted demo repository registration token: ' token; echo
  [[ -n "$token" ]] || { echo 'Empty token' >&2; exit 1; }
  printf '%s\n' "$token" > secrets/runner-token
  unset token
fi
chmod 600 secrets/runner-token
# Reuse the image across jobs. Rebuild intentionally when updating toolchain.
if ! docker image inspect orange-ci-toolchain:local >/dev/null 2>&1; then
  docker build --platform linux/arm64 -t orange-ci-toolchain:local ci-image
fi
[[ $(docker image inspect -f '{{.Architecture}}' orange-ci-toolchain:local) == arm64 ]]
docker compose --profile ci up -d runner
docker compose --profile ci ps
