# 🍊 Orange CI: полноценный Git + CI/CD на Orange Pi 4 LTS

**Идея:** не имитировать CI на большом сервере, а провести весь цикл от `git push` до проверенного нативного ARM64-артефакта на одной маленькой плате. Это стенд для доверенных репозиториев и DevOps-портфолио, не многопользовательский production-хостинг.

> **Статус:** конфигурация и логика CI подготовлены; локальные тесты пройдены. Развёртывание и нагрузочный тест на реальной Orange Pi ещё не выполнены. Не выдаём ресурсные лимиты за фактическое потребление.

## Быстрый старт

На 64-битной Orange Pi с Docker Engine и Compose v2:

```bash
git clone https://github.com/Valery-Odd/orange-pi-gitea-ci.git
cd orange-pi-gitea-ci
bash scripts/init.sh
```

Далее заверши установщик Gitea, создай приватный тестовый репозиторий, зарегистрируй runner через `bash scripts/enable-runner.sh` и отправь `demo/` в локальный Gitea. Подробный порядок, команды и проверки ниже.

- [`compose.yaml`](compose.yaml) — Gitea, runner и лимиты.
- [`runner/config.yaml`](runner/config.yaml) — настройки CI.
- [`demo/`](demo/) — нативный пример конвейера.
- [`docs/benchmark.md`](docs/benchmark.md) — шаблон замеров на плате.
- [`docs/validation.md`](docs/validation.md) — что уже проверено локально.

## Архитектура

```mermaid
flowchart LR
    PC[Git push / UI] --> G[Gitea rootless :3000 / :2222]
    subgraph PI[Orange Pi 4 LTS — ARM64]
      G <--> DB[(SQLite WAL + Git data)]
      G -->|queued job| R[Gitea Runner — capacity 1]
      R -->|Docker API| J[Alpine ARM64 job]
      J -->|compile + tests + SHA256| A[Artifact]
      A --> G
    end
```

Вся серверная часть, компиляция и тесты выполняются на RK3399/RK3399-T, без удалённого CI и эмуляции. Orange Pi 4 LTS выпускался с 3 и 4 ГБ RAM; конфигурация рассчитана на более ограниченный вариант. Первый этап — получить рабочий запуск, второй — измерить фактическое потребление, а не угадывать цифры.

## Что оптимизировано

| Компонент | RAM, верхний лимит | CPU, квота | Решение |
|--|--:|--:|--|
| Gitea | 640 MiB | 2 | Один Go-процесс, `GOMEMLIMIT=420MiB`, SQLite WAL, 2 DB-соединения, 1 worker на очередь |
| Runner | 256 MiB | 1 | Один job одновременно, backoff при простое |
| Контейнер сборки | 1024 MiB | 3 | Нативная ARM64-сборка, `make -j2`, заранее собранный Alpine toolchain |
| Сумма лимитов трёх основных контейнеров | 1920 MiB | 6 | Остаток — ОС, Docker, файловый кеш и накладные расходы |

Лимиты — не показания фактического RSS. Go `GOMEMLIMIT` — мягкая цель только для управляемой памяти; cgroup-лимит жёсткий. Бюджет рассчитан на предоставленный однозадачный пример без service-контейнеров. Не добавляй тяжёлые jobs без повторного замера.

- Нет отдельного PostgreSQL, Redis, Elasticsearch, Kubernetes или серверного UI-мониторинга. SQLite на локальном SSD/eMMC; WAL снижает блокировки при записи.
- Rootless Gitea с собственным SSH-сервером; UI и SSH привязаны к выбранному LAN IPv4.
- Индексация всего кода отключена, поиск issues идёт через БД. Кеш сборки ограничен 512 MB; основные Docker-логи: 5 MB × 3. Actions: артефакты и логи 7 дней, запуски 30 дней. Эти значения — не жёсткие дисковые квоты, поэтому свободное место нужно отслеживать.
- Runner не скачивает Node.js каждый раз: он в toolchain; образ повторно используется. Кеш не отключён, потому что загрузка артефактов v4 через него требует сетевой доступности.
- Runner откладывает новые задания при падении свободного места на его файловой системе ниже 3 GiB; это не заменяет проверку всего диска Docker.

