# Stage 3 result: replay of the last 20 upstream commits on 1.14 and 1.15

## 現在の結論

- 1.14 と 1.15 の選択に違いは見つからなかった。ただし**選択の精度の根拠にはならない**: 通常のテスト項目の間で選択を比べた手順は0 (根拠: Verdict、Counts)。
- **未確認:** macOS、`RTS_SHUFFLE`、全件実行の失敗との比較、`_topmod` (根拠: What was not covered)。


Run 2026-12-07 on GitHub Actions of the fork (`ubuntu-latest`, x86_64). Branch `stage3` (fork-only), commits `e5c42ca` (workflow) and `13ca716` (`STEPS: "1-20"`). Method: `notes/stage3-plan.md`. Range: the 20 commits below upstream `main` `87f3895`.

| | Julia | Build |
| --- | --- | --- |
| 1.14 | 1.14.0-beta2 | `ae67d51790a` (nightlies bucket, `release-1.14`; the job checks the commit) |
| 1.15 | 1.15.0-DEV.1108 | `71b65b3a0ae` (the pin of CI) |

Runs: `47687862374` (step 20 and the controls first, as agreed) and `47691054336` (all 20 steps, 40 jobs, all jobs green). Small files of the artifacts (`result.tsv`, the reports, `selftest.log`, `versioninfo.txt`) are in `notes/stage3-artifacts/`; the logs stay in the Actions artifacts (`stage3-step<N>-julia<V>`). Aggregated by `notes/scripts/aggregate.jl`, compared by `notes/scripts/compare.jl`.

## Verdict

**No difference between 1.14 and 1.15 was found, but the replay says little about the selection itself.**

- In 17 of 20 steps both versions select the same set of test items. In the other 3, neither version could select (see below), with the same message on both.
- Of the 17, **16 select every test item on both versions**, so equality there is trivial. The 1 other step (9, "tweak README") selects 51 of 144 items on both versions, and those 51 are exactly the `@noskip` items that always run (a README change). So **no step exercised a selection among ordinary test items**: the replay does not test the selection's precision, or that 1.14 and 1.15 skip the same ordinary items.
- Why everything was selected: for the changes of these commits the selector's own fallbacks apply (reasons in the reports: "a method that may have run when the package loaded changed or reads a changed type" in 8 steps; "the tests load packages that depend on the package (RegressionTestSelectorCLI), whose code that ran when they were precompiled may have used a method…" in 3; "another environment: the code of RegressionTestSelectorCLI changed" in 3; "a name of the package means something else" in 1; "a definition that is not a method changed" in 1). The repository tests itself, so a change to its core code selects everything.
- The full record (every test item) passed at all 20 parents on both versions: 1.14 20/20, 1.15 20/20 (1082 to 1120 items).

## Steps

Columns: `scope` and `ran` are from `planA.report.tsv` of each version; `items` is the number of test items of the child commit; `A = B` is plan A against plan B of the same job (determinism); the last two columns are the full record at the **parent** of the step (so the number of passed items is that of the parent, not of the child). Times on Actions vary between runners and are not a comparison.

| Step | Commit | Subject | scope 1.14 | scope 1.15 | ran 1.14 | ran 1.15 | items | same set | A = B (1.14 / 1.15) | full record 1.14 | full record 1.15 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | a635d8a | List only the extensions in extension_names | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1082 1082 13m30.0s | pass 1082 1082 13m24.4s |
| 2 | 363d169 | Keep locations as files and lines | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1082 1082 14m04.2s | pass 1082 1082 13m07.0s |
| 3 | 43f9885 | Keep callees in explanations as code | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1083 1083 10m10.2s | pass 1083 1083 13m14.6s |
| 4 | 58d3a7f | Find test item modules in a registry | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1083 1083 13m26.3s | pass 1083 1083 13m58.7s |
| 5 | 6715730 | Name modules in their header definitions | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1084 1084 10m29.1s | pass 1084 1084 13m32.4s |
| 6 | 0a16b76 | Compare other definitions by file and code | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1085 1085 10m32.3s | pass 1085 1085 10m03.8s |
| 7 | 5a595da | Keep changed types as definitions | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1085 1085 14m12.9s | pass 1085 1085 11m32.7s |
| 8 | 284028b | Keep qualified names as module paths | refused | refused | - | - | - | **format change**: "version 12 → 13" on both | refused / refused | pass 1085 1085 10m33.1s | pass 1085 1085 10m25.9s |
| 9 | a7e7c1d | tweak README | some | some | 51 | 51 | 144 | yes | yes / yes | pass 1097 1097 15m24.6s | pass 1097 1097 10m39.4s |
| 10 | a46b451 | Read exports from bindings | refused | refused | - | - | - | **format change**: "version 13 → 14" on both | refused / refused | pass 1097 1097 12m57.0s | pass 1097 1097 14m52.8s |
| 11 | 211d655 | Move files and io out of core | all | all | 145 | 145 | 145 | yes | yes / yes | pass 1116 1116 12m40.9s | pass 1116 1116 12m48.2s |
| 12 | 3c28018 | Split large source files | all | all | 145 | 145 | 145 | yes | yes / yes | pass 1116 1116 16m03.9s | pass 1116 1116 13m56.4s |
| 13 | 33f901d | Rethrow interrupts in catch blocks | all | all | 145 | 145 | 145 | yes | yes / yes | pass 1116 1116 10m48.4s | pass 1116 1116 15m35.1s |
| 14 | 706103f | Read project files in one place | all | all | 146 | 146 | 146 | yes | yes / yes | pass 1116 1116 10m39.1s | pass 1116 1116 15m32.3s |
| 15 | fff6857 | Name constants in one place | all | all | 146 | 146 | 146 | yes | yes / yes | pass 1119 1119 16m10.3s | pass 1119 1119 15m23.4s |
| 16 | 4554165 | Rename and share helpers | all | all | 146 | 146 | 146 | yes | yes / yes | pass 1119 1119 12m52.7s | pass 1119 1119 12m20.4s |
| 17 | 0c5e2c3 | Tidy handler records | refused | refused | - | - | - | **format change**: "version 14 → 15" on both | refused / refused | pass 1119 1119 16m37.1s | pass 1119 1119 13m22.0s |
| 18 | c4ed240 | Simplify Dispatch change | all | all | 147 | 147 | 147 | yes | yes / yes | pass 1120 1120 16m23.0s | pass 1120 1120 19m42.4s |
| 19 | 52975e1 | Split Recorder and runner | all | all | 147 | 147 | 147 | yes | yes / yes | pass 1120 1120 15m44.5s | pass 1120 1120 15m29.3s |
| 20 | 87f3895 | Simplify graph traversals | all | all | 147 | 147 | 147 | yes | yes / yes | pass 1120 1120 14m37.7s | pass 1120 1120 10m53.1s |

