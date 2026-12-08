# Inside a child: time each step of a selection against an existing recording. Prints "step seconds compile_seconds".
t0 = time_ns()
using RegressionTestSelector, SelectionKinds
const R = RegressionTestSelector
R.RUN_AT_EXIT[] = true                       # the declarations below must not run at exit
tests = joinpath(pkgdir(SelectionKinds), "test", "runtests.jl")
include(tests)
show_(name, s) = println("T\t", name, "\t", round(s.time; digits=3), "\t", round(s.compile_time; digits=3), "\t", round(s.recompile_time; digits=3))
macro step(name, ex) :(let s = @timed($(esc(ex))); show_($(esc(name)), s); s.value end) end
function main()
    items = copy(R.declared_items())
    trace = @step "read_trace" Base.invokelatest(R.read_trace, R.recording_file(pkgdir(SelectionKinds), R.TRACE_FILE))
    target = @step "Target" Base.invokelatest(R.Target, SelectionKinds)
    ctx = @step "Comparison" Base.invokelatest(R.Comparison, trace, target, items)
    for h in R.HANDLERS
        found = @step "change $(nameof(typeof(h)))" Base.invokelatest(R.change, h, ctx)
        found isa R.RunAll && break
        push!(ctx.found, found)
    end
end
Base.invokelatest(main)
