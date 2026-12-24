#!/usr/bin/env bash
# Read-only sampling on the Orange Pi; stop with Ctrl+C.
set -euo pipefail
cd "$(dirname "$0")/.."
interval=${1:-5}
[[ $interval =~ ^[1-9][0-9]*$ ]] || { echo 'Interval must be positive seconds' >&2; exit 1; }
mkdir -p reports
out=reports/$(date -u +%Y%m%dT%H%M%SZ).log
printf 'Logging to %s\n' "$out"
{
  printf 'host=%s arch=%s kernel=%s\n' "$(hostname)" "$(uname -m)" "$(uname -r)"
  printf 'Docker data root: '; docker info -f '{{.DockerRootDir}}'
  while :; do
    date -u +%FT%TZ
    awk '/^(MemTotal|MemAvailable|SwapTotal|SwapFree):/ {print}' /proc/meminfo
    printf 'load='; cut -d' ' -f1-3 /proc/loadavg
    for z in /sys/class/thermal/thermal_zone*; do
      [[ -r $z/temp && -r $z/type ]] || continue
      printf 'thermal %s %s mC\n' "$(cat "$z/type")" "$(cat "$z/temp")"
    done
    docker stats --no-stream --format 'container={{.Name}} cpu={{.CPUPerc}} memory={{.MemUsage}} block_io={{.BlockIO}}'
    df -h / "$(docker info -f '{{.DockerRootDir}}')"
    echo '---'
    sleep "$interval"
  done
} | tee "$out"
