# Stage 3 plan: replay upstream history on 1.14 and 1.15

Status: **plan only; nothing has been run.** Written 2026-12-07.

## Question

For each of the last 20 commits of upstream `main`, does RTS select the same set of test items on 1.14 as on 1.15? (Agreed scope: this comparison only. The check against full runs, `RTS_SHUFFLE=on`, and mutation of `decode_edges!` branches are not part of it.)

## What is replayed

The package under test is this repository itself: its tests are test items run by its own selector, as in `.github/workflows/CI.yml`. Upstream `main` at `87f3895` (fetched 2026-12-07) is linear: no merge among the last 20 commits. The range is fixed by hash, so a later push to upstream does not change it.

20 steps, each a pair (parent → commit). The 21 states are `S0` = `dc4551c` (the parent of step 1) and `S1..S20` = the commits of the table, in order.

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

(The list is `git rev-list --parents -n 20 87f3895`, oldest first. Recheck it with that command before the run.)

## How one version runs the replay

One clone of the repository per Julia version, in its own directory (`replay-1.14`, `replay-1.15`, next to each other, not inside the working repo). A recording is tied to the package directory and to the Julia build, so each clone is used by one version only, and the clones do not share `.rts`. The two versions run in parallel.

| Version | Julia |
| --- | --- |
| 1.14 | `julia +1.14` = 1.14.0-beta2 (`ae67d51790a`) |
| 1.15 | `julia +nightly` = 1.15.0-DEV.1083 (`2f52d9d0d22`); check `VERSION` first, since `nightly` may move. The CI pin is 1.15.0-DEV.1108 (`71b65b3a0a`), which differs from the local build |

Per clone, for the states `S0 .. S20`:

1. `git checkout --force <S_k>` (a clean checkout; `.rts/` is untracked and survives).
2. Relax the compat: in `Project.toml` and `RegressionTestSelectorCLI/Project.toml`, `julia = "1.15"` → `julia = "1.14, 1.15"`. **Both versions get the same edit**, so the files that RTS reads are identical on both sides. Neither the edit nor `Manifest.toml` is committed (the working tree is a throwaway clone). None of the 20 commits touches either `Project.toml`, so the edit is a constant.
3. If `k > 0`: **plan** with the recording of `S_(k-1)`:
   `RTS_MODE=plan RTS_EXPLAIN=on julia +<channel> --project -e 'using Pkg; Pkg.test()'`
   Plan mode selects as `MODE_SELECT` does and runs nothing (`select_items` in `src/runner.jl`). It writes `.rts/report.tsv` (`scope`, then `item <name> run|skip <why>` per test item). Keep a copy of the report and the stdout (the explanation), named by step.
4. **Record** the state: `RTS_MODE=record julia +<channel> --project -e 'using Pkg; Pkg.test()'`. This runs every test item (about 10 minutes) and writes `.rts/trace.tsv` for the next step. Keep the exit status and the summary line: it is also a full run of the suite on this commit, so a failure on one version only shows up here.
5. Do not run `rts ci`: it needs the GitHub event and a base branch. Plan and record through the environment variables are what `ci` calls underneath (`run_tests` with `EnvVars`). The digests of files that the tests do not follow (`files.tsv`, written by `ci`) are therefore not used; both versions miss them equally.

Each test run writes its log to a new file named with the channel and a timestamp, as AGENTS.md asks: `notes/logs/<channel>-<YYYYmmdd-HHMM>-replay-<sha>-<plan|record>.log`. The copies of `report.tsv` go to `notes/logs/replay-<channel>-<sha>.report.tsv` (new files; a rerun uses a new timestamp in the name instead of overwriting). Cost: 21 records and 20 plans per version, about 4 hours with both versions in parallel (an earlier parallel pair of full runs took 11 minutes each).

## Comparison

For each step `k` (commit `S_k`), from the two `report.tsv`:

- **Equal** when the set of test items with `run` is the same on 1.14 and 1.15. This is the criterion.
- Also reported, not part of the criterion: the `scope` line, and whether the `why` texts are identical.
- Also: the list of test items must be the same on both sides (same names), else the step is reported as not comparable.

A difference is explained with the `RTS_EXPLAIN=on` output of both versions and the two recordings, and is written up in `notes/`. A difference is **not** assumed to be a bug: the direction matters. One side selecting more items is the safe direction (AGENTS.md: running too many is acceptable); one side skipping an item that the other runs needs to be explained.

## Controls, before the 20 steps

1. **Determinism**: on one pair (step 20), plan twice on the same version and compare the two reports. If they differ, the comparison across versions is meaningless until that is understood.
2. **The comparison can fail**: run the comparison script once on a report and a copy of it with one `run` changed to `skip`, and check that it reports a difference.
3. **No recording crosses versions**: a plan reads the recording that the same clone wrote, so a 1.14 plan never reads a 1.15 recording. The clone per version enforces this; the plan of step 1 in each clone is checked for an error about the recording's version (`TRACE_VERSION`).

## How to read the result

- Many of the 20 commits are refactorings ("Split large source files", "Simplify …"). A refactoring may make a selection that is **everything** (`scope` = all) on both versions; then equality is trivially true. The write-up lists, per step, the `scope` and the number of items that run, and counts how many steps were not trivial. If most of them select everything, the replay is weak evidence and the notes say so.
- Equal selections show that 1.14 and 1.15 agree on these commits. They do not show that the selection is sound (not compared with the failures of a full run here). The records give the full-run result of every state on each version for free; they are kept and reported, but not the aim.
- The `_topmod` difference of `notes/1.14-survey.md` (a `baremodule` with its own top module) is not exercised by this repository's code. It is not covered by this replay.

## Open

- Whether a state of the last 20 commits fails to load or to pass on one version: then there is no recording for the next step, and that step is reported as not comparable instead of skipped silently. Decide when it happens.
- Whether to repeat with the CI-pinned builds (1.15.0-DEV.1108, and the pinned 1.14 of the stage 4 plan) once they are chosen.
- Which number of commits is enough if the cost matters: the plan keeps 20, as agreed.
