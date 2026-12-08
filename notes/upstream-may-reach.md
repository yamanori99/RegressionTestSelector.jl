# 上流: 追加メソッドの選び漏れ (`may_reach` と型の文字列)

## 現在の結論

- **起きる。** 上流の `main` `21eed9f` と `b025580` を 1.14.0-beta2 でそのまま使い、追加したメソッドで失敗するはずのテスト項目が **0件実行 (skip)** になることを確認した。1.13 対応とは無関係。
- 主な原因は「型が読めない」ことではなく、**型が別の型として読める**こと: `<: Function` のシングルトン型が `typeof(型名)` と書かれ、`DataType` (パラメータ付きなら `UnionAll`) と読み戻される。
- 「読めないときは届くかもしれないに倒す」だけでは、この選び漏れは**直らない**。
- 指摘の分岐 (呼び出し先が読めないと `false`) は、直接呼ぶと `false` を返す。ただし、この分岐だけによる選び漏れは end to end では示せていない。
- コードは直していない。1.13 の PR にも混ぜていない。上流への報告は人が判断する。

## 再現

`notes/scripts/may_reach_repro.jl RTS_DIR` (RTS_DIR は上流の checkout)。小さなパッケージを作り、CLI の `ci` で記録 → メソッドを追加 → 選択し、最後に記録を消して全件実行する。ログ: `notes/logs/1.14-*-may-reach-*.log`。

最小の例:

```julia
module FunctionSingleton
export use
struct Op <: Function end
(::Op)(x) = "generic"
use(x) = Op()(x)
# (::Op)(x::Int) = "int"      # 記録のあとで追加する
end
```

テスト項目は `@test use(1) == "generic"`。追加後の選択は `0 of 1 test items run` ("nothing that the test items used changed")、全件実行では失敗する。

| ケース | 追加後の選択 | 全件実行 |
| --- | --- | --- |
| 対照: 普通の関数にメソッドを追加 | 実行 (失敗を検出) | 失敗 |
| 対照: `<: Function` でないシングルトンの呼び出し | 実行 | 失敗 |
| **`<: Function` のシングルトンを呼ぶ** | **skip** | 失敗 |
| **それを引数に渡すだけ** (`apply(Op())` に `apply(::Op)` を追加) | **skip** | 失敗 |
| 自分の演算子 `+%` | 実行 (別の理由: 下記) | 失敗 |
| `Base.:+%` の拡張 | 実行 (別の理由: 下記) | 失敗 |

2つの commit で同じ結果。

## 仕組み

1. `datatype_expr` (`src/core/texts.jl`) は、`D <: Function` で `instance` があり、`nameof(instance)` という global があれば `typeof(その名前)` と書く。シングルトンの構造体では、その global は関数ではなく**型そのもの**。
2. `read_type` はそれを `typeof(Op)` = `DataType` と読む。パラメータ付き `P{Int}` は `typeof(P)` = `UnionAll`。
3. `may_reach` (`src/core/reach.jl`) の `typeintersect` が空になり、`false`。呼び出し先でも引数でも同じ (`notes/scripts/may_reach_direct.jl`)。

読み込み済みの全モジュールの型と関数 19211 個を往復させると (`21eed9f`、1.14)、別の型になるものが 15 個 (`typeof(Base.Colon)`、`typeof(Base.Returns)` など。同じ名前の global が別の値である場合)、読めないものが 3 個 (`Base.:+%`、`-%`、`*%`) あった。

## 「読めない」分岐について

```julia
if read_type(reader, call.callee) === nothing
    body = Base.unwrap_unionall(callee)
    body isa DataType && !isabstracttype(body) && return false
end
```

- コメントの前提は「読めない呼び出し先はここに存在しないので、追加メソッドの呼び出し先ではない」。型が存在するのに読めない場合、この前提は崩れる。
- 1.14 で見つけた例は `+%` の3つだけ。`+%` を使うケースが漏れなかったのは、別の仕組みのため: 自分の演算子では、RTS がソースを 1.14 より前の構文として解析して失敗し、「定義が変わった」になる。`Base` の拡張では、`lookups_kept` が読めずに全件実行になる。この保護は偶然で、分岐そのものは安全ではない。
- 副次的な気づき: `[compat] julia = "1.14"` のパッケージでも `+%` が `ParseError` になる (選びすぎる側)。原因は追っていない。
- 1.13 では、`Core.TypeEgal` の参照が例外になり、読めるはずの型が読めなくなっていた (`evaluated` が握りつぶす)。1.13 のブランチ側の件で、ここには含めない。

## 直し方の案 (未実装・未検証)

1. **原因を直す:** `typeof(名前)` と書くのは、`getglobal(parentmodule(f), nameof(f)) === f` のときだけにする。それ以外は型の名前で書く。記録の文字列が変わるので `TRACE_VERSION` を上げる。
2. **守りを足す:** 呼び出し先が読めないときは `false` で打ち切らず、「届くかもしれない」に倒す。コメントが想定するテストコードの closure では、選びすぎが増える。
3. **テスト:** `test/texts.jl` の往復に `<: Function` のシングルトン (パラメータ付きも) を加える。上の2ケースを `test/regressions.jl` に加える。

## 未確認

- 1.15 と 1.13 での end to end。該当の `datatype_expr` は版で分岐しない。
- `value_expr` は他の値を `show` の文字列を名前にして書くので、`show` が実在する名前を出す型でも別の型になりうる。試していない。