## Подготовка Orange Pi

- 64-битная минимальная Linux-система (например, актуальный поддерживаемый Armbian/Debian для платы), без desktop environment, `uname -m` должен вернуть `aarch64`.
- Docker Engine + Compose v2, `git`, `openssl`, достаточно свободного места (рекомендуем от 15–20 GiB; USB 3.0 SSD предпочтительнее microSD). Проверь реальные доступные версии и поддержку своей ОС перед установкой.
- Зарезервируй постоянный IP на роутере; желательно проводное подключение. Не пробрасывай порты в интернет. HTTP в примере допустим только в изолированной доверенной лабораторной сети: пароли/токены не шифруются. Для удалённого доступа настрой VPN или HTTPS с валидным сертификатом, измени `ROOT_URL` и адрес регистрации runner. TLS не отключать.
- Проверь питание и охлаждение, cgroups памяти/CPU (`docker info`), доступность места и отсутствие посторонней нагрузки. Не меняй kernel/swappiness глобально и не переноси Docker data-root автоматически.

```bash
uname -m
free -h
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
df -h
docker info
docker compose version
```

### 1. Запуск Gitea

Клонируй проект по командам из раздела «Быстрый старт» на Orange Pi. Если SSD выделен для Docker, настрой `data-root` заранее по официальной документации Docker, без удаления старых данных. Все тома Compose лежат в хранилище Docker.

```bash
bash scripts/init.sh
# На запрос введи фактический статический IPv4 Orange Pi.
docker compose ps
docker compose logs --tail=80 gitea
```

Скрипт один раз создаёт `.env` с уникальным секретом; при повторном запуске не заменяет его. Секреты не коммитить. Открой `http://<LAN_IP>:3000/`, заверши установщик: SQLite3 и уже подставленные значения адреса/SSH. В разделе администратора обязательно создай первого администратора со стойким паролем. Включи SSH-ключ и 2FA для пользователя; проверь, что регистрация новых пользователей отключена. После настройки проверь `curl -fsS http://<LAN_IP>:3000/api/healthz` с доверенной машины.

### 2. Запуск сборочного runner

В Gitea создай **приватный** пустой репозиторий `orange-ci-demo`. В его настройках включи Actions и получи **токен регистрации именно этого репозитория** (Settings → Actions → Runners). Не используй глобальный runner для чужих репозиториев.

```bash
bash scripts/enable-runner.sh
# Токен вводится без отображения и сохраняется в secrets/runner-token с mode 0600.
docker compose --profile ci logs --tail=80 runner
```

Дождись Online и метки `orange-arm64` в UI. Кеш и том регистрации переживают пересоздание. Runner имеет доступ к сокету Docker хоста (эквивалент root); сам job сокет не получает, privileged=false, пользовательские volumes запрещены. Это снижает риск и ресурсные расходы, но не делает runner безопасным для произвольного чужого кода. Не разрешай CI для внешних PR, используй только свои проверенные workflows. Если нужен hostile workload, вынеси runner в отдельную машину/изоляцию. Не добавляй `docker.sock` в job.

Проверка нативного CI-образа и доступа к UI с сети job (IP подставить свой):

```bash
docker image inspect -f '{{.Architecture}}' orange-ci-toolchain:local
docker run --rm --network orange-ci-net orange-ci-toolchain:local \
  wget -q -O- http://<LAN_IP>:3000/api/healthz
```

### 3. Доказательство конвейера

`demo/` — отдельный репозиторий для демонстрации; содержит C-утилиту с сигнализацией порога свободного места, матрицу пограничных тестов и workflow `.gitea/workflows/ci.yml`. Утилита принимает тестовый процент, не считывает диск сама.

