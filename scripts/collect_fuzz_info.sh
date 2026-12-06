#!/usr/bin/env bash
set -euo pipefail
# Collect existing fuzz/invariant test info from a foundry repo.
# Usage: collect_fuzz_info.sh <repo_dir> <out_file>
REPO_DIR="$1"
OUT_FILE="$2"
mkdir -p "$(dirname "$OUT_FILE")"
{
  echo "# Fuzz/Invariant inventory for $(basename "$REPO_DIR")"
  echo
  echo "## foundry.toml invariant/fuzz config"
  if [ -f "$REPO_DIR/foundry.toml" ]; then
    grep -nE "^\s*\[(invariant|fuzz)\]|invariant|fuzz_runs|runs|depth|fail_on_revert" "$REPO_DIR/foundry.toml" || echo "(no invariant/fuzz keys found)"
  else
    echo "(no foundry.toml)"
  fi
  echo
  echo "## Test files mentioning invariant/fuzz"
  if [ -d "$REPO_DIR" ]; then
    grep -RlnE "invariant|Fuzz|statefulFuzz|invariant_" "$REPO_DIR/test" "$REPO_DIR/tests" 2>/dev/null || echo "(none found)"
  else
    echo "(no test dir)"
  fi
  echo
  echo "## medusa / echidna config files"
  (cd "$REPO_DIR" && find . -maxdepth 4 -type f \( -name "medusa*.json" -o -name "echidna*.yaml" -o -name "echidna*.yml" -o -name ".medusa*" \) 2>/dev/null) || echo "(none)"
} > "$OUT_FILE"