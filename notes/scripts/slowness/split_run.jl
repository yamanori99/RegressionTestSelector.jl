using Statistics, Dates
src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])      # fixture, julia, child
const S = "/private/tmp/claude-501/slow2"
pk = Dict(v => fixture(v) for v in ("113", "114"))
for v in ("113", "114")
    child(v, pk[v], `$(joinpath(pk[v], "test", "runtests.jl"))`; mode="record")
end
acc = Dict{Tuple{String,String,String},Vector{Vector{Float64}}}(); keys_ = Tuple{String,String}[]
for round in 1:3, (opt, flags) in (("-O2", ``), ("-O0", `-O0`), ("-O2", `-O2`))[1:2], v in ("113", "114")
    for script in (`$(joinpath(S, "select.jl"))`, `$(joinpath(S, "synthetic.jl")) arith`, `$(joinpath(S, "synthetic.jl")) generic`)
        _, text = child(v, pk[v], `$flags $script`)
        for l in split(text, '\n')
            startswith(l, "M\t") || continue
            f = split(l, '\t'); k = (String(f[2]), opt)
            k in keys_ || push!(keys_, k)
            push!(get!(acc, (k..., v), Vector{Float64}[]), parse.(Float64, f[3:end]))
        end
    end
end
println(Dates.now())
println("what opt | version | wall compile infer codegen+LLVM | instances compiled   (medians of 3)")
for k in keys_
    m = Dict(v => [median(getindex.(acc[(k..., v)], i)) for i in 1:6] for v in ("113", "114"))
    for v in ("113", "114")
        println(rpad(join(k, ' '), 16), v, "  ", join(rpad.(round.(m[v][1:4]; digits=2), 6), ' '), " ", Int(m[v][5]), " ", Int(m[v][6]))
    end
    println(rpad("", 16), "1.13/1.14 ", join(rpad.(round.(m["113"][1:4] ./ m["114"][1:4]; digits=2), 6), ' '))
end
# LLVM's own pass timers, for one selection each (all of the process, loading included).
for v in ("113", "114")
    e = Dict(k => x for (k, x) in ENV if !(k in ("JULIA_PROJECT", "RTS_MODE")))
    e["JULIA_LOAD_PATH"] = join([joinpath(W, "wt$v"), pk[v], "@stdlib"], ':'); e["JULIA_LLVM_ARGS"] = "-time-passes"
    out = IOBuffer()
    run(pipeline(setenv(`$(julia(v)) $(joinpath(S, "select.jl"))`, e); stdout=out, stderr=out))
    text = String(take!(out)); write(joinpath(S, "llvm-$v.txt"), text)
    totals = [parse(Float64, m[1]) for m in eachmatch(r"Total Execution Time: ([\d.]+) seconds", text)]
    println(v, " LLVM -time-passes totals: ", totals)
end
