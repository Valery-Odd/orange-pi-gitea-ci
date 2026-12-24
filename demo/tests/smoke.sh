#!/bin/sh
set -eu
bin=${1:-./build/pi-health}
check() {
  expected=$1; expected_text=$2; input=$3
  status=0
  output=$("$bin" "$input" 2>&1) || status=$?
  if [ "$status" -ne "$expected" ] || ! printf '%s\n' "$output" | grep -Fq "$expected_text"; then
    printf 'FAIL input=%s expected=%s actual=%s output=%s\n' "$input" "$expected" "$status" "$output" >&2
    exit 1
  fi
  printf 'PASS input=%s exit=%s\n' "$input" "$status"
}
check 1 'ALERT' 0
check 1 'ALERT' 9
check 0 'OK' 10
check 0 'OK' 100
check 2 'invalid' 101
check 2 'invalid' -1
check 2 'invalid' abc
check 2 'invalid' 9x
check 2 'usage' ''
