#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $(uname -m) != aarch64 ]]; then
  echo 'Run on a 64-bit ARM Linux OS on Orange Pi (aarch64).' >&2; exit 1
fi
command -v openssl >/dev/null
command -v docker >/dev/null
docker compose version >/dev/null
docker info >/dev/null
umask 077
if [[ ! -e .env ]]; then
  read -rp 'Static IPv4 address of this Orange Pi: ' ip
  if [[ ! $ip =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || ! ip -o -4 addr show | awk '{sub(/\/.*/, "", $4); print $4}' | grep -Fxq -- "$ip"; then
    echo 'Choose an IPv4 address actually assigned to this host.' >&2; exit 1
  fi
  key=$(openssl rand -hex 32)
  sed -e "s/^LAN_IP=.*/LAN_IP=$ip/" -e "s/^GITEA_SECRET_KEY=.*/GITEA_SECRET_KEY=$key/" .env.example > .env
fi
mkdir -p secrets
if [[ ! -e secrets/runner-token ]]; then touch secrets/runner-token; fi
chmod 600 .env secrets/runner-token
docker compose config -q
docker compose up -d gitea
printf '\nGitea is starting. Complete the installer on the trusted LAN before enabling the runner.\n'
