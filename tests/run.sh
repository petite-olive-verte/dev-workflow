#!/usr/bin/env bash
# Lance chaque tests/test_*.sh et sort en 1 si l'un échoue.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
status=0
for t in test_*.sh; do
  echo "== $t"
  bash "$t" || status=1
done
exit "$status"
