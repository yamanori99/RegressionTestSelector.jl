# measure(f): wall and compile seconds of f(), and the split recorded in the code instances newly inferred by it:
# inference (time_infer_self) and code generation with LLVM (time_compile), both stored as Float16 seconds.
function measure(label, f)
    newly = Any[]
    try
        ccall(:jl_set_newly_inferred, Cvoid, (Any,), newly)
    catch
        newly = Core.CodeInstance[]
        ccall(:jl_set_newly_inferred, Cvoid, (Any,), newly)
    end
    ccall(:jl_tag_newly_inferred_enable, Cvoid, ())
    s = @timed Base.invokelatest(f)
    ccall(:jl_tag_newly_inferred_disable, Cvoid, ())
    ccall(:jl_set_newly_inferred, Cvoid, (Any,), nothing)
    cis = unique(objectid, [c for c in newly if c isa Core.CodeInstance])
    secs(field) = sum((Float64(reinterpret(Float16, getfield(c, field))) for c in cis); init=0.0)
    println("M\t", label, "\t", s.time, "\t", s.compile_time, "\t", secs(:time_infer_self), "\t", secs(:time_compile), "\t", length(cis), "\t", count(c -> reinterpret(Float16, c.time_compile) > 0, cis))
end
