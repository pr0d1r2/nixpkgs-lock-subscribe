# SPEC -- nixpkgs-lock-subscribe

## §G GOAL

CLI tool — subscribe nix flake repos to centralized nixpkgs pin via nixpkgs-lock. Rewrites `nixpkgs` input → `nixpkgs.follows = "nixpkgs-lock/nixpkgs"`, installs daily cron workflow for auto-pull. Run once per repo → self-sustaining. `nix run github:pr0d1r2/nixpkgs-lock-subscribe`.

## §C CONSTRAINTS

- C1: Nix flake — `apps.default` via `writeShellApplication`, runnable via `nix run`
- C2: Bash script core — runtime deps: `gh`, `git`, `nix`, `gnused`, `gnugrep`, `jq`
- C3: Public repos only (private = future scope)
- C4: Idempotent — re-run on subscribed repo = no-op | cron fix
- C5: Cross-platform — Linux & macOS (GNU sed via nix, no `open -a`)
- C6: Zero config — derives owner/email from `gh api /user` & `git config`
- C7: Pull model — installs cron in target repo, no cross-repo auth
- C8: MIT license
- C9: Pin pattern derived from nixpkgs-lock `flake.nix` (T4)
- C10: Workflow template embedded — `update-pins.yml` with `peter-evans/create-pull-request`
- C11: CI via nix-lefthook-ci-action — serial chain: linux → linux-arm → macos
- C12: Lefthook shell linting — shellcheck, shfmt, bats-unit, bats-parse
- C13: LLM-generated, validated via CI

## §I INTERFACES

- I.cli.all: `nix run .` → subscribe all public repos with direct nixpkgs pin
- I.cli.glob: `nix run . -- 'nix-*'` → subscribe matching repos
- I.cli.url: `nix run . -- https://github.com/owner/repo` → subscribe single repo
- I.cli.dry: `--dry-run` → show what would change, no PRs (§T.T10)
- I.cli.status: `--status` → subscription state per repo (§T.T11)
- I.cli.help: `--help` → usage (§T.T5b)
- I.workflow: `.github/workflows/update-pins.yml` — installed in target repos
- I.branch: `feat/nixpkgs-lock-follows` — PR branch in target repos
- I.cron: downstream cron `30 3 * * *` (5:30 AM CEST) — 30 min after nixpkgs-lock `0 3`

## §V INVARIANTS

- V1: ⊥ hardcoded usernames, emails, repo owners in script
- V2: `sed -i` ! work on both Linux & macOS (GNU sed via nix `writeShellApplication`)
- V3: re-run on subscribed repo with correct cron → zero git operations
- V4: re-run on subscribed repo with wrong cron → PR to fix cron only
- V5: ⊥ PR created if `nix flake update` fails — report & continue
- V6: ⊥ OS-specific commands (`open -a Safari`, `xdg-open`)
- V7: `--dry-run` ! produce zero side effects (§T.T10)
- V8: single repo URL mode ! skip "list all repos" API call
- V11: re-run with existing PR → report as succeeded, not failed
- V12: empty repo match → explicit error message, not silent exit
- V9: nixpkgs channel pattern derived from nixpkgs-lock `flake.nix`
- V10: ∀ target repo → `nix flake check --no-build` passes before PR

## §T TASKS

| id | st | desc | cites |
|----|----|------|-------|
| T1 | x | `flake.nix` with bash script as `apps.default` via `writeShellApplication` | C1,C2 |
| T2 | x | core subscribe logic — rewrite flake.nix, install update-pins.yml, PR | C7,C10,I.workflow |
| T3 | x | cron fix mode — detect drift in already-subscribed repos, PR to correct | V3,V4,I.cron |
| T4 | x | detect nixpkgs channel from nixpkgs-lock `flake.nix` instead of hardcode | C9,V9 |
| T5 | x | CLI: single repo URL (validates owner matches authenticated user) | I.cli.url,V8 |
| T5b | x | CLI: `--help` | I.cli.help |
| T6 | x | CLI: glob pattern as positional arg | I.cli.glob |
| T7 | x | zero config — derive owner/email from gh/git | C6,V1 |
| T8 | x | cross-platform — GNU sed via nix, no OS-specific commands | C5,V2,V6 |
| T9 | x | CI — nix-lefthook-ci-action on 3 platforms | C11 |
| T10 | x | `--dry-run` mode | I.cli.dry,V7 |
| T11 | x | `--status` mode — show subscription state per repo | I.cli.status |
| T12 | x | bats unit tests for current script logic | C12 |
| T13 | x | lefthook config — shellcheck, shfmt, bats, yamllint, etc. | C12 |
| T14 | x | error recovery — partial failure resume, no `--force` push | V5 |
| T15 | x | summary report (succeeded/skipped/failed) | - |
| T16 | x | SPEC.md | - |
| T17 | x | handle existing PR on re-run — report as succeeded | V11 |
| T18 | x | empty pattern match → explicit error message | V12 |
| T19 | x | CI serial chain: linux → linux-arm → macos | C11 |
| T20 | x | check order: nixpkgs-lock before direct pin | V3,V4 |

