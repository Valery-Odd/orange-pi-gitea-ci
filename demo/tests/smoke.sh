#!/bin/sh
set -eu
bin=${1:-./build/sum}
check() {
  actual=$("$bin" "$1")
  if [ "$actual" != "$2" ]; then
    echo "Ошибка: n=$1 ожидалось=$2 получено=$actual" >&2
    exit 1
  fi
  echo "OK: n=$1 сумма=$actual"
}
check 0 0
check 10 55
check 100 5050
check 1000 500500
check 1000000 500000500000
if "$bin" -1 >/dev/null 2>&1; then
  echo 'Ошибка: отрицательное число принято' >&2
  exit 1
fi
echo 'OK: отрицательное число отклонено'
