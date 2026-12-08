using Statistics, Dates
src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])
const S = "/private/tmp/claude-501/slow2"
pk = Dict(v => fixture(v) for v in ("113", "114"))
for v in ("113", "114"); child(v, pk[v], `$(joinpath(pk[v], "test", "runtests.jl"))`; mode="record"); end
acc = Dict{Tuple{String,String},Vector{NTuple{2,Float64}}}()
for round in 1:5, o in ("-O0", "-O2", "-O3"), v in ("113", "114")
    _, text = child(v, pk[v], `$o $(joinpath(S, "select.jl"))`)
    f = split(only(filter(startswith("M\t"), split(text, '\n'))), '\t')
    push!(get!(acc, (v, o), NTuple{2,Float64}[]), (parse(Float64, f[4]), parse(Float64, f[5])))
end
println(Dates.now(), "  version opt | compile: median (all) | infer median | compile - infer")
for v in ("113", "114"), o in ("-O0", "-O2", "-O3")
    c, i = first.(acc[(v, o)]), last.(acc[(v, o)])
    println(v, " ", o, " | ", round(median(c); digits=2), " (", join(round.(c; digits=2), ' '), ") | ", round(median(i); digits=2), " | ", round(median(c .- i); digits=2))
end
