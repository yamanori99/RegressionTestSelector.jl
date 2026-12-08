# Stage 3 plan: replay upstream history on 1.14 and 1.15

## 現在の結論

- 実施済みの計画。結果の正は `stage3-result.md`。方法の記述 (Question 〜 Controls) はこのノートが正。
- **未確認:** `stage3-result.md` の What was not covered。


Status: runs on GitHub Actions of the fork (branch `stage3`, workflow `.github/workflows/stage3.yml`; both fork-only). The first plan was a local run (see "History of this plan").

## Question

For each of the last 20 commits of upstream `main`, does RTS select the same set of test items on 1.14 as on 1.15? (Agreed scope: this comparison only. The check against full runs, `RTS_SHUFFLE=on`, and mutation of `decode_edges!` branches are not part of it.)

## What is replayed

The package under test is this repository itself: its tests are test items run by its own selector, as in `.github/workflows/CI.yml`. Upstream `main` at `87f3895` (fetched 2026-12-07) is linear: no merge among the last 20 commits. The range is fixed by hash (`TOP` in the workflow), so a later push to upstream does not change it.

20 steps, each a pair (parent → commit); the commit of step 20 is `TOP`.

| Step | Commit | Parent | Subject |
| --- | --- | --- | --- |
| 1 | a635d8a | dc4551c | List only the extensions in extension_names |
| 2 | 363d169 | a635d8a | Keep locations as files and lines |
| 3 | 43f9885 | 363d169 | Keep callees in explanations as code |
| 4 | 58d3a7f | 43f9885 | Find test item modules in a registry |
| 5 | 6715730 | 58d3a7f | Name modules in their header definitions |
| 6 | 0a16b76 | 6715730 | Compare other definitions by file and code |
| 7 | 5a595da | 0a16b76 | Keep changed types as definitions |
| 8 | 284028b | 5a595da | Keep qualified names as module paths |
| 9 | a7e7c1d | 284028b | tweak README |
| 10 | a46b451 | a7e7c1d | Read exports from bindings |
| 11 | 211d655 | a46b451 | Move files and io out of core |
| 12 | 3c28018 | 211d655 | Split large source files |
| 13 | 33f901d | 3c28018 | Rethrow interrupts in catch blocks |
| 14 | 706103f | 33f901d | Read project files in one place |
| 15 | fff6857 | 706103f | Name constants in one place |
| 16 | 4554165 | fff6857 | Rename and share helpers |
| 17 | 0c5e2c3 | 4554165 | Tidy handler records |
| 18 | c4ed240 | 0c5e2c3 | Simplify Dispatch change |
| 19 | 52975e1 | c4ed240 | Split Recorder and runner |
| 20 | 87f3895 | 52975e1 | Simplify graph traversals |

The job takes step `n` from `git rev-list --reverse --parents -n 20 87f3895` (line `n`: commit, parent), so the table is checked by the job itself; `result.tsv` of each artifact has the `child` and `parent` it used.

## How the replay runs on Actions

One job per (step, Julia): `step` 1..20 × `julia` 1.14, 1.15, on `ubuntu-latest`, `fail-fast: false`. Linux only. A push to `stage3` (and nothing else) starts it.

- **Which steps run** is the `STEPS` variable in the `env:` of the workflow (`"20"`, `"1-20"`, `"3,5,20"`). A small `matrix` job expands it into the matrix.
- **Julia** is downloaded from the nightlies bucket by commit, as `.github/actions/julia` does for 1.15 (which is 1.15-only, so it is not used): 1.14 = `ae67d51790` (`1.14.0-beta2`, `bin/linux/x86_64/1.14/…`), 1.15 = `71b65b3a0a` (the pin of CI, 1.15.0-DEV.1108, `bin/linux/x86_64/1.15/…`). The job checks that the build's commit starts with the pin. The local builds of the first, abandoned local run (1.15.0-DEV.1083) are not the ones used.
- **The job** (`.github/stage3/run.jl`, Julia, standard library only; run from a copy in `$RUNNER_TEMP` because the checkouts replace the working tree):
  1. `git checkout --force <parent>`; relax the compat (`julia = "1.15"` → `"1.14, 1.15"` in `Project.toml` and `RegressionTestSelectorCLI/Project.toml`; the same edit for both Julia versions, none of the 20 commits touches either file; never committed).
  2. **Record** every test item: `RTS_MODE=record Pkg.test()` (writes `.rts/trace.tsv`). Its exit status, the summary line and the Julia named in the trace are kept.
  3. `git checkout --force <commit>`; relax again.
  4. **Plan**, twice (A and B): `RTS_MODE=plan RTS_EXPLAIN=on Pkg.test()`. Plan mode selects as `MODE_SELECT` does and runs nothing (`select_items` in `src/runner.jl`); it writes `.rts/report.tsv` (`scope`, then `item <name> run|skip <why>`). Both reports and both logs are kept.
