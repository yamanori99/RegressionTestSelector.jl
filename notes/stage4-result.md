# Stage 4 result (2026-12-07)

## 現在の結論

- 1.14 対応の4コミットは fork の CI (2 OS × 2版) と E2E で合格した (根拠: CI on the draft PR、E2E on 1.14)。
- その後、上流にマージされた (`b025580`)。fork の draft PR #1 は閉じた (2026-12-07)。
- **未確認:** CI の各ジョブが実行した52項目の名前は、手元の再現でしか見ていない (根拠: The 52 selected items)。


Branch `julia-1.14` (4 commits on upstream `87f3895`), draft PR #1 inside the fork (`julia-1.14` -> `main`). Nothing was created upstream. The fork's `main` was fast-forwarded from `211d655` to `87f3895` (approved).

| Commit | Change | Checked by |
| --- | --- | --- |
| `5ff29f8` | `.github/actions/julia`: input `version` (default 1.15; 1.14 pinned `ae67d51790`) | CI only (and the URLs: HTTP 200 for both platforms and versions) |
| `aafdafe` | `CI.yml`: `julia` axis (1.14, 1.15), comment updated | CI only |
| `089a258` | both `Project.toml`: `julia = "1.14 - 1.15"` | local nightly 1120/1120 |
| `b7859bf` | `action.yml` description | local nightly 1120/1120; 1.14 1120/1120 |

README not committed: `notes/readme-draft.md`.

## CI on the draft PR (run 47751297265)

| | attempt 1 (no recording yet) | attempt 2 (rerun) |
| --- | --- | --- |
| ubuntu 1.14 | success; all items run and recorded | success; scope `some`, 52 of 147 items run |
| ubuntu 1.15 | success; same | success; same |
| macos 1.14 | success; same | success; same |
| macos 1.15 | success; same | success; same |

Julia in the jobs: 1.14.0-beta2 `ae67d51790a`, 1.15.0-DEV.1108 `71b65b3a0ae`. In attempt 2 all four jobs report `52 of 147 test items run`, `scope = "some"`, `selection.reason = ""`, so a recording was restored and a selection was made on both versions and both systems. Which items the 52 are: see the last section.

## E2E on 1.14 (run 47754810464, branch `e2e-1.14`, once, by hand)

Success, all steps: Julia 1.14.0-beta2 `ae67d51790a`; recorded, then `skipped/false/true` with nothing changed, then `selected/false/true` after a method change. The branch holds one `[fork-only]` commit that gives the Julia action `version: "1.14"`; it is never offered upstream. The E2E of the PR (1.15) also passed.

## The 52 selected items (local reproduction, not read from CI)

The CI logs print only the count (`52 of 147`), no item names, and the runs left no artifact, so the names cannot be taken from the four CI jobs. Reproduced instead: `b7859bf` (the head of the PR when CI ran) cloned, a full record, then `plan` with `RTS_EXPLAIN=on` on the same commit (as the rerun did: it restored the recording of attempt 1, which has the same `github.sha`), on 1.14.0-beta2 and on nightly. Logs: `notes/logs/{1.14,nightly}-20261207-143349-ci52-{record,plan}.log`; reports: `notes/ci52-report-{1.14,nightly}.tsv`.

- Both versions: `scope some`, **52 of 147 items run**, the same count as the four CI jobs.
- The two lists of the 52 names are **identical** (`diff` empty); the list is `notes/ci52-selected-items.txt`.
- **All 52 have the reason `@noskip`**, and the source has 52 `@noskip @testitem` in `test/`. So nothing was selected by a change: the 52 are the items that always run, as expected for an unchanged commit.
- Limit: this shows the reproduction selects the 52 `@noskip` items; it does not show that each of the four CI jobs ran the same 52 names, only that each ran 52 and that the reproduction on both versions gives one list.
