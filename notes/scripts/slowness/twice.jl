# The full suite twice in a row on each version; what each run writes under compiled/ and whether it says Precompiling.
using Dates
include("/Users/admin/GitHub/RegressionTestSelector.jl/notes/scripts/limited.jl")
const W = "/private/tmp/claude-501/slow"
depot = joinpath(homedir(), ".julia", "compiled")
function snapshot(v)
    s = Dict{String,Float64}()
    for (root, _, files) in walkdir(joinpath(depot, "v$v")), f in files
        p = joinpath(root, f)
        isfile(p) && (s[p] = mtime(p))
    end
    return s
end
for (v, wt) in (("1.13", "wt113"), ("1.14", "wt114")), n in 1:2
    before = snapshot(v)
    log = "/Users/admin/GitHub/RegressionTestSelector.jl/notes/logs/$v-$(Dates.format(now(), "yyyymmdd-HHMMSS"))-twice$n-9b5f767.log"
    ispath(log) && error("log exists")
    code = "using InteractiveUtils; println(\"VERSION = \", VERSION); versioninfo(); using Pkg; Pkg.test()"
    seconds = @elapsed status = run_limited(Cmd(`julia +$v --startup-file=no --project=$(joinpath(W, wt)) -e $code`; dir=joinpath(W, wt)), log, 3 * 3600)
    after = snapshot(v)
    new = [p for (p, t) in after if get(before, p, 0.0) != t && endswith(p, ".ji")]
    names = Dict{String,Int}()
    foreach(p -> (k = basename(dirname(p)); names[k] = get(names, k, 0) + 1), new)
    open(joinpath(W, "twice.out"), "a") do io
        println(io, "$v run $n: exit=$status seconds=$(round(Int, seconds)) Precompiling_lines=$(count(l -> occursin("Precompiling", l), eachline(log))) new_ji=$(length(new)) packages=$(length(names)) log=$(basename(log))")
        println(io, "   ", join(("$k=$n" for (k, n) in sort!(collect(names))), ' '))
    end
end
