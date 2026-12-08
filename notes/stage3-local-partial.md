# Stage 3, local run (stopped 2026-12-07 03:3x)

## 現在の結論

- 中断した手元の再生の記録。ステップ1〜5は両版とも全件選択で一致し、意味のある比較ではない (根拠: 下の表)。結果の正は `stage3-result.md`。
- **未確認:** ステップ5の記録は途中で打ち切り。


The local replay (`run id 20261207-0253-full`, `notes/scripts/replay.sh`, 1.14.0-beta2 and 1.15.0-DEV.1083 on macOS/arm64, two clones in parallel) was stopped by instruction in the middle of step 5's record, and the work moved to GitHub Actions (`notes/stage3-plan.md`). What it had finished is kept in `notes/logs/` (`replay-20261207-0253-full-*`, and the controls `replay-20261207-0243-ctl-*`; see `notes/stage3-controls.md`).

Finished: states 0-4 recorded on both versions (all test items pass: 1082 / 1082 / 1083 / 1083 / 1084), plans of steps 1-5. The record of state 5 was killed; its log is incomplete and has no result row.

| Step | Commit | scope 1.14 / 1.15 | ran | same set |
| --- | --- | --- | --- | --- |
| 1 | a635d8a | all / all | 144 / 144 of 144 | yes |
| 2 | 363d169 | all / all | 144 / 144 of 144 | yes |
| 3 | 43f9885 | all / all | 144 / 144 of 144 | yes |
| 4 | 58d3a7f | all / all | 144 / 144 of 144 | yes |
| 5 | 6715730 | all / all | 144 / 144 of 144 | yes |

All five steps select every test item on both versions (the reasons differ by step: a name that the package means something else, a method that may have run when the package loaded changed, packages that depend on the package under test), so none of them is a meaningful comparison. The numbers of items (144) are those of the plan, i.e. of the test items of the child commit.
