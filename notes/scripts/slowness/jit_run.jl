using Statistics
src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])
const S = "/private/tmp/claude-501/slow2"
pk = Dict(v => fixture(v) for v in ("113", "114"))
for v in ("113", "114"); child(v, pk[v], `$(joinpath(pk[v], "test", "runtests.jl"))`; mode="record"); end
acc = Dict{String,Vector{Vector{Float64}}}()
for round in 1:5, v in ("113", "114")
    _, text = child(v, pk[v], `-O2 $(joinpath(S, "jit.jl"))`)
    f = split(only(filter(startswith("J\t"), split(text, '\n'))), '\t')
    push!(get!(acc, v, Vector{Float64}[]), parse.(Float64, f[2:end]))
end
for v in ("113", "114")
    col(i) = getindex.(acc[v], i)
    println(v, " before=", median(col(1)), " selection bytes=", median(col(2)), " (", join(Int.(col(2)), ' '), ") compile=", round(median(col(3)); digits=2), " second selection bytes=", median(col(4)))
end
# A plan as the tests run it, traced again.
for v in ("113", "114")
    out = joinpath(S, "trace-$v.txt"); rm(out; force=true)
    child(v, pk[v], `--trace-compile=$out --trace-compile-timing $(joinpath(pk[v], "test", "runtests.jl"))`; mode="plan")
end
function rows(f)
    d = Dict{String,Float64}()
    for l in eachline(f)
        m = match(r"^#=\s*([\d.]+) ms =# precompile\((.*)\)(?: # recompile.*)?$", l); m === nothing && continue
        k = replace(m[2], r"#\d+" => "#N", "RegressionTestSelector." => "R.")
        d[k] = get(d, k, 0.0) + parse(Float64, m[1])
    end
    return d
end
a, b = rows(joinpath(S, "trace-113.txt")), rows(joinpath(S, "trace-114.txt"))
only13 = setdiff(keys(a), keys(b))
println("statements 1.13=", length(a), " 1.14=", length(b), " only 1.13=", length(only13), " ms=", round(Int, sum(a[k] for k in only13)), " of ", round(Int, sum(values(a))))
for k in first(sort!(collect(only13); by=k -> -a[k]), 10); println("  ", a[k], "  ", first(k, 190)); end
