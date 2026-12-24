#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Копируем только остановленный стенд, чтобы SQLite и Git были согласованы.
[[ -f .env ]] || { echo 'Нет файла .env' >&2; exit 1; }
docker compose config -q
volumes=(orange-ci_gitea-data orange-ci_gitea-config)
for volume in "${volumes[@]}"; do
  docker volume inspect "$volume" >/dev/null
  active=$(docker ps -q --filter "volume=$volume")
  if [[ -n "$active" ]]; then
    echo 'Останови Gitea и runner: docker compose --profile ci stop' >&2
    exit 1
  fi
done

# Не сохраняем секреты в общедоступном каталоге.
umask 077
mkdir -p "${1:-backups}"
out=$(mktemp -d "${1:-backups}/gitea-$(date -u +%Y%m%d)-XXXXXX")
trap 'rm -rf -- "$out"' EXIT
cp .env "$out/.env"
chmod 600 "$out/.env"

for volume in "${volumes[@]}"; do
  archive="$out/$volume.tar.gz"
  docker run --rm --network none --memory 128m --cpus 1 \
    --mount "type=volume,source=$volume,target=/data,readonly" \
    alpine:3.23 tar -czf - -C /data . > "$archive"
  tar -tzf "$archive" >/dev/null
done
(cd "$out" && sha256sum .env *.tar.gz > SHA256SUMS)
trap - EXIT
printf 'Копия сохранена: %s\n' "$out"
