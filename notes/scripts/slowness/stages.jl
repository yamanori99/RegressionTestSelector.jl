# One child process of the test item "a change of each kind", stage by stage, on 1.13 and 1.14, alternating.
using Statistics, Dates
const W = "/private/tmp/claude-501/slow"
# SOURCE and TESTS of the fixture, read from the test file.
function consts(ex, found)
    ex isa Expr || return found
    ex.head === :const && ex.args[1].args[1] in (:SOURCE, :TESTS) && (found[ex.args[1].args[1]] = Core.eval(Main, ex.args[1].args[2]))
    foreach(a -> consts(a, found), ex.args)
    return found
end
const F = consts(Meta.parseall(read(joinpath(W, "wt114", "test", "selection.jl"), String)), Dict{Symbol,String}())
julia(v) = Cmd(["/Users/admin/.julia/juliaup/julia-$(v == "113" ? "1.13.4" : "1.14.0-beta2")+0.aarch64.apple.darwin14/Julia-1.$(v[2:3]).app/Contents/Resources/julia/bin/julia", "--depwarn=yes", "-g1", "--startup-file=no"])
function fixture(v)
    pkg = joinpath(mktempdir(), "SelectionKinds")
    mkpath(joinpath(pkg, "src")); mkpath(joinpath(pkg, "test"))
    write(joinpath(pkg, "Project.toml"), "name = \"SelectionKinds\"\nuuid = \"6d0b3c2a-0000-4000-8000-0000000000$(v[2:3])\"\nversion = \"0.1.0\"\n")
    write(joinpath(pkg, "src", "SelectionKinds.jl"), "module SelectionKinds\n$(F[:SOURCE])\nend\n")
    write(joinpath(pkg, "test", "runtests.jl"), "using RegressionTestSelector, SelectionKinds\n$(F[:TESTS])\n")
    return pkg
end
function child(v, pkg, args; mode=nothing)
    env = Dict(k => x for (k, x) in ENV if !(k in ("JULIA_LOAD_PATH", "JULIA_PROJECT", "RTS_MODE")))
    env["JULIA_LOAD_PATH"] = join([joinpath(W, "wt$v"), pkg, "@stdlib"], ':')
    mode === nothing || (env["RTS_MODE"] = mode)
    out = IOBuffer()
    cmd = setenv(`$(julia(v)) --project=$pkg $args`, env)
    t = @elapsed ok = success(pipeline(cmd; stdout=out, stderr=out))
    text = String(take!(out))
    # A changed macro makes its test item fail, as it should: that run counts.
    ok || occursin(r"macro: Test Failed", text) || error("failed: $v $args $mode\n$text")
    return t, text
end
stamp = Ref(0)
touch_source(path) = open(io -> println(io, "# touch $(time_ns()) $(stamp[] += 1)"), path, "a")
results = Dict{Tuple{String,String},Vector{Float64}}()
order = String[]
add!(stage, v, t) = (stage in order || push!(order, stage); push!(get!(results, (stage, v), Float64[]), t))
pk = Dict(v => fixture(v) for v in ("113", "114"))
src(v) = joinpath(pk[v], "src", "SelectionKinds.jl")
rts(v) = joinpath(W, "wt$v", "src", "RegressionTestSelector.jl")
originals = Dict(v => read(rts(v), String) for v in ("113", "114"))
for v in ("113", "114")                       # warm up, not counted
    child(v, pk[v], `-e "using RegressionTestSelector, SelectionKinds"`)
end
try
    for round in 1:3, v in ("113", "114")
        p = pk[v]; t = joinpath(p, "test", "runtests.jl")
        add!("a  start only", v, child(v, p, `-e ""`)[1])
        add!("b  using fixture, cached", v, child(v, p, `-e "using SelectionKinds"`)[1])
        touch_source(src(v)); add!("b' using fixture, precompiles", v, child(v, p, `-e "using SelectionKinds"`)[1])
        add!("c  using RTS, cached", v, child(v, p, `-e "using RegressionTestSelector"`)[1])
        touch_source(rts(v)); add!("c' using RTS, precompiles", v, child(v, p, `-e "using RegressionTestSelector"`)[1])
        child(v, p, `-e "using RegressionTestSelector, SelectionKinds"`)
        add!("-  tests, no RTS_MODE", v, child(v, p, `$t`)[1])
        add!("d  record", v, child(v, p, `$t`; mode="record")[1])
        add!("e1 plan, unchanged", v, child(v, p, `$t`; mode="plan")[1])
        add!("e2 select, unchanged", v, child(v, p, `$t`; mode="select")[1])
        original = read(src(v), String)
        for (label, edit) in (("method body", "s.a * s.a" => "s.a * s.a + 0"), ("macro", ":(2 * " => ":(3 * "))
            for mode in ("plan", "select")
                changed = replace(original, edit); changed == original && error("edit not found")
                write(src(v), changed); touch_source(src(v))
                time, text = child(v, p, `$t`; mode)
                add!("e  $mode, $label changed", v, time)
                round == 1 && println(v, " ", mode, " ", label, ": ", something(match(r"\d+ of \d+ test items run", text), (match="",)).match)
            end
            write(src(v), original)
        end
        println("round $round $v done"); flush(stdout)
    end
finally
    foreach(v -> write(rts(v), originals[v]), ("113", "114"))
end
println("\n", Dates.now(), "\nstage | 1.13.4 median (all) | 1.14 median (all) | ratio")
for s in order
    a, b = results[(s, "113")], results[(s, "114")]
    f(x) = string(round(median(x); digits=2), " (", join(round.(x; digits=2), ' '), ")")
    println(rpad(s, 34), " | ", f(a), " | ", f(b), " | ", round(median(a) / median(b); digits=2))
end
