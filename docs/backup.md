# Резервная копия Gitea

Перед обновлением Gitea лучше сохранить данные и настройки. Скрипт копирует два тома Gitea и `.env`. Runner при необходимости можно зарегистрировать заново.

1. Останови стенд, чтобы SQLite не меняла базу во время копирования:

```bash
docker compose --profile ci stop
bash scripts/backup.sh
```

Скрипт не останавливает сервисы сам. Не запускай Gitea до завершения копирования. Он создаст каталог в `backups/` с архивами и файлом SHA256SUMS. Можно указать отдельный диск: `bash scripts/backup.sh /mnt/backup`.

2. Проверь копию (подставь путь, который вывел скрипт):

```bash
(cd "backups/gitea-ДАТА-XXXXXX" && sha256sum -c SHA256SUMS)
```

В копии есть секреты и приватные данные, поэтому не публикуй её на GitHub. Храни отдельно от исходного диска.

3. Запусти стенд снова из каталога проекта:

```bash
docker compose --profile ci up -d
```

## Проверка восстановления

Нужна отдельная ARM64-машина с Docker и свободным местом для данных. На рабочей Orange Pi эти команды не выполняй: имена томов у стенда фиксированные.

Склонируй проект на тестовой машине и перейди в его каталог. Укажи путь к копии:

```bash
git clone https://github.com/Valery-Odd/orange-pi-gitea-ci.git
cd orange-pi-gitea-ci
BACKUP=/mnt/backup/gitea-ДАТА-XXXXXX
(cd "$BACKUP" && sha256sum -c SHA256SUMS)
```

Если контрольные суммы не совпали, дальше не продолжай. Используй только свою доверенную копию.

Создай новые тома и распакуй архивы. Команды остановятся, если на тестовой машине уже есть тома этого стенда:

```bash
(
  set -e
  for volume in orange-ci_gitea-data orange-ci_gitea-config; do
    if docker volume inspect "$volume" >/dev/null 2>&1; then
      echo "Том $volume уже существует"
      exit 1
    fi
  done

  for volume in orange-ci_gitea-data orange-ci_gitea-config; do
    docker volume create "$volume"
    docker run --rm -i --network none \
      --mount "type=volume,source=$volume,target=/data" \
      alpine:3.23 tar -xzf - -C /data < "$BACKUP/$volume.tar.gz"
  done
)
```

После успешной распаковки перенеси настройки на тестовую машину:

```bash
test ! -e .env && install -m 600 "$BACKUP/.env" .env
```

В `.env` поменяй только `LAN_IP` на IP тестовой машины. Старый секрет `GITEA_SECRET_KEY` оставь, он нужен для восстановленных данных. Не запускай runner, пока не проверишь сервер.

```bash
bash scripts/init.sh
docker compose ps
```

В браузере открой Gitea, проверь вход, наличие репозиториев и клонирование одного из них. Runner при необходимости зарегистрируй заново. Так отдельно проверяется восстановление без риска для рабочей базы.

На реальной плате восстановление ещё не проверял.

