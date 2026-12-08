include(joinpath(@__DIR__, "measure.jl"))
using RegressionTestSelector, SelectionKinds
const R = RegressionTestSelector
R.RUN_AT_EXIT[] = true
include(joinpath(pkgdir(SelectionKinds), "test", "runtests.jl"))
function main()
    trace = R.read_trace(R.recording_file(pkgdir(SelectionKinds), R.TRACE_FILE))
    R.changes_since(trace, R.Target(SelectionKinds), copy(R.declared_items()))
end
measure("selection", main)
