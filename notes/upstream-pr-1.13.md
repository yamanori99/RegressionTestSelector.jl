# Drafts of the two upstream pull requests for Julia 1.13

## 現在の結論

- 下書き。上流には何も出していない。出すかどうか、いつ出すかは人が決める。
- ブランチ: `julia-1.13` (PR 1、`src/` のみ) と `julia-1.13-ci` (PR 2、その上の `.github/`)。どちらも上流 `main` `b025580` から。確認用の draft PR はフォーク内の #3。
- `[compat] julia` は PR 1 で 1.13 まで広げた (`f9bec91`)。`julia-1.13` `f9bec91` / `julia-1.13-ci` `d602381` で確認済み: 1.15.0-DEV.1108 と 1.14.0-beta2 は 1120/1120、1.13.4 は想定一覧と一致、フォークの CI 6ジョブと E2E は成功 (run 48007988866)。CLI の 1.13.4 は action.yml のコマンドを手元で再現して確認 (記録、変更なしで 0 件、メソッド変更で 3 件中 1 件)。**GitHub 上で action を 1.13 で動かしたことはない** (E2E は 1.15 のみ)。
- `julia-1.13-ci` は force push を避けて `julia-1.13` をマージしている。上流に出す前に直線の履歴にするかは未決 (force push が必要)。
- **未確認:** 下の Limits。

## PR 1

**Title:** Load and select on Julia 1.13

**Body:**

This makes the package work on Julia 1.13, where flisp lowers code and `Base` has no JuliaLowering. No dependency is added. What differs between versions is in `src/compat.jl`, chosen by whether Julia has a name.

Commits:

1. Choose in `src/compat.jl` what Julia 1.13 lacks (stand-ins for the syntax analysis).
2. Read `Expr(:method)` as the definition of a method.
3. Run every test item for a changed macro whose calls are not recorded.

A fourth commit, "Support Julia 1.13", allows 1.13 in the `[compat]` of both packages and says so in the README and the description of the action.

### What works where

| | 1.14, 1.15 | 1.13.4 |
| --- | --- | --- |
| Recording and running test items | as is | as is |
| A changed method body, a generated function | as is | as is |
| Comments, docstrings, blank lines select nothing | as is | as is |
| An added or removed method | as is | by another way: test items whose code cannot be read run; in the test fixtures that is nearly all of them |
| A changed type, constant, import or export | as is | the same as above |
| A changed or added macro of the package | the test items that call it | every test item |
| An outer constructor, `function f end` | followed as methods | falls back to running every test item (read as other code) |
| The names that the code of a test item means, and what it asks of the method tables | as is | not available: taken to ask for the whole table |
| Reports of flows between test items | as is | one flow of the test suite is not found (`test/flows.jl:201`) |

### Behaviour on 1.14 and 1.15

The same as `main`: the full suite passes (1120/1120) on 1.14.0-beta2 and on 1.15.0-DEV.1108, the latter at each commit that changes `src/` and at the head, and the names of the package are the same.

### How "nothing is skipped that should run" was checked

The test suite on 1.13.4: 1012 pass, 71 fail, 6 error. Each of the 77 was read and classed: 60 select more than expected, 10 do not find names, 7 are not about selection (3 of them tests that use names of 1.14 themselves), **none selects less than expected**. An earlier version did select less for a changed macro; the third commit is the fix.

### Limits

