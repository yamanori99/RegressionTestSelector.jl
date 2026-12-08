# Which of the code instances that a selection infers or runs had native code right after loading.
using RegressionTestSelector, SelectionKinds
const R = RegressionTestSelector
# Method instances of RTS's methods that hold a code instance with native code.
function with_native()
    total, native = 0, Set{Core.MethodInstance}()
    for name in names(R; all=true)
        isdefined(R, name) || continue
        f = getfield(R, name)
        f isa Union{Function,Type} || continue
        for m in methods(f)
            m.module === R || continue
            for mi in Base.specializations(m)
                total += 1
                ci = isdefined(mi, :cache) ? mi.cache : nothing
                while ci !== nothing
                    ci.invoke != C_NULL && ci.specptr != C_NULL && push!(native, mi)
                    ci = isdefined(ci, :next) ? ci.next : nothing
                end
            end
        end
    end
    return total, native
end
total0, before = with_native()
R.RUN_AT_EXIT[] = true
include(joinpath(pkgdir(SelectionKinds), "test", "runtests.jl"))
function main()
    trace = R.read_trace(R.recording_file(pkgdir(SelectionKinds), R.TRACE_FILE))
    R.changes_since(trace, R.Target(SelectionKinds), copy(R.declared_items()))
end
a = Base.jit_total_bytes(); Base.invokelatest(main); b = Base.jit_total_bytes()
total1, after = with_native()
println("N\tRTS method instances after load: ", total0, " (native ", length(before), "); after selection: ", total1, " (native ", length(after), "); jit bytes=", b - a)
