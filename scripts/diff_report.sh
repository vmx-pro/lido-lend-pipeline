#!/usr/bin/env bash
set -euo pipefail
# Compare lidofinance/lend against morpho-org/morpho-blue and produce a diff report.
# Usage: diff_report.sh <lend_dir> <morpho_dir> <out_file>
LEND_DIR="$1"
MORPHO_DIR="$2"
OUT_FILE="$3"
mkdir -p "$(dirname "$OUT_FILE")"

{
  echo "# Morpho Blue vs Lido Lend Diff Report"
  echo
  echo "Generated: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
  echo
  echo "Scope: compares \`lidofinance/lend\` (target) against \`morpho-org/morpho-blue\` (upstream)."
  echo "Priority: changed/added/removed contracts and functions are the main review surface."
  echo

  echo "## 1. File-level diff (src only)"
  echo
  echo "### Files only in lido-lend (added/renamed relative to morpho-blue src)"
  # Compare by relative path under src
  diff -rq "$MORPHO_DIR/src" "$LEND_DIR/src" 2>&1 | sed 's|'"$MORPHO_DIR"'/src/||g; s|'"$LEND_DIR"'/src/||g' || true
  echo

  echo "## 2. Per-file unified diffs (src)"
  echo
  # For each file that exists in both, show unified diff
  while IFS= read -r -d '' f; do
    rel="${f#"$LEND_DIR/src/"}"
    morpho_f="$MORPHO_DIR/src/$rel"
    echo "### File: src/$rel"
    if [ -f "$morpho_f" ]; then
      echo
      echo '```diff'
      diff -u "$morpho_f" "$f" | sed '1,2d' || true
      echo '```'
      echo
      echo "Changed functions (heuristic):"
      # extract function signatures from diff context
      diff -u "$morpho_f" "$f" | grep -E '^[+-].*function\s+' | sed 's/^/  /' || echo "  (none detected by heuristic)"
    else
      echo
      echo "_Added in Lido Lend (not present in morpho-blue src)._"
      echo
      echo "Functions defined:"
      grep -nE '^\s*function\s+' "$f" | sed 's/^/  /' || echo "  (none)"
    fi
    echo
  done < <(find "$LEND_DIR/src" -type f -name "*.sol" -print0 | sort -z)

  echo "## 3. Files present in morpho-blue but removed from lido-lend"
  echo
  while IFS= read -r -d '' f; do
    rel="${f#"$MORPHO_DIR/src/"}"
    lend_f="$LEND_DIR/src/$rel"
    if [ ! -f "$lend_f" ]; then
      echo "- src/$rel (removed in lido-lend)"
      echo "  Functions in upstream:"
      grep -nE '^\s*function\s+' "$f" | sed 's/^/    /' || echo "    (none)"
    fi
  done < <(find "$MORPHO_DIR/src" -type f -name "*.sol" -print0 | sort -z)

  echo
  echo "## 4. Function-level summary (added/removed per common file)"
  echo
  while IFS= read -r -d '' f; do
    rel="${f#"$LEND_DIR/src/"}"
    morpho_f="$MORPHO_DIR/src/$rel"
    if [ -f "$morpho_f" ]; then
      tmp_m=$(mktemp)
      tmp_l=$(mktemp)
      grep -oE 'function\s+[A-Za-z0-9_]+' "$morpho_f" | sed 's/function //' | sort -u > "$tmp_m" || true
      grep -oE 'function\s+[A-Za-z0-9_]+' "$f" | sed 's/function //' | sort -u > "$tmp_l" || true
      added=$(comm -13 "$tmp_m" "$tmp_l" || true)
      removed=$(comm -23 "$tmp_m" "$tmp_l" || true)
      if [ -n "$added" ] || [ -n "$removed" ]; then
        echo "### src/$rel"
        if [ -n "$added" ]; then
          echo "  Added in Lido Lend:"
          echo "$added" | sed 's/^/    - /'
        fi
        if [ -n "$removed" ]; then
          echo "  Removed vs morpho-blue:"
          echo "$removed" | sed 's/^/    - /'
        fi
        echo
      fi
      rm -f "$tmp_m" "$tmp_l"
    fi
  done < <(find "$LEND_DIR/src" -type f -name "*.sol" -print0 | sort -z)
} > "$OUT_FILE"