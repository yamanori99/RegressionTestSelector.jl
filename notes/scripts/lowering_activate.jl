# SPIKE: what remains of `activate!` on 1.13: only the lowerer hook, since `Core._set_toplevel_eval!` does not exist.
println("VERSION = ", VERSION, "  commit = ", Base.GIT_VERSION_INFO.commit_short)
using JuliaLowering
const JL = JuliaLowering
println("isdefined(Core, :_setlowerer!) = ", isdefined(Core, :_setlowerer!), "   isdefined(Core, :_set_toplevel_eval!) = ", isdefined(Core, :_set_toplevel_eval!))
println("JL._has_v1_13_hooks = ", JL._has_v1_13_hooks)
m = Module(:Probe)
cases = [
    "closure" => :(let a = 2; g = x -> x + a; g(3) end),
    "struct and method" => :(begin struct P; x::Int; end; area(p::P) = p.x * 2; area(P(4)) end),
    "macro (@inline, @assert)" => :(begin @inline h(x) = x + 1; @assert h(1) == 2; h(1) end),
    "generator" => :(begin @generated gen(x) = :(x + 1); gen(1) end),
    "try/finally and comprehension" => :(begin r = try; sum(i^2 for i in 1:3); finally; nothing; end; r end),
]
function run_cases(label)
    println("-- ", label)
    for (n, ex) in cases
        r = try; Core.eval(m, ex); catch e; "FAILED: " * sprint(showerror, e)[1:min(end, 160)]; end
        println("  ", rpad(n, 32), r)
    end
end
run_cases("with flisp (Base.fl_lower)")
# What `activate!` does, without its second call, through an adapter for the argument order of 1.13:
try
    # 1.13 calls the lowerer as (code, mod, file, line, world, warn); the hook of this JuliaLowering takes (mod, code, world, warn, loc).
    adapter(code, mod, file, line, world, warn) = JL.core_lowering_hook(mod, code, world, warn, LineNumberNode(Int(line), Symbol(file)))
    Core._setlowerer!(adapter)
    println("Core._setlowerer!(adapter around JL.core_lowering_hook) returned")
catch e
    println("_setlowerer! FAILED: ", sprint(showerror, e))
end
calls = Ref(0)
orig = JL.core_lowering_hook
run_cases("with the JuliaLowering hook only")
try
    st = Meta.lower(m, :(let a = 1; x -> x + a end))
    println("  Meta.lower with the hook: ", typeof(st), " ", st isa Expr ? st.head : "")
catch e
    println("  Meta.lower FAILED: ", sprint(showerror, e)[1:min(end, 200)])
end
Core._setlowerer!(Base.fl_lower)
run_cases("back to flisp")