- This shows only what the suite checks.
- 38 assertions of three test items in `test/texts.jl` do not run on 1.13, since the tests use `Base.SyntaxContext` and `Core.TypeEgal`. The 26 round trips of types among them passed when run on their own (at an earlier commit).
- Where 1.13 runs more than expected, the wider rule may hide a miss of the narrower one.
- Only 1.13.4 was tested. 1.15.0-DEV.1151 and later do not load the package, with or without this change (JuliaLang/julia#65273).
- The build that started to record macro calls was not identified; it is taken to be the one that brought JuliaLowering.

### Speed

The test suite takes about 23 min on 1.13.4 and about 5 min on 1.14.0-beta2 on one Mac (Apple M4). Most of the difference is that 1.14 keeps what its JIT compiled in a cache on disk: with `JULIA_OBJCACHE=0` it takes about 15 min, so 1.13 is then about 1.5 times slower. (Measured on the spike branch, whose `src/` does the same.)

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## PR 2

**Title:** Test on Julia 1.13 in CI

**Body:**

On top of the previous pull request: jobs of 1.13.4 on Linux and macOS.

- The Julia action takes the official release 1.13.4 (the nightlies bucket has no build of its commit) and checks the commit.
- Some tests expect what 1.13 cannot do. The tests are not changed or skipped. A job of 1.13 runs the whole suite (not the selecting action), and `.github/ci/check_1.13.jl` passes it only when the numbers of passes and of assertions and every failure, with the value it evaluated to, are those of `.github/ci/expected-failures-1.13.tsv`. A new failure, a fixed one, a changed value and an assertion that stops running all turn the job red.
- The jobs of 1.14 and 1.15 are unchanged.

### Questions for you

1. **Failing tests.** Is a list of expected failures acceptable, or would you rather mark them in the tests (`@test_broken`, skipping by version)? The list needs updating whenever such a test, its line number or its value changes.
2. **Time.** In two runs the 1.13 job took 36 and 57 min on `ubuntu-latest`, 47 and 48 min on `macos-latest` (1.14 and 1.15: 11 to 16 min), and it runs every test item on every pull request. The limit is 120 min. Should it run only on `main` or on a schedule?
3. **`test/texts.jl`.** Three test items stop at a name of 1.14, so 38 assertions never run on 1.13, among them round trips of types that matter to selection and pass there. Splitting out the 1.14 cases would let the rest run. Do you want that?

Limit of the check: Julia shortens a long value with `…` (2 of the 77), and the shortened middle is not compared.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## 追記 (2026-12-08): 上流 `21eed9f` への rebase と、1.14 の `selection.jl:130`

### 1.14 で落ちた1件

`test/selection.jl:130` ("a type: the test items that may touch it"、`Square` にフィールド `b::Int` を足す変更)。

- 期待: `["generated", "perimeter", "square", "unit"]`
- 実際: 全11項目 (`box`, `circle`, `closure of a macro`, `constant`, `describe`, `generated`, `macro`, `perimeter`, `plain`, `square`, `unit`)。選びすぎの側。

| ブランチ | 1.14.0-beta2 (`ae67d51790a`) | 1.15.0-DEV.1108 (`71b65b3a0ae`) |
| --- | --- | --- |
| `julia-1.13` `efb6ef5` | 1168/1169、この1件が上の値で落ちた | 1169/1169 |
| 上流 `main` `21eed9f` (変更なし) | 1168/1169、同じ箇所が同じ値で落ちた | 1169/1169 |

- 各1回の実行で、2回ずつは実行していない。ログ: `logs/1.14-20261208-183048-pr-suite-efb6ef5.log`、`logs/1.14-20261208-184154-pr-suite-21eed9f.log`。
- 上流の `main` でも同じように落ちるので、1.13 の変更が原因ではない。
- 上流の CI では Linux だけで不安定に落ちていたが、今回は macOS arm64 (Apple M4) の手元でも落ちた。issue の下書きの FYI にある「on Linux」は、出す前に見直しが必要。

### 1.13.4 の想定の失敗の一覧 (**暫定**)

- 上流の `main` がまだ変わりうるので暫定とする。`julia-1.13-ci` `c2acbbf` の `.github/ci/expected-failures-1.13.tsv` が正。
- `Core.TypeEgal` の修正 (`is_type_egal`) で、型の往復のテスト (`texts.jl:88`、`93`、`98`) と `selection.jl:88` の4件の失敗が消えた。
- UNDER 0、CRASH 0。
- 結果: Pass 1057、Fail 72、Error 9、Total 1138 (以前は 1012 / 71 / 6 / 1089)。

b025580 のときとの差分:

| 種類 | 行 |
| --- | --- |
| 変わった合計 | Pass 1012 → 1057、Total 1089 → 1138 |
| ずれた行 | UNRELATED `flows.jl:201` → `202` (上流がテストに1行を足した) |
| 増えた行 (UNRELATED) | `texts.jl:99` (FAIL)、`101`、`102`、`103` (ERROR) |
| 消えた行 | なし |

増えた4件は、上流が足したテスト自体が 1.14 の名前 `Core.TypeEgal` を使うもの。`texts.jl:99` では、1.13 は存在しない `Core.TypeEgal{…}` を `Any` と読み、`Tuple{Any, Int}` になる (期待は `Tuple{Type, Int}`)。より広い型なので安全側。
