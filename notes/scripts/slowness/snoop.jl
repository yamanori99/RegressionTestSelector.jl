# Inside a child. ARGS[1]: "invalidations" or "inference".
using SnoopCompileCore
if ARGS[1] == "invalidations"
    inv = @snoop_invalidations using RegressionTestSelector, SelectionKinds
    println("S invalidation log entries: ", length(inv.logmeths), " (method table), ", hasproperty(inv, :logedges) ? length(inv.logedges) : "-", " (loading)")
    kinds = Dict{String,Int}()
    for log in (inv.logmeths, hasproperty(inv, :logedges) ? inv.logedges : Any[]), x in log
        x isa String && (kinds[x] = get(kinds, x, 0) + 1)
    end
    println("S tags: ", kinds)
else
    using RegressionTestSelector, SelectionKinds
    const R = RegressionTestSelector
    R.RUN_AT_EXIT[] = true
    include(joinpath(pkgdir(SelectionKinds), "test", "runtests.jl"))
    function main()
        trace = R.read_trace(R.recording_file(pkgdir(SelectionKinds), R.TRACE_FILE))
        R.changes_since(trace, R.Target(SelectionKinds), copy(R.declared_items()))
    end
    tree = @snoop_inference Base.invokelatest(main)
    counts = Dict{String,Int}(); n = Ref(0)
    function walk(node)
        for c in node.children
            ci = hasproperty(c, :ci) ? c.ci : c.mi_timing
            mi = ci isa Core.CodeInstance ? ci.def : hasproperty(ci, :mi_info) ? ci.mi_info.mi : ci.mi
            mi isa Core.MethodInstance || (mi = mi.def)
            m = mi.def isa Method ? mi.def.module : mi.def
            top = string(Base.moduleroot(m))
            counts[top] = get(counts, top, 0) + 1; n[] += 1
            walk(c)
        end
    end
    walk(tree)
    println("S inferred frames: ", n[], "  ", join(("$k=$v" for (k, v) in sort!(collect(counts); by=last, rev=true)), ' '))
end
