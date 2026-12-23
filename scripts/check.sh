#!/usr/bin/env bash
# Runs every lint, type check and test for both projects at the same time.
# Run it before merging a pull request: ./scripts/check.sh
set -uo pipefail
cd "$(dirname "$0")/.."

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
names=() pids=()

run() { # run <name> <folder> <command...>
  local name=$1 dir=$2
  shift 2
  (cd "$dir" && "$@") >"$logs/$name" 2>&1 &
  names+=("$name") pids+=($!)
}

run backend-lint backend npm run lint
run backend-types backend npm run typecheck
run backend-tests backend npm test
run app-format app dart format --output=none --set-exit-if-changed lib test
run app-analyze app flutter analyze
run app-tests app flutter test

failed=0
for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then
    echo "ok    ${names[$i]}"
  else
    echo "FAIL  ${names[$i]}"
    cat "$logs/${names[$i]}"
    failed=1
  fi
done
exit "$failed"
