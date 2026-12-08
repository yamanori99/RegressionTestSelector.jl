# Stage 3: the three controls and step 20 (2026-12-07)

## 現在の結論

- 手元 (macOS) の初回の対照実験3つは期待どおり。ステップ20は両版とも全件選択で、比較としては意味がない (根拠: 下の表)。Actions での結果の正は `stage3-result.md`。
- **未確認:** なし (この回の範囲内)。


Run id `20261207-0243-ctl` (`notes/logs/replay-20261207-0243-ctl-*`). Clones `ctl-1.14`, `ctl-nightly` of `julia-1.14` at `87f3895`; state 19 (`52975e1`) recorded, state 20 (`87f3895`) planned twice (A, B) on each version. Scripts: `notes/scripts/replay.sh`; the comparison was a Python script then (`compare.py`, since deleted: AGENTS.md asks for Julia), now `notes/scripts/compare.jl`, which gives the same result on these reports. Julia: 1.14.0-beta2 (`ae67d51790a`), 1.15.0-DEV.1083 (`2f52d9d0d22`).

| Control | Result |
| --- | --- |
| 1. Determinism: plan A vs plan B, same version | EQUAL on both versions (scope `all`, 147 of 147 items run, same `why` texts) |
| 2. The comparison can fail | the comparison script on synthetic reports (rerun with `notes/scripts/compare_selftest.jl` on 1.14 and nightly): identical → EQUAL; only the seconds field changed → EQUAL; one `skip` → `run` → DIFFERENT; one item missing → NOT_COMPARABLE |
| 3. No recording crosses versions | The `.rts/trace.tsv` of each clone records its own Julia (`1.14.0-beta2 ae67d51790a`; `1.15.0-DEV.1083 2f52d9d0d22`); no recording-version error in any plan log |

Step 20 (`87f3895`, parent `52975e1`): 1.14 and 1.15 agree. **Both select everything** (`scope all`, 147/147), because "a method that may have run when the package loaded changed or reads a changed type" (the reason in `report.tsv`). So this step is not a meaningful comparison.

Full records at state 19: 1120/1120 on both (1.14: 8m25s, 1.15: 8m34s; two runs in parallel).
