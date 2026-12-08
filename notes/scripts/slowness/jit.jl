# Bytes of native code that the JIT of this process made during one selection.
using RegressionTestSelector, SelectionKinds
const R = RegressionTestSelector
R.RUN_AT_EXIT[] = true
include(joinpath(pkgdir(SelectionKinds), "test", "runtests.jl"))
function main()
    trace = R.read_trace(R.recording_file(pkgdir(SelectionKinds), R.TRACE_FILE))
    R.changes_since(trace, R.Target(SelectionKinds), copy(R.declared_items()))
end
a = Base.jit_total_bytes(); s = @timed Base.invokelatest(main); b = Base.jit_total_bytes()
c = Base.jit_total_bytes(); Base.invokelatest(main); d = Base.jit_total_bytes()
println("J\t", a, "\t", b - a, "\t", s.compile_time, "\t", d - c)
