# notes/ の目次

AI のエージェントは、まずここを読み、必要なノートの「現在の結論」を読む。各ノートの本文は経緯で、見出しの `(撤回: …)` / `(一部撤回: …)` は、あとの節で外れた結論を含むことを示す。作業の規則はリポジトリ直下の `AGENTS.md`。

## 現在の状態 (2026-12-08)

1.14 対応は上流にマージ済み (`b025580`)。1.13 は調査 (`julia-1.13-spike` = `9b5f767`、fork 内の draft PR #2、このブランチは上流に出さない) を終え、上流に出す形のブランチを用意した (fork 内の draft PR #3、下の下書き)。

## 1.13 の調査

| ノート | 主題 | 現在の結論 |
| --- | --- | --- |
| [1.13-spike.md](1.13-spike.md) | 動くか、安全か (選び漏れ) の**正** | 依存を足さずに動き、この test suite で観測した選び漏れは0件。38件の判定は未実行で、選びすぎの裏の漏れは否定できない |
| [1.13-slowness.md](1.13-slowness.md) | 速さの**正** | 1.14 との差の約57%は 1.14 の JIT ディスクキャッシュ。切ると 1.13 は約1.5倍 |
| [julia-65273.md](julia-65273.md) | 新しい 1.15 で読み込めない原因 | 2関数が `Core` に移った。未対応 |
| [upstream-pr-1.13.md](upstream-pr-1.13.md) | 上流に出す2つの PR の下書き | `julia-1.13` (`f9bec91`) と `julia-1.13-ci` (`d602381`) は手元とフォークの CI で確認済み。上流には未提出 |

## 1.14 対応 (完了)

| ノート | 主題 | 現在の結論 |
| --- | --- | --- |
| [background.md](background.md) | 版ごとの lowering と、RTS が使う内部 API | 1.14 と 1.15 は JuliaLowering、1.13 は flisp |
| [1.14-survey.md](1.14-survey.md) | 1.14 と 1.15 の API の差 | 使う API に差はなく、全テスト合格 |
| [stage3-result.md](stage3-result.md) | 上流の20コミットの再生 (**結果の正**) | 版の違いは未検出。選択の精度の根拠にはならない |
| [stage3-plan.md](stage3-plan.md) | その方法 | 実施済み |
| [stage3-controls.md](stage3-controls.md) | 手元での対照実験 | 期待どおり |
| [stage3-local-partial.md](stage3-local-partial.md) | 中断した手元の再生 | ステップ1〜5は全件選択で一致 |
| [stage4-result.md](stage4-result.md) | 1.14 対応の変更と CI (**結果の正**) | 合格し、上流にマージ済み |
| [stage4-plan.md](stage4-plan.md) | その計画 | 実施済み |
| [readme-draft.md](readme-draft.md) | README の草案 | 上流に反映済み |

## 上流への報告の候補 (判断は人)

| ノート | 主題 | 現在の結論 |
| --- | --- | --- |
| [upstream-may-reach.md](upstream-may-reach.md) | 追加メソッドの選び漏れ (`may_reach` と型の文字列) | **1.14 の上流で起きる** (`<: Function` のシングルトン)。未修正 |
| [upstream-issue-singleton-function.md](upstream-issue-singleton-function.md) | 上の件の issue の下書き (英語) | 未提出 |
| [upstream-test-gap.md](upstream-test-gap.md) | `decode_edges!` のテストの穴 | 穴はあるが、誤った選択は示せていない |
| [upstream-followups.md](upstream-followups.md) | その他の気づき | Node.js 20 の警告、テスト間の依存の警告 |

## データとログ

| 場所 | 内容 |
| --- | --- |
| `logs/` | 実行ログ。名前は版、日時、内容、commit |
| `scripts/` (`scripts/slowness/`) | 調査に使った Julia スクリプト (速さの調査のものは一時 worktree のパスを含む) |
| `stub-failures-1.13*.tsv` | 1.13 の失敗の一覧と分類。無印は仮の定義での初回、ほかは commit ごと。現行の想定一覧は spike ブランチの `.github/ci/expected-failures-1.13.tsv` |
| `*.patch` | 実験用の patch (`1.13-spike-load-fix`、`print-counts`)。コミットしない |
| `stage3-artifacts/`、`ci52-*`、`stage0/1-*.log`、`negctl-*.log`、`versioninfo-*.txt` | 1.14 対応の各段階の証拠 |
