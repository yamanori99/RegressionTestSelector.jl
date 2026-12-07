# AGENTS.md

## Goal

Make RegressionTestSelector.jl (RTS) work on Julia 1.14 while keeping 1.15 behavior unchanged. The result goes upstream (abap34/RegressionTestSelector.jl) as a PR opened by a human. Julia 1.13 is out of scope.

Julia 1.13 is in an investigation stage (branch `julia-1.13-spike`, fork-only, never offered upstream). While that investigation lasts, "1.13 is out of scope" does not apply to it; `julia-1.14` is untouched by it.

Background facts and the list of internal APIs RTS depends on: `notes/background.md`. Read it before stage 1.

## Hard rules

- Every commit must pass the full test suite on Julia 1.15.
- Never delete, skip, or loosen a test to make it pass. If an expected value must change, stop and report why.
- When behavior on 1.14 is uncertain, fall back to running all test items. Skipping a test that should run is the worst failure; running too many is acceptable.
- Do not add `export` or `public` names. Compat helpers are internal.
- Do not add dependencies. If one seems necessary (e.g. a pinned JuliaLowering package), stop and report.
- Do not push to upstream or open issues/PRs there.
- Temporary edits for experiments (e.g. relaxing `[compat] julia`) are never committed.

## Compat layer conventions (follow JETLS.jl)

- Put all version differences in one file, `src/compat.jl`. The rest of the code calls only its helpers.
- Branch with `@static if VERSION >= v"1.15.0-DEV.NNN"` and cite the upstream julia PR in a comment.
- Structure it so another Julia version can be added later.

## Stages

Stop after each stage, report, and wait for instructions.

| Stage | Work | Done when |
| --- | --- | --- |
| 0 | Run tests on 1.15 nightly | All pass; `versioninfo()` recorded in `notes/` |
| 1 | Survey API differences 1.14 vs 1.15; then run tests on 1.14 with compat temporarily relaxed | `notes/1.14-survey.md` lists each API as differs / same / unverified, and each 1.14 failure classified as load error / wrong selection / expected-value difference |
| 2 | Move one difference at a time into `src/compat.jl` | Tests pass on 1.14 and 1.15 |
| 3 | Soundness check: replay a repository's commit history; compare RTS-selected results with full runs, also with `RTS_SHUFFLE=on`, on both versions | No test that fails in a full run was skipped; any 1.14/1.15 selection difference is explained in `notes/` |
| 4 | Set `julia = "1.14 - 1.15"`, add 1.14 to the CI matrix | CI green on the fork |

Report format: what was done, results, open questions, proposed next step. Keep it short.

## Git

- Work on branch `julia-1.14`, never on `main`.
- One concern per commit. Commit messages and code comments in English.
- Rebase on upstream `main` regularly.
- `AGENTS.md`, `CLAUDE.md`, and `notes/` are untracked on `julia-1.14` (listed in `.git/info/exclude`). Never commit them there. Their shared copy lives on the orphan branch `fork-notes`; when asked to sync, update it via a separate worktree, not by switching branches.
- `julia-1.14` holds only commits meant for upstream. CI runs the action from the repository itself (`uses: ./`), so no fork-specific CI change is needed.
- `stage3` (branched from `julia-1.14`) and its workflow `.github/workflows/stage3.yml` with `.github/stage3/` are fork-only: they run the stage 3 replay on GitHub Actions of the fork and are never offered upstream. Do not rebase them into `julia-1.14`, and do not open a PR from `stage3` to upstream.
- `.git/info/exclude` is shared by all worktrees, so in the `fork-notes` worktree add files with `git add -f`.
- Ask before any `git push --force`.

## Environment

- macOS on Apple Silicon; the machine varies. Record `versioninfo()` with any timing you report. Switch Julia with juliaup: `julia +1.14`, `julia +nightly`.
- `nightly` may move past 1.15. Check `VERSION` before relying on it.
- Run tests: `julia +<channel> --project -e 'using Pkg; Pkg.test()'`
- Write each test log to a new file named with the Julia channel and a timestamp (e.g. notes/logs/1.14-20261207-0230.log). Never overwrite or reuse an existing log.
- Write helper scripts (comparison, aggregation, probes) in Julia, using only the standard library. Do not use Python. Use the shell only for short commands, and edit notes with the file editing tools.
