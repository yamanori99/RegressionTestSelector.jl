# One plan of the fixture, as the tests start it, under /usr/bin/time -l; and the compile time and JIT bytes of one
# selection (jit.jl) in the same conditions. Versions and conditions alternate.
using Statistics, Dates
src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])
const S = "/private/tmp/claude-501/slow2"
pk = Dict(v => fixture(v) for v in ("113", "114"))
for v in ("113", "114"); child(v, pk[v], `$(joinpath(pk[v], "test", "runtests.jl"))`; mode="record"); end
function env_for(v, extra)
    e = Dict(k => x for (k, x) in ENV if !(k in ("JULIA_PROJECT", "RTS_MODE", "JULIA_NUM_THREADS")) && !startswith(k, "JULIA_OBJCACHE"))
    e["JULIA_LOAD_PATH"] = join([joinpath(W, "wt$v"), pk[v], "@stdlib"], ':')
    for (k, x) in extra
        e[k] = x == "FRESH" ? mktempdir() : x
    end
    return e
end
function timed(v, extra, flags)
    e = env_for(v, extra); e["RTS_MODE"] = "plan"
    err = IOBuffer()
    cmd = `/usr/bin/time -l $(julia(v)) $flags --project=$(pk[v]) $(joinpath(pk[v], "test", "runtests.jl"))`
    run(pipeline(setenv(cmd, e); stdout=devnull, stderr=err))
    t = String(take!(err))
    m = match(r"([\d.]+) real\s+([\d.]+) user\s+([\d.]+) sys", t)
    ins = match(r"(\d+)\s+instructions retired", t)
    return [parse(Float64, m[1]), parse(Float64, m[2]), parse(Float64, m[3]), parse(Float64, ins[1]) / 1e9]
end
function inside(v, extra, flags)
    out = IOBuffer()
    run(pipeline(setenv(`$(julia(v)) $flags $(joinpath(S, "jit.jl"))`, env_for(v, extra)); stdout=out, stderr=out))
    f = split(only(filter(startswith("J\t"), split(String(take!(out)), '\n'))), '\t')
    return [parse(Float64, f[4]), parse(Float64, f[3]) / 1e6]
end
conditions = [
    ("1.13 default", "113", Pair{String,String}[], ``),
    ("1.14 default", "114", Pair{String,String}[], ``),
    ("1.14 threads=1", "114", ["JULIA_NUM_THREADS" => "1", "JULIA_NUM_GC_THREADS" => "1"], `--threads=1,0 --gcthreads=1`),
    ("1.14 OBJCACHE=0", "114", ["JULIA_OBJCACHE" => "0"], ``),
    ("1.14 empty cache", "114", ["JULIA_OBJCACHE_PATH" => "FRESH"], ``),
    ("1.14 OBJCACHE=0 -O0", "114", ["JULIA_OBJCACHE" => "0"], `-O0`),
    ("1.13 -O0", "113", Pair{String,String}[], `-O0`),
]
timed("114", Pair{String,String}[], ``)                    # warm the cache once, not counted
a = Dict(c[1] => Vector{Float64}[] for c in conditions); b = Dict(c[1] => Vector{Float64}[] for c in conditions)
for round in 1:5, (name, v, extra, flags) in conditions
    push!(a[name], timed(v, extra, flags)); push!(b[name], inside(v, extra, flags))
end
println(Dates.now(), "\ncondition | real user sys user+sys Ginstr | compile_s jit_MB   (medians of 5; real min-max)")
for (name, _...) in conditions
    m = [median(getindex.(a[name], i)) for i in 1:4]
    println(rpad(name, 22), join(round.(m[1:3]; digits=2), ' '), " ", round(median([x[2] + x[3] for x in a[name]]); digits=2), " ", round(m[4]; digits=1), " | ", round(median(first.(b[name])); digits=2), " ", round(median(last.(b[name])); digits=2), "   ", extrema(first.(a[name])))
end