## §B BUGS

| id | date | cause | fix |
|----|------|-------|-----|
| B1 | 2026-07-14 | `lefthook.yml` invoked `lefthook-markdownlint-agentic`, a command not provided by the `nix-dev-shell-agentic` ci devShell (only `lefthook-markdownlint`/`lefthook-yamllint` exist) → CI `markdownlint-agentic` hook exited 127 (`No such file or directory`) | Removed the `markdownlint-agentic` command from `pre-commit` and `pre-push` in `lefthook.yml` |
| B2 | 2026-07-20 | `nix run .#confirm` coherence check failed: `lefthook-markdownlint`, `lefthook-markdownlint-agentic`, `lefthook-yamllint` referenced in `lefthook.yml` but not on PATH — confirm app's `runtimeInputs` lacked materialization packages; also unused `nix-dev-shell-agentic` in outputs (deadnix), execute bit on `.sh`, missing `.nix-embedded-shell-allowlist` | Added `mat.packages` to confirm app `runtimeInputs`, dropped unused output arg, `chmod -x` script, added allowlist |
| B3 | 2026-08-03 | Updated `flake-manifest` guard rejected helper bindings and an inline `let` in `flake.nix`; strict mode requires outputs delegation | Moved the outputs implementation to `outputs.nix` and reduced `flake.nix` to a thin manifest delegation |
| B4 | 2026-08-06 | `lock-graph-check` found two `nixpkgs` lock nodes because `set-and-setting` resolved its own `nixpkgs-lock` input independently | Made `set-and-setting/nixpkgs-lock` follow the root `nixpkgs-lock` input and regenerated `flake.lock` |
| B5 | 2026-08-18 | Guardrails expected the standard `actions` lefthook fragment, but the fragment list in `flake.nix` and `outputs.nix` omitted it, causing generated `lefthook.yml` fidelity/completeness checks to fail | Added the `actions` fragment to both declarations |
| B6 | 2026-08-18 | `nix flake check` failed while evaluating the actionlint check because the pinned shared helper passed `"^.github/workflows/.*"` as a string to the current Nixpkgs `sourceByRegex` API, which now requires a list | Kept the actionlint gate and defined a repository-local workflow check that invokes `pkgs.actionlint` directly |
| B7 | 2026-08-18 | `linter-coverage-check` required the repository-specific `config/linter-coverage-exemptions.yml`, but the generated repository did not include it | Added the standard linter-coverage exemption policy |
| B8 | 2026-08-18 | `nixfmt-check` rejected the custom `actionlint` check composition in `outputs.nix` because its attribute-set merge was not in canonical Nix formatting | Applied `nixfmt-rfc-style` formatting to `outputs.nix` |
| B9 | 2026-08-18 | `nix flake check` failed while evaluating the standard actionlint check because the shared helper passed a workflow regex string to the current Nixpkgs `sourceByRegex` API, which requires a list | Overrode the consumer `checksFor` helper to retain all standard checks and run `pkgs.actionlint` directly |
| B10 | 2026-12-08 | `shfmt-check` failed in CI: `.editorconfig` declared `switch_case_indent = true` for `*.sh`, but the scripts keep `case` patterns unindented, so shfmt reported a diff | Set `switch_case_indent = false` in `.editorconfig` to match the existing script style |
