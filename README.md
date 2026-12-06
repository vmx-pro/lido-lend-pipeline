# lido-lend-pipeline (PUBLIC)

Generic, no-secrets GitHub Actions pipeline for security research on the Lido Lend (Morpho Blue fork) bug bounty scope. This repo contains **only** pipeline code (workflows + helper scripts). It intentionally contains **no findings, no PoCs, no harnesses, and no test results**.

## Design (two-repo)

- **This repo (public):** `lido-lend-pipeline` � generic workflow code only.
- **Private results repo:** `lido-lend-private-results` � all outputs/logs/reports/SUMMARY.md are committed here by workflows. (Later you can also keep private invariant tests/PoCs there.)

## Hard rules baked into workflows

- **No transactions ever.** No mainnet/public testnet txs. Fork checks use read-only `view` calls only.
- **No secrets in files.** Secrets are GitHub Actions secrets only.
- **No sensitive output in public logs.** Each step redirects tool stdout/stderr to files and prints only short status lines. No `upload-artifact` in this public repo.
- **Manual only.** Workflows trigger on `workflow_dispatch` only.
- Results are committed to the private repo using a token.

## Required GitHub Actions secrets (add in THIS public repo)

Add these yourself (I do not add them):

- `MAINNET_RPC_URL` � RPC endpoint used **only** for a local mainnet fork (read-only). 
- `RESULTS_REPO_TOKEN` � a fine-grained Personal Access Token scoped to **only** `vmx-pro/lido-lend-private-results` with **Contents: Read and write**.

Example (local, after you create the token):

```bash
gh secret set MAINNET_RPC_URL --repo vmx-pro/lido-lend-pipeline
gh secret set RESULTS_REPO_TOKEN --repo vmx-pro/lido-lend-pipeline
```

## Workflows

### 1) `baseline` (manual)
File: `.github/workflows/baseline.yml`

What it does (inside GitHub Actions runner only):
- Installs Foundry, Python + Slither + solc-select, Halmos, Medusa. Attempts Aderyn (best-effort; Aderyn upstream is retired per its official README, so install may be unavailable � recorded, not fatal).
- Clones targets (with `--recursive`):
  - https://github.com/lidofinance/lend
  - https://github.com/lidofinance/lend-irm
  - https://github.com/lidofinance/lend-markets
  - https://github.com/lidofinance/lend-guardian-daemon (src listed; built/tested only if Foundry project)
  - https://github.com/morpho-org/morpho-blue (for diff)
- Runs `forge build` and `forge test -vv` per Foundry repo (logs to files).
- Runs Slither (txt+json) and Aderyn (md) per repo (logs to files).
- Inventories existing fuzz/invariant tests (foundry config, test names, medusa/echidna configs) and runs invariant-pattern tests.
- Produces a **Morpho Blue vs Lido Lend diff report** (file + function-level) grouped by file.
- Builds a beginner-friendly `SUMMARY.md`.
- Redacts obvious secret patterns, then commits everything to the private results repo under `runs/<timestamp>-baseline-<run_id>/` and updates `latest/`.

Run it:
```bash
gh workflow run baseline --repo vmx-pro/lido-lend-pipeline
```

### 2) `fork-check` (manual)
File: `.github/workflows/fork-check.yml`

What it does:
- Installs Foundry.
- Runs a **read-only** Foundry test on a mainnet fork (`--fork-url $MAINNET_RPC_URL`) that performs only `view` calls against a few addresses from https://docs.lido.fi/lend/deployed-contracts/ (Morpho, wstETH, AdaptiveCurveIRM) to confirm the fork works.
- Writes a small summary and pushes results to the private repo under `runs/<timestamp>-fork-check-<run_id>/` and `latest-fork-check/`.

Run it:
```bash
gh workflow run fork-check --repo vmx-pro/lido-lend-pipeline
```

## Scope / targets

- https://github.com/lidofinance/lend
- https://github.com/lidofinance/lend-irm
- https://github.com/lidofinance/lend-markets
- https://github.com/lidofinance/lend-guardian-daemon
- Upstream reference: https://github.com/morpho-org/morpho-blue

## Safety notes

- Only free tools.
- Tool install steps follow official READMEs (Foundry official installer; Slither/solc-select/Halmos via pip; Medusa via `go install github.com/crytic/medusa@latest`). Aderyn is marked retired in its official README (binaries withdrawn) � the workflow records this and attempts a best-effort source build.
- Review outputs in the private repo; nothing sensitive is committed here.