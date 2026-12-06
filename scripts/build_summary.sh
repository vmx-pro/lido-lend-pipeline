#!/usr/bin/env bash
set -euo pipefail
# Build a beginner-friendly SUMMARY.md from collected artifacts.
# Usage: build_summary.sh <results_dir> <out_file>
RESULTS="$1"
OUT="$2"
mkdir -p "$(dirname "$OUT")"

status_line() {
  local f="$1"
  if [ -f "$f" ]; then
    local last
    last=$(tail -n 1 "$f" 2>/dev/null || true)
    echo "$last"
  else
    echo "(no output file)"
  fi
}

count_pattern() {
  local f="$1" pat="$2"
  if [ -f "$f" ]; then
    (grep -Eic "$pat" "$f" 2>/dev/null || true)
  else
    echo "0"
  fi
}

{
  echo "# Lido Lend Pipeline Summary (Beginner Friendly)"
  echo
  echo "Generated (UTC): $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
  echo
  echo "## What this is"
  echo "This is an automated, read-only security research pipeline for the Lido Lend (Morpho Blue fork) bug bounty."
  echo "It only builds/tests/analyzes code locally in GitHub Actions. It never sends transactions."
  echo
  echo "## 1) Build & Test Status"
  echo
  echo "| Repo | forge build | forge test |"
  echo "|---|---|---|"
  for repo in lend lend-irm lend-markets lend-guardian-daemon; do
    b="see logs/${repo}-build.txt"; t="see logs/${repo}-test.txt"
    if [ -f "$RESULTS/logs/${repo}-build.txt" ]; then b=$( [ $(grep -c "Error" "$RESULTS/logs/${repo}-build.txt" 2>/dev/null || true) -gt 0 ] && echo "errors (see logs/${repo}-build.txt)" || echo "ok (see logs/${repo}-build.txt)" ); fi
    if [ -f "$RESULTS/logs/${repo}-test.txt" ]; then t=$( grep -E "Failing|passed|failed" "$RESULTS/logs/${repo}-test.txt" | tail -n 1 | sed 's/|/\\|/g' || echo "see logs/${repo}-test.txt" ); [ -z "$t" ] && t="see logs/${repo}-test.txt"; fi
    echo "| ${repo} | ${b} | ${t} |"
  done
  echo
  echo "## 2) Static Analysis (Slither / Aderyn)"
  echo
  echo "Notes: counts below are rough keyword counts from the tool reports (for a quick glance). Open the linked files for details."
  echo
  for repo in lend lend-irm lend-markets; do
    s="$RESULTS/slither/${repo}.txt"
    a="$RESULTS/aderyn/${repo}.md"
    sh=$(count_pattern "$s" "High|Impact: High")
    sm=$(count_pattern "$s" "Medium|Impact: Medium")
    sl=$(count_pattern "$s" "Low|Impact: Low")
    si=$(count_pattern "$s" "Informational|Impact: Informational")
    echo "### ${repo}"
    echo "- Slither report: \`slither/${repo}.txt\` / \`slither/${repo}.json\` (rough counts � High:${sh} Medium:${sm} Low:${sl} Info:${si} keyword hits)"
    if [ -f "$a" ]; then
      echo "- Aderyn report: \`aderyn/${repo}.md\`"
    else
      echo "- Aderyn report: (not generated)"
    fi
    echo
  done
  echo "## 3) Existing Fuzz / Invariant Tests (found in repos)"
  echo
  for repo in lend lend-irm lend-markets lend-guardian-daemon; do
    inv="$RESULTS/fuzz/${repo}-inventory.md"
    echo "### ${repo}"
    if [ -f "$inv" ]; then
      echo "See \`fuzz/${repo}-inventory.md\` and \`fuzz/${repo}-run.txt\`."
      # show a small excerpt
      echo
      echo '```'
      sed -n '1,60p' "$inv"
      echo '```'
    else
      echo "(no inventory)"
    fi
    echo
  done
  echo "## 4) Morpho Blue vs Lido Lend Diff (priority review surface)"
  echo
  if [ -f "$RESULTS/diff/morpho-vs-lido.md" ]; then
    echo "Full diff: \`diff/morpho-vs-lido.md\`"
    echo
    echo "### Quick overview (first changed/added/removed entries)"
    echo
    echo '```'
    grep -nE "^### File:|^  Added in Lido Lend:|^  Removed vs morpho-blue:|^- src/.*\(removed" "$RESULTS/diff/morpho-vs-lido.md" | head -n 80 || true
    echo '```'
  else
    echo "(diff report not generated)"
  fi
  echo
  echo "## 5) Errors & How They Were Handled"
  echo
  if [ -f "$RESULTS/logs/errors.md" ]; then
    cat "$RESULTS/logs/errors.md"
  else
    echo "No errors recorded."
  fi
  echo
  echo "## What to look at next (beginner tips)"
  echo "- Start with the diff report: focus on functions that changed vs Morpho Blue (access control, math, callbacks, caps, bad debt)."
  echo "- Then read Slither/Aderyn high/medium items that fall inside those changed areas."
  echo "- Any failing invariant/fuzz test is a strong lead � reproduce locally on a fork (never mainnet)."
} > "$OUT"