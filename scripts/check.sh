#!/bin/bash
# The one check, run by sessions, by the pre-push hook, by CI and by the TestFlight ship
# before it archives. Runs the seed tests, then the shared iOS check stage
# (~/Projects/skills/scripts/ios/check.sh): preflight, then the Swift tests on the
# simulator ios.conf pins. Exits non-zero on the first failure and ends with one PASS or
# FAIL line. IOS_SIM picks a dedicated simulator copy (see ADOPTION.md).
#
#   scripts/check.sh          # full tier (CI and releases run this)
#   scripts/check.sh --fast   # quick tier for the pre-push hook
set -euo pipefail
cd "$(dirname "$0")/.."
tier=full
for arg in "$@"; do
  case "$arg" in
    --fast) tier=fast ;;
    *) echo "usage: $0 [--fast]" >&2; exit 2 ;;
  esac
done
started=$SECONDS
trap 'code=$?; if [ $code = 0 ]; then echo "check ($tier): PASS in $((SECONDS - started))s"
      else echo "check ($tier): FAIL (exit $code) after $((SECONDS - started))s"; fi' EXIT

echo "== seed tests"
uv run --no-project --with pytest pytest -q scripts/seed

echo "== iOS tests"
# Pitstop has no UI test targets, so both tiers run every Swift test; --fast still
# passes through so the shared stage skips any UI tests added later.
ios=("$HOME/Projects/skills/scripts/ios/check.sh")
[ "$tier" = fast ] && ios+=(--fast)
"${ios[@]}"
