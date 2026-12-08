# Compilation unrelated to RTS. "arith": 300 new functions of integer arithmetic (little of Base to infer).
# "generic": 100 new struct types, each put through Dict, sort, string and broadcasting (Base specialized anew).
include(joinpath(@__DIR__, "measure.jl"))
if ARGS[1] == "arith"
    for i in 1:300
        @eval $(Symbol(:a, i))(n::Int) = (s = $i; for k in 1:n; s += isodd(k) ? 3k + $i : div(k, 2) ⊻ s; end; s)
    end
    fs = [getfield(Main, Symbol(:a, i)) for i in 1:300]
    measure("arith", () -> sum(f -> Base.invokelatest(f, 10)::Int, fs))
else
    for i in 1:100
        T, g = Symbol(:T, i), Symbol(:g, i)
        @eval struct $T; x::Int; name::String; end
        @eval function $g()
            v = [$T(k, string(k)) for k in 5:-1:1]
            d = Dict(t.name => t for t in v)
            s = sort(v; by=t -> t.x)
            return join((t.name for t in s), ",") * string(sum((t -> t.x).(s)), length(d), first(v))
        end
    end
    gs = [getfield(Main, Symbol(:g, i)) for i in 1:100]
    measure("generic", () -> sum(g -> length(Base.invokelatest(g)::String), gs))
end
