src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])
for v in ("113", "114")
    pk = fixture(v); t = joinpath(pk, "test", "runtests.jl")
    child(v, pk, `$t`; mode="record")
    for mode in ("plan", "record")
        out = joinpath(W, "trace-$v-$mode.txt"); rm(out; force=true)
        child(v, pk, `--trace-compile=$out --trace-compile-timing $t`; mode)
        rows = NamedTuple[]
        for l in eachline(out)
            m = match(r"^#=\s*([\d.]+) ms =# (.*)$", l); m === nothing && continue
            push!(rows, (; ms=parse(Float64, m[1]), what=m[2]))
        end
        mine = filter(r -> occursin("RegressionTestSelector", r.what), rows)
        println("$v $mode: statements=", length(rows), " ms=", round(Int, sum(r.ms for r in rows)), "  naming RTS: ", length(mine), " ms=", round(Int, sum((r.ms for r in mine); init=0.0)), "  over 50ms: ", count(r -> r.ms > 50, rows))
        mode == "plan" && foreach(r -> println("   ", r.ms, "  ", first(r.what, 170)), first(sort(rows; by=r -> -r.ms), 8))
    end
    if v == "113"
        # Calls of the placeholder of the spike during one selection (a separate run: redefining disturbs timing).
        write(joinpath(W, "count.jl"), """
            using RegressionTestSelector, SelectionKinds
            const R = RegressionTestSelector
            const N = Ref(0)
            @eval R expr_to_syntax(@nospecialize(ex)) = (Main.N[] += 1; error("no JuliaLowering on this version of Julia (placeholder)"))
            R.RUN_AT_EXIT[] = true
            include(joinpath(pkgdir(SelectionKinds), "test", "runtests.jl"))
            Base.invokelatest() do
                trace = R.read_trace(R.recording_file(pkgdir(SelectionKinds), R.TRACE_FILE))
                R.changes_since(trace, R.Target(SelectionKinds), copy(R.declared_items()))
                println("PLACEHOLDER calls=", N[])
                f() = try R.expr_to_syntax(:x) catch; nothing end
                Base.invokelatest(f)
                println("PLACEHOLDER 1000 throw+catch seconds=", @elapsed(for _ in 1:1000; Base.invokelatest(f); end))
            end
            """)
        println(filter(startswith("PLACEHOLDER"), split(child(v, pk, `$(joinpath(W, "count.jl"))`)[2], '\n')))
    end
end
