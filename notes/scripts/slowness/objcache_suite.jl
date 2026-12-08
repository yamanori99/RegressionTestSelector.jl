# The full suite on 1.14 with the JIT object cache off and on, alternating, twice each.
using Dates
include("/Users/admin/GitHub/RegressionTestSelector.jl/notes/scripts/limited.jl")
wt = "/private/tmp/claude-501/slow/wt114"
for n in 1:2, (name, cache) in (("objcache0", "0"), ("default", nothing))
    env = Dict(k => v for (k, v) in ENV if !startswith(k, "JULIA_OBJCACHE"))
    cache === nothing || (env["JULIA_OBJCACHE"] = cache)
    log = "/Users/admin/GitHub/RegressionTestSelector.jl/notes/logs/1.14-$(Dates.format(now(), "yyyymmdd-HHMMSS"))-$name-$n-9b5f767.log"
    ispath(log) && error("log exists")
    code = "using InteractiveUtils; println(\"VERSION = \", VERSION); println(\"JULIA_OBJCACHE = \", get(ENV, \"JULIA_OBJCACHE\", \"(unset)\")); versioninfo(); using Pkg; Pkg.test()"
    load = readchomp(`uptime`)
    seconds = @elapsed status = run_limited(Cmd(setenv(`julia +1.14 --startup-file=no --project=$wt -e $code`, env); dir=wt), log, 3 * 3600)
    row = first(Iterators.filter(l -> occursin(r"^RegressionTestSelector +\|", l), eachline(log)), 1)
    println("$name $n: exit=$status seconds=$(round(Int, seconds)) | $(replace(join(row), r" +" => " ")) | before: $load | log=$(basename(log))")
    flush(stdout)
end