```bash
cd demo
git init -b main
git add .
git commit -m 'Add native arm64 pipeline'
git remote add origin ssh://git@<LAN_IP>:2222/<USER>/orange-ci-demo.git
git push -u origin main
```

Открой вкладку Actions. Pipeline проверяет `uname -m=aarch64`, компилирует статический ELF, тестирует входы 0, 9, 10, 100 и ошибки, затем проверяет архитектуру и SHA-256, загружает артефакт. Скачай его в UI и на Orange Pi проверь:

```bash
sha256sum -c SHA256SUMS
file pi-health-linux-aarch64
chmod +x pi-health-linux-aarch64
./pi-health-linux-aarch64 10
./pi-health-linux-aarch64 9; echo "$?" # ожидается exit 1
```

Для демонстрации отказа сделай отдельный тестовый коммит с намеренно неправильным условием (`< 10` -> `< 9`), убедись, что pipeline красный, затем откати коммит и дождись зелёного. Это показывает не просто успешную команду, а контроль регрессий.

### 4. Приземлить обещание «максимально оптимизировано»

В отдельном терминале на Pi:

```bash
bash scripts/measure.sh 5
```

Измерь 2 минуты простоя, холодный первый запуск (включая скачивание actions) и два повторных запуска. Отдельно укажи затраты первичной сборки toolchain. Зафиксируй длительность из UI и пиковые `memory`/CPU по всем контейнерам, минимум MemAvailable, температуру, использование SSD. Скрипт не останавливает сервисы, сохраняет локальный лог. Шаблон результата в `docs/benchmark.md`. Не публикуй внутренние IP, hostname, токены или приватные логи.

## Эксплуатация

```bash
docker compose --profile ci ps
docker compose --profile ci logs --tail=100
docker system df
# остановить без удаления томов
docker compose --profile ci stop
# возобновить
docker compose --profile ci up -d
```

Делай резервную копию `.env` (секрет), томов `orange-ci_gitea-data` и `orange-ci_gitea-config`, включая SQLite WAL/SHM, Git-репозитории, SSH host keys, настройки и artifacts. Для согласованного snapshot останови runner и Gitea, затем архивируй тома через вспомогательный контейнер с read-only mount на отдельный диск. Проверяй восстановление на отдельном экземпляре. Runner-токен можно перевыпустить; backup runner state только если действительно нужен. Не делай `docker compose down -v` и `docker system prune -a --volumes` для этого стенда. Для контролируемой ротации образов обновляй теги/дайджесты после backup и проверяй release notes и smoke test.

### Границы и проверка

Конфигурация подготовлена с Gitea `28.5.0-rootless` и Gitea Runner ветки `6` (обновляемый major tag). Для повторяемого публичного бенчмарка зафиксируй фактически использованные digests Gitea и runner, образ toolchain и SHA actions (в примере используются поддерживаемые major tags; перед публикацией закрепи проверенные commits). Это не измеренный результат на Orange Pi: тест в облаке проверяет синтаксис YAML и логику C-утилиты на другой архитектуре; настоящая проверка ARM64, Docker и загрузки артефакта выполняется на плате.

Официальные источники: [Orange Pi 4 LTS manual](https://orangepi.net/wp-content/uploads/2023/04/OrangePi_4_LTS_User-manual_v2.1.pdf), [Gitea rootless Docker](https://docs.gitea.com/installation/install-with-docker-rootless/), [Gitea settings](https://docs.gitea.com/administration/config-cheat-sheet/), [Runner Docker](https://docs.gitea.com/runner/installation/docker/), [Runner configuration](https://docs.gitea.com/runner/reference/config-example/), [Runner cache and artifacts](https://docs.gitea.com/runner/cache/), [Docker resource constraints](https://docs.docker.com/engine/containers/resource_constraints/).
