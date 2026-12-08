using Statistics
src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])      # fixture, julia, child
acc = Dict{Tuple{String,String},Vector{NTuple{3,Float64}}}(); order = String[]
pk = Dict(v => fixture(v) for v in ("113", "114"))
for v in ("113", "114")
    child(v, pk[v], `$(joinpath(pk[v], "test", "runtests.jl"))`; mode="record")
end
for round in 1:3, v in ("113", "114")
    t, text = child(v, pk[v], `$(joinpath(W, "probe.jl"))`)
    for l in split(text, '\n')
        startswith(l, "T\t") || continue
        f = split(l, '\t'); f[2] in order || push!(order, f[2])
        push!(get!(acc, (f[2], v), NTuple{3,Float64}[]), (parse(Float64, f[3]), parse(Float64, f[4]), parse(Float64, f[5])))
    end
end
println("step | 1.13 s (compile, recompile) | 1.14 s (compile, recompile)")
cell(k) = haskey(acc, k) ? string(median(first.(acc[k])), " (", median(getindex.(acc[k], 2)), ", ", median(last.(acc[k])), ")") : "-"
for s in order; println(rpad(s, 28), " | ", cell((s, "113")), " | ", cell((s, "114"))); end
for v in ("113", "114"); println(v, " total ", round(sum(median(first.(acc[(s, v)])) for s in order if haskey(acc, (s, v))); digits=2)); end
# b, cached, again: the earlier rounds 2 and 3 had precompiled.
for v in ("113", "114")
    child(v, pk[v], `-e "using SelectionKinds"`)
    println("b cached ", v, " ", [round(child(v, pk[v], `-e "using SelectionKinds"`)[1]; digits=3) for _ in 1:3])
end
