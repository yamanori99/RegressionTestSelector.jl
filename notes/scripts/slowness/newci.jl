# Inside a child: the code instances that one selection newly infers, by the top module of their method.
using RegressionTestSelector, SelectionKinds
const R = RegressionTestSelector
R.RUN_AT_EXIT[] = true
include(joinpath(pkgdir(SelectionKinds), "test", "runtests.jl"))
function main()
    trace = R.read_trace(R.recording_file(pkgdir(SelectionKinds), R.TRACE_FILE))
    R.changes_since(trace, R.Target(SelectionKinds), copy(R.declared_items()))
end
newly = Any[]
try
    ccall(:jl_set_newly_inferred, Cvoid, (Any,), newly)
catch
    global newly = Core.CodeInstance[]
    ccall(:jl_set_newly_inferred, Cvoid, (Any,), newly)
end
ccall(:jl_tag_newly_inferred_enable, Cvoid, ())
s = @timed Base.invokelatest(main)
ccall(:jl_tag_newly_inferred_disable, Cvoid, ())
ccall(:jl_set_newly_inferred, Cvoid, (Any,), nothing)
mis = Set{Any}()
for ci in newly
    ci isa Core.CodeInstance || continue
    d = ci.def
    d isa Core.MethodInstance || (d = d.def)
    push!(mis, d)
end
counts = Dict{String,Int}()
for mi in mis
    m = mi.def isa Method ? mi.def.module : mi.def
    k = string(Base.moduleroot(m)); counts[k] = get(counts, k, 0) + 1
end
println("S method instances inferred: ", length(mis), "  ", join(("$k=$v" for (k, v) in sort!(collect(counts); by=last, rev=true)), ' '), "  seconds=", round(s.time; digits=2), " compile=", round(s.compile_time; digits=2))
