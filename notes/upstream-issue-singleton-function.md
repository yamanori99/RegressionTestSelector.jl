# 上流への issue の下書き (未提出)

## 現在の結論

- 下書き。上流には出していない。出すかどうかは人が決める。根拠は [upstream-may-reach.md](upstream-may-reach.md)。
- 本文の再現スクリプト (短縮版) は、`21eed9f` と `b025580` を 1.14.0-beta2 (`ae67d51790a`) と 1.15.0-DEV.1108 (`71b65b3a0a`) で、macOS arm64 で実行して確認した (Singleton は 0 of 1、対照2つは 1 of 1 で失敗)。直し方の案は未実装、未検証。

---

**Title:** A singleton subtype of `Function` is read back as `DataType`, and its test items are skipped

**Body:**

```julia
struct Op <: Function end
(::Op)(x) = "generic"
use() = Op()(1)
```

Test item: `@test use() == "generic"`. After recording, add `(::Op)(x::Int) = "int"` and select.

- **Expected:** `1 of 1 test items run`, and it fails.
- **Actual:** `0 of 1 test items run` ("nothing that the test items used changed").

Seen on 21eed9f and b025580, with Julia 1.14.0-beta2 (ae67d51790a) and 1.15.0-DEV.1108 (71b65b3a0a), macOS arm64. A plain function and a singleton that is not a subtype of `Function` are selected correctly.

<details>
<summary>Script (the case and the two controls)</summary>

```julia
# julia repro.jl /path/to/RegressionTestSelector.jl
rts = abspath(ARGS[1])
function demo(name, defs, added)
    pkg = mkpath(joinpath(mktempdir(), name))
    write(joinpath(pkg, "Project.toml"), """
        name = "$name"
        uuid = "$(Base.UUID(rand(UInt128)))"
        [extras]
        RegressionTestSelector = "968770ce-4f49-438f-9c1a-bedf8c449e48"
        Test = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
        [sources]
        RegressionTestSelector = {path = $(repr(rts))}
        [targets]
        test = ["RegressionTestSelector", "Test"]
        """)
    src(extra) = write(joinpath(mkpath(joinpath(pkg, "src")), "$name.jl"), "module $name\n$defs\n$extra\nend\n")
    write(joinpath(mkpath(joinpath(pkg, "test")), "runtests.jl"),
          "using RegressionTestSelector, $name\n@testitem \"use\" begin\n    @test $name.use() == \"generic\"\nend\n")
    test(mode) = run(ignorestatus(addenv(`$(Base.julia_cmd()) --project=$pkg -e "using Pkg; Pkg.test()"`, "RTS_MODE" => mode)))
    src(""); test("record")
    src(added); println("\n===== $name: select"); test("select")
end
demo("Singleton", "struct Op <: Function end\n(::Op)(x) = \"generic\"\nuse() = Op()(1)", "(::Op)(x::Int) = \"int\"")
demo("PlainFunction", "op(x) = \"generic\"\nuse() = op(1)", "op(x::Int) = \"int\"")      # control
demo("NotAFunction", "struct Op end\n(::Op)(x) = \"generic\"\nuse() = Op()(1)", "(::Op)(x::Int) = \"int\"")  # control
```

</details>

**Cause:** for a singleton `D <: Function`, [`datatype_expr`](https://github.com/abap34/RegressionTestSelector.jl/blob/21eed9f179c84e402c9046866fc7d5d3a9b39ebc/src/core/texts.jl#L153-L157) writes `typeof(Op)`, because a global named `Op` exists, but that global is the type, not the instance. `read_type` then returns `DataType`, and `may_reach` finds no intersection with the added method.

**Possible fix (untested):** write `typeof(name)` only when the value of that name is the function itself (`getglobal(parentmodule(f), nameof(f)) === f`).

(Unrelated, FYI: test/selection.jl:130 fails intermittently on Linux in CI, selecting every item. I have not looked into its cause.)
