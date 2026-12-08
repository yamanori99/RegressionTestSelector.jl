function rows(f)
    out = Tuple{Float64,String,Bool}[]
    for l in eachline(f)
        m = match(r"^#=\s*([\d.]+) ms =# (precompile\(.*?\))( # recompile.*)?$", l)
        m === nothing ? println("unparsed: ", first(l, 150)) : push!(out, (parse(Float64, m[1]), m[2], m[3] !== nothing))
    end
    return out
end
# Whose function the statement compiles: the module of the called function (not of its argument types).
function owner(s)
    m = match(r"^precompile\(Tuple\{(?:typeof\()?(?:Core\.kwcall\), NamedTuple\{.*?, typeof\()?([A-Za-z_][\w]*)", s)
    m === nothing && return "other"
    mod = m[1]
    mod == "RegressionTestSelector" && return occursin("RegressionTestSelector.var\"#", s) ? "RTS (closure)" : "RTS"
    mod in ("Base", "Core") && return occursin("RegressionTestSelector", s) ? "Base/Core, with RTS types" : "Base/Core"
    return mod
end
a, b = rows(joinpath(@__DIR__, "trace-113-plan.txt")), rows(joinpath(@__DIR__, "trace-114-plan.txt"))
for (v, r) in (("1.13", a), ("1.14", b))
    println(v, ": n=", length(r), " ms=", round(Int, sum(first, r)), " recompile=", count(last, r))
    for o in sort!(unique(owner.(getindex.(r, 2))))
        s = [x for x in r if owner(x[2]) == o]
        println("    ", rpad(o, 28), "n=", rpad(length(s), 5), "ms=", round(Int, sum(first, s)))
    end
end
norm(s) = replace(s, r"#\d+" => "#N")
A = Dict(norm(x[2]) => x[1] for x in a); B = Dict(norm(x[2]) => x[1] for x in b)
common = intersect(keys(A), keys(B))
println("common=", length(common), " ms 1.13=", round(Int, sum(A[k] for k in common)), " 1.14=", round(Int, sum(B[k] for k in common)))
println("only 1.13: n=", length(setdiff(keys(A), keys(B))), " ms=", round(Int, sum(A[k] for k in setdiff(keys(A), keys(B)); init=0.0)))
println("only 1.14: n=", length(setdiff(keys(B), keys(A))), " ms=", round(Int, sum(B[k] for k in setdiff(keys(B), keys(A)); init=0.0)))
println("top by 1.13 - 1.14 (common):")
for k in first(sort!(collect(common); by=k -> B[k] - A[k]), 10)
    println("  ", A[k], " vs ", B[k], "  ", first(replace(k, "RegressionTestSelector." => "R.", "precompile(Tuple" => ""), 120))
end
