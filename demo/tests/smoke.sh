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

# Неподходящий ввод должен возвращать именно код 2.
reject() {
  status=0
  "$bin" "$@" >/dev/null 2>&1 || status=$?
  if [ "$status" -ne 2 ]; then
    echo "Ошибка: ожидался код 2, получен $status" >&2
    exit 1
  fi
  echo "OK: неверный ввод отклонён"
}
check 1 1
check 999999 499999500000
check 00010 55
reject
reject ''
reject 1000001
reject 9999999999999999999999999999
reject 12x
reject 1.5
reject ' 10'
reject '+10'
reject 10 20
