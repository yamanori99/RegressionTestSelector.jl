# Background

## 現在の結論

- 1.14 と 1.15 は Base に組み込まれた JuliaLowering、1.13 は flisp で lowering する (根拠: Runtime lowering by Julia version)。RTS が使う内部 API は Internal APIs RTS uses。
- ここは 2026-12-04 にソースを読んだ時点の事実。実行しての確認は `1.14-survey.md` と `1.13-spike.md`。その後 1.15.0-DEV.1151 で一部の関数が `Core` に移った (`julia-65273.md`)。
- **未確認:** JETLS.jl の扱い (How JETLS.jl handles versions) は読んだ時点のもの。


Facts checked on 2026-12-04 by reading julia's branches. Nothing here was verified by running Julia.

## Runtime lowering by Julia version

| Version (branch) | Default lowering | Evidence |
| --- | --- | --- |
| 1.15 (master) | JuliaLowering, bundled in Base | `base/Base.jl`: `JuliaLowering.activate!(true; freeze_world_age=false)` |
| 1.14 (release-1.14) | JuliaLowering, bundled in Base | Same as 1.15; `base/syntax.jl` defines `Base.Syntax` etc. |
| 1.13 (release-1.13) | flisp | `base/Base_compiler.jl`: `Core._setlowerer!(fl_lower)`; `base/boot.jl` has a `Core._lower` hook |

1.14 and 1.15 share the lowering design, so differences are expected in internal API details.

## Internal APIs RTS uses

- Lowering: `Base.JuliaLowering` (`rebase_layers`, `expand_forms_1`, `expand_forms_2`, `resolve_scopes`, `get_binding`, `eval_closure_type`), `Base.expr_to_syntax`, `Base.Syntax`, `Base.SyntaxContext`, `Base.ScopeLayer`. Main uses: `src/core/special/names.jl` (`resolved_syntax`, `syntax_module`), `src/core/lowered.jl` (`eval_closure_type`), `src/core/digests.jl` (`Base.Syntax` and its hygiene types). Paths as of upstream `87f3895`, after "Split large source files".
- Compiler: `Base.Compiler`; `CodeInstance` edges decoded the way `Compiler.verify_method` does (`decode_edges!` in `src/core/edges.jl`).
- Runtime: binding partitions (`lookup_binding_partition`, `binding_kind`, `partition_restriction`, `is_some_explicit_imported` in `src/core/meanings.jl`; `is_some_implicit` in `src/core/special/names.jl`); `ccall`s such as `jl_module_usings`, `jl_module_names`, `jl_gf_invoke_lookup_worlds`, `jl_matching_methods`.

## How JETLS.jl handles versions (aviatesk/JETLS.jl)

- Compiler: per-version snapshots of julia's `Compiler/` in `Compiler/snapshots/`, defined by `Compiler/snapshots.toml` (base commit, patches, half-open runtime range). `Compiler/src/Compiler.jl` picks one with `@static if` and falls back to `Base.Compiler`.
- Lowering: does not use `Base.JuliaLowering`; pins JuliaLowering and JuliaSyntax from a julia commit via `[sources]`.
- Small differences: inline `@static if VERSION < v"1.13.0-DEV.5"` with the upstream PR in a comment.