Step 20 was also run in the first run (`47687862374`): the same result (`all`, 147/147, equal).

## Counts

- Steps: 20. Same set of test items selected: 17. Different: 0. Not comparable: 0.
- Recording of an older format refused, the same on both versions: 3 (steps 8, 10, 17).
- Both versions select every test item (trivially equal): **16**.
- Both versions select only some test items: **1** (step 9). It is the only step that was not an all-selection, but it selects only the 51 `@noskip` test items, so it is **not a meaningful comparison either: 0 steps compared a selection among ordinary test items**.
- One version selects every item and the other only some: 0.

## Steps 8, 10 and 17: the recording of the parent is refused

At these steps the commit raises `TRACE_VERSION` of the recording format (checked in the source: 12 → 13 at `284028b`, 13 → 14 at `a46b451`, 14 → 15 at `0c5e2c3`). The plan of the child reads the recording that the parent wrote and stops: `.rts/trace.tsv is a recording of version 12, not 13` (`planA.log` kept in `notes/stage3-artifacts/`). This is the same on both versions. The command line of a job (`record_reason` in `RegressionTestSelectorCLI`) treats it as a reason to record again, i.e. to run every test item, so the real CI would have run everything at these steps. They are therefore "select everything" on both versions in effect, but plan mode has no report, and that was not compared.

## Controls

All as expected in every one of the 40 jobs:

1. **Determinism**: plan A and plan B of one job are EQUAL (same run set, scope and `why` texts) where a report exists (34 of 40 jobs; the 6 jobs of steps 8, 10, 17 have no report).
2. **The comparison can fail**: `compare_selftest.jl` ran first in every job and gave the expected result (identical: EQUAL; only the seconds: EQUAL; one decision changed: DIFFERENT; one item missing: NOT_COMPARABLE). The same four cases were also run locally on 1.14 and nightly.
3. **No recording crosses versions**: in every job the trace names the Julia of that job (`trace_julia` equals `julia` in `result.tsv`: `1.14.0-beta2 ae67d51790a`, `1.15.0-DEV.1108 71b65b3a0ae`).

## What was not covered

- macOS (the first local run, steps 1-5 on macOS with 1.15.0-DEV.1083, agreed: `notes/stage3-local-partial.md`); here Linux only.
- Only plan mode was compared, with no assumptions (`RTS_ASSUME` unset), as CI uses it. The selection after an actual change of an ordinary test item (the cases that the replay was meant to show) is not in these 20 commits. Evidence for that is the 1.14 run of the repository's own test suite, which passed 1120/1120 (stage 1, and the full records here), together with the negative controls of `notes/1.14-survey.md`.
- `RTS_SHUFFLE=on` and the comparison with the failures of a full run (the rest of stage 3 in AGENTS.md) were not done: the scope of this run was the comparison across versions only.
- The `_topmod` difference (`notes/1.14-survey.md`): this repository has no module with its own top module.
- 1.14.0-beta2 is a beta.

## Problems found and fixed while preparing the Actions run

1. In a local dry run of `run.jl`, the child `julia` that runs `Pkg.test()` was the one on `PATH` (juliaup's default, 1.13.4), not the Julia running the script (`julia +1.14` ...), and `Pkg` refused the project: `compat entry "julia = 1.14, 1.15" does not include Julia version 1.13.4`. Fixed: the child is started from `Sys.BINDIR` / `Base.julia_exename()`, the Julia that runs the script.
2. The same script, as a top-level script, assigned `rc` in a loop where a global of that name existed, which Julia reports as an ambiguous soft-scope assignment. Fixed with `local rc`.
3. Asked for after that: the 1-hour limit relied on the `timeout` command, which macOS lacks. It is now a Timer and `kill` of the process group in Julia (`limited.jl`, tested in `notes/scripts/limited_test.jl` on 1.14 and nightly: normal exit, failing exit, timeout, a child process that keeps running, SIGTERM ignored then SIGKILL) and was exercised once in a real job with a 90-second limit (exit 124, nothing left running).
