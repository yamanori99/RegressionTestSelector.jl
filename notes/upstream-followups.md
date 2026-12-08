# Upstream follow-ups

## 現在の結論

- 1.14 対応と無関係な気づき2件: GitHub Actions の Node.js 20 非推奨の警告と、RTS 自身のテスト項目間の依存の警告 (根拠: 各節)。上流への報告は人が決める。何も変えていない。
- **未確認:** Node 24 版の `actions/cache` で、RTS の action の復元と保存の動きが保たれるか。


Things found while working on 1.14 that are **not** part of the 1.14 change and are not changed on `julia-1.14`. Whether to report them is for the human to decide; nothing was reported upstream.

## The CI of upstream shows the same Node.js 20 deprecation warning

Seen on the runs of the fork's `stage3` workflow (run `47691054336`, before its `actions/checkout` and `actions/upload-artifact` were raised to v7):

> Node.js 20 is deprecated. The following actions target Node.js 20 but are being forced to run on Node.js 24: actions/checkout@v4, actions/upload-artifact@v4. For more information see: https://github.blog/changelog/2025-09-19-deprecation-of-node-20-on-github-actions-runners/

**The CI of upstream's own workflows gets the same warning.** Seen on the fork, on both the push to `main` (run `47751253134`, upstream's unchanged workflow) and the pull request (run `47751297265`), in all four jobs:

> Node.js 20 is deprecated. The following actions target Node.js 20 but are being forced to run on Node.js 24: actions/cache/restore@v4, actions/cache/save@v4, actions/cache@5a3ec84eff668545956fd18022155c47e93e2684, actions/checkout@v4, pyTooling/Actions/with-post-step@42e17fae05f224e5ac3d79d021a4e3577878efe5.

(`actions/cache@5a3ec84…` and `pyTooling/Actions/with-post-step` are inside `julia-actions/cache@v2`.) The runner forces them to Node 24 for now. Checked by reading `action.yml` of each tag on 2026-12-07:

| Where in upstream | Action | Runs on | A version on Node 24 |
| --- | --- | --- | --- |
| `.github/workflows/CI.yml:23`, `.github/workflows/e2e.yml:19` | `actions/checkout@v4` | node20 | `v5`, `v6`, `v7` (latest `v7.0.1`) |
| `action.yml:64` | `actions/cache/restore@v4` | node20 | `actions/cache` `v5.1.0` is node24 (`v6.x` exists too) |
| `action.yml:86` | `actions/cache/save@v4` | node20 | same |
| `.github/workflows/CI.yml:27`, `.github/workflows/e2e.yml:21` | `julia-actions/cache@v2` | composite, whose own `actions/cache@v4.2.3` is node20 | `julia-actions/cache` `v3.5.0` is node24 |

Not changed on `julia-1.14`: `CI.yml` there only gains the 1.14 matrix axis, and `e2e.yml` is untouched. Not checked: whether the Node 24 versions of `actions/cache` keep the key and restore behavior that `action.yml` relies on (`restore-keys`, saving with `if: always()`); a change of those versions would need its own test.

On the fork only, `stage3.yml` was moved to `actions/checkout@v7` and `actions/upload-artifact@v7` (Node 24); its run `47749906697` succeeded (2 jobs) and has no Node.js 20 annotation.

## The CI annotations show warnings of the selector about its own tests

In every job of CI, on `main` and on the PR alike (so not caused by the 1.14 change), the annotations list warnings such as `test item "the module of a test item names it" reads RegressionTestSelector.ITEM_MODULES, which test item "a test item draws the same random numbers, whichever test items ran before" writes` (the flows between test items that the recording found; it is the selector's own warning that the test items of its suite are not independent: `ITEM_MODULES`, `DECLARED_SNIPPETS`). Upstream may know already; noted only.