- **Artifact** `stage3-step<N>-julia<V>`: `result.tsv` (step, commits, Julia, record exit/seconds/summary, whether a trace was written and the Julia it names, plan exits, and the A-vs-B comparison), `record.log`, `planA.log`, `planB.log`, `planA.report.tsv`, `planB.report.tsv`, `versioninfo.txt`, `selftest.log`.
- `rts ci` is not used: it needs the GitHub event and a base branch. Plan and record through the environment variables are what `ci` calls underneath (`run_tests` with `EnvVars`). The digests of files that the tests do not follow (`files.tsv`, written by `ci`) are therefore not used; both versions miss them equally.

Helper scripts are Julia (AGENTS.md): `compare.jl`, `compare_selftest.jl` (in `notes/scripts/`, copied to `.github/stage3/` on the branch), `run.jl`, `limited.jl` (the time limit of a test run, in Julia, not the `timeout` command), and `aggregate.jl` (after the run).

## Comparison (after the run, locally)

`gh run download` collects the artifacts; for each step, `julia notes/scripts/compare.jl <1.14>/planA.report.tsv <1.15>/planA.report.tsv`:

- **EQUAL** when the set of test items with `run` is the same on 1.14 and 1.15. This is the criterion.
- Also reported, not part of the criterion: the `scope` line, and whether the `why` texts are identical.
- The lists of test items must be the same on both sides (same names), else the step is NOT_COMPARABLE.

A difference is explained with the `RTS_EXPLAIN=on` output (`planA.log`) of both versions, and is written up in `notes/`. A difference is **not** assumed to be a bug: the direction matters. One side selecting more items is the safe direction (AGENTS.md: running too many is acceptable); one side skipping an item that the other runs needs to be explained.

## Controls, before the 20 steps

Step 20 and the controls run first (`STEPS: "20"`); if they come out as expected, `STEPS` is set to `"1-20"`.

1. **Determinism**: every job plans twice (A and B) on the same version; `result.tsv` has their comparison (`plan_AB`). If they differ, the comparison across versions is meaningless until that is understood.
2. **The comparison can fail**: every job first runs `compare_selftest.jl` (synthetic reports: identical, only the seconds changed, one decision changed, one item missing) and keeps `selftest.log`; the job fails if the comparison does not behave as expected.
3. **No recording crosses versions**: each job runs one Julia and records in its own fresh checkout, so a plan reads only a recording of the same job. Checked from `result.tsv`: `trace_julia` is the Julia of the job (`julia`). (An error "recording of version N, not M" in a plan log was first meant as a sign of a recording from another build, but it also appears when a commit raises `TRACE_VERSION`, as steps 8, 10 and 17 do; it is not used as a check. See `notes/stage3-result.md`.)

Also expected from step 20 (not a control): the record at the parent passes every test item on both versions on Linux (1120/1120 on macOS with the local builds).

## How to read the result

- Many of the 20 commits are refactorings ("Split large source files", "Simplify …"). A refactoring may make a selection that is **everything** (`scope` = all) on both versions; then equality is trivially true. The write-up lists, per step, the `scope` and the number of items that run, and counts how many steps were not trivial. If most of them select everything, the replay is weak evidence and the notes say so. (In the local controls, step 20 selected everything: "a method that may have run when the package loaded changed or reads a changed type".)
- Equal selections show that 1.14 and 1.15 agree on these commits. They do not show that the selection is sound (not compared with the failures of a full run here). The record at each parent gives a full-run result per version; it is reported, but it is not the aim.
- The `_topmod` difference of `notes/1.14-survey.md` (a `baremodule` with its own top module) is not exercised by this repository's code. It is not covered by this replay.
- Each state is recorded once per step, because the jobs are independent (the parent of step `n+1` is the commit of step `n`, recorded again in its own job). This costs 20 records per version, in parallel.

## Open

- Whether a state fails to load or to pass on one version: then the plan of that job has no recording (or one of a failing run), and the step is reported as such instead of skipped silently.
- Platform: the first local run was on macOS/arm64, this one on Linux/x86_64.

## History of this plan

1. Local run (macOS), one clone per version, a sequential replay of 21 states. Controls passed; steps 1-5 were compared (all select everything and agree: `notes/stage3-local-partial.md`, `notes/stage3-controls.md`, `notes/scripts/replay.sh`). Stopped by instruction after step 5's plan.
2. This version: GitHub Actions, one job per step and version.
