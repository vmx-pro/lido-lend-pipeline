#!/usr/bin/env bash
set -euo pipefail

# Generic helper: run a command, capture all output to a file, print only status.
# Usage: run_to_file <outfile> <label> -- <cmd...>
OUTFILE="$1"; shift
LABEL="$1"; shift
if [ "${1:-}" != "--" ]; then echo "bad usage" >&2; exit 2; fi
shift

mkdir -p "$(dirname "$OUTFILE")"
set +e
"$@" >"$OUTFILE" 2>&1
RC=$?
set -e
if [ $RC -eq 0 ]; then
  echo "${LABEL}: done"
else
  echo "${LABEL}: failed (exit ${RC})"
fi
exit 0