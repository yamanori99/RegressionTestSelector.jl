# 上流への issue の下書き (未提出)

## 現在の結論

- 下書き。上流には出していない。出すかどうかは人が決める。根拠は [upstream-may-reach.md](upstream-may-reach.md)。
- 本文の再現スクリプトは、`21eed9f` と `b025580` を 1.14.0-beta2 (`ae67d51790a`) と 1.15.0-DEV.1108 (`71b65b3a0a`) で、macOS arm64 で実行して確認した。対照も含め同じ結果。直し方の案は未実装、未検証。
- 最後の段落の `selection.jl:130` の件は、原因が未特定であることを本文に明記した。

---

**Title:** A singleton subtype of `Function` is read back as `DataType`, and its test items are skipped

**Body:**

Hello, and thank you for this package. I found a case where a test item that should run is skipped.

### Reproduction

```julia
struct Op <: Function end
(::Op)(x) = "generic"
use() = Op()(1)
# added after recording:
(::Op)(x::Int) = "int"
```

with the test item `@test use() == "generic"`. Record, add the method, then select.

- **Expected:** `1 of 1 test items run`, and it fails.
- **Actual:** `0 of 1 test items run` ("nothing that the test items used changed").

This happens on both 21eed9f and b025580, with Julia 1.14.0-beta2 (ae67d51790a) and 1.15.0-DEV.1108 (71b65b3a0a), macOS arm64.

As controls, a plain function and a singleton that is not a subtype of `Function` are selected correctly.

<details>
<summary>Script (runs the case and both controls)</summary>

```julia
# julia repro.jl /path/to/RegressionTestSelector.jl
rts, dir = abspath(ARGS[1]), mktempdir()

function demo(name, definitions, call, added)
    pkg = joinpath(dir, name)
    mkpath(joinpath(pkg, "src")); mkpath(joinpath(pkg, "test"))
    write(joinpath(pkg, "Project.toml"), """
        name = "$name"
        uuid = "$(string(rand(UInt32); base = 16, pad = 8))-0000-4000-8000-000000000000"
        [extras]
        RegressionTestSelector = "968770ce-4f49-438f-9c1a-bedf8c449e48"
        Test = "8dfed614-e22c-5e08-85e1-65c5234f0b40"
        [sources]
        RegressionTestSelector = {path = $(repr(rts))}
        [targets]
        test = ["RegressionTestSelector", "Test"]
        """)
    source(extra) = write(joinpath(pkg, "src", "$name.jl"), "module $name\n$definitions\nuse() = $call\n$extra\nend\n")
    write(joinpath(pkg, "test", "runtests.jl"), """
        using RegressionTestSelector, $name
        @testitem "use" begin
            @test $name.use() == "generic"
        end
        """)
    test(mode) = run(ignorestatus(addenv(`$(Base.julia_cmd()) --project=$pkg -e "using Pkg; Pkg.test()"`, "RTS_MODE" => mode)))
    println("\n===== $name: record"); source(""); test("record")
    println("\n===== $name: select, after adding `$added`"); source(added); test("select")
end

# skipped (wrong)
demo("Singleton", "struct Op <: Function end\n(::Op)(x) = \"generic\"", "Op()(1)", "(::Op)(x::Int) = \"int\"")
# controls: both run and fail, as they should
demo("PlainFunction", "op(x) = \"generic\"", "op(1)", "op(x::Int) = \"int\"")
demo("NotAFunction", "struct Op end\n(::Op)(x) = \"generic\"", "Op()(1)", "(::Op)(x::Int) = \"int\"")
```

</details>

### Cause

For a singleton `D <: Function`, [`datatype_expr`](https://github.com/abap34/RegressionTestSelector.jl/blob/21eed9f179c84e402c9046866fc7d5d3a9b39ebc/src/core/texts.jl#L153-L157) writes `typeof(name)` whenever a global of that name exists. For `struct Op <: Function end` that global is the type `Op` itself, not the instance, so the text is `typeof(Pkg.Op)`, and `read_type` returns `DataType`. [`may_reach`](https://github.com/abap34/RegressionTestSelector.jl/blob/21eed9f179c84e402c9046866fc7d5d3a9b39ebc/src/core/reach.jl#L329-L357) then finds no intersection with the added method. The same happens when such a value is only passed as an argument.

### Possible fix (not implemented, not tested)

- Write `typeof(name)` only when the value of that name is the function itself (`getglobal(parentmodule(f), nameof(f)) === f`), and otherwise write the type by its name. The recorded texts change, so `TRACE_VERSION` would need a bump.
- As an extra guard, treat a type that cannot be read as "may reach". `may_reach` currently returns `false` for some unreadable callees. This alone would not fix the case above, because here the type is read, only wrongly.

---

For your information: in the CI of this repository, `test/selection.jl:130` (a change of a type) fails intermittently on Linux, selecting every test item. I have not found its cause. I think it is separate from this issue, since it goes the other way (selecting too much) and this issue was already there at b025580, but I mention it in case it is related to how types are handled.
