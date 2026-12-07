# How a test item that calls a macro of the package is recorded, and what a change of the macro selects.
# Usage: julia +CHANNEL macro_probe.jl REPO
repo = abspath(ARGS[1])
push!(LOAD_PATH, repo)
using RegressionTestSelector
const R = RegressionTestSelector
println("VERSION = ", VERSION)

# 1. What a macro call leaves behind: the dispatch cache and the specializations.
module Probe
macro twice(ex)
    return :(2 * $(esc(ex)))
end
end
m = only(methods(getfield(Probe, Symbol("@twice"))))
count_entries() = (n = Ref(0); R.each_entry(e -> (occursin("@twice", string(e.sig)) && (n[] += 1)), Core.methodtable.cache); n[])
state(label) = println(label, ": dispatch cache entries=", count_entries(), " specializations=", length(collect(Base.specializations(m))),
    " unspecialized=", isdefined(m, :unspecialized))
state("before expansion")
Core.eval(Probe, Meta.parse("@twice(3)"))
state("after expansion")

# 2. A recording and two selections.
dir = mktempdir()
pkg = joinpath(dir, "MacroPkg")
mkpath(joinpath(pkg, "src")); mkpath(joinpath(pkg, "test"))
write(joinpath(pkg, "Project.toml"), "name = \"MacroPkg\"\nuuid = \"5f1c7c1e-0000-4000-8000-000000000001\"\nversion = \"0.1.0\"\n")
source = joinpath(pkg, "src", "MacroPkg.jl")
write(source, "module MacroPkg\nexport @twice\nfactor(n::Int) = 2\nmacro twice(ex)\n    return :(\$(factor(1)) * \$(esc(ex)))\nend\nend\n")
write(joinpath(pkg, "test", "runtests.jl"), """
    using RegressionTestSelector, MacroPkg
    @testitem "macro" begin
        @test @twice(3) == 6
    end
    @testitem "second" begin
        @test @twice(4) == 8
    end
    """)
function run_tests(mode)
    load_path = join([repo, pkg, "@stdlib"], ':')
    cmd = `$(Base.julia_cmd()) --startup-file=no --project=$pkg $(joinpath(pkg, "test", "runtests.jl"))`
    return read(addenv(cmd, "JULIA_LOAD_PATH" => load_path, R.env_pairs(R.EnvVars(; mode))...), String)
end
run_tests(R.MODE_RECORD)
trace = R.read_trace(R.recording_file(pkg, R.TRACE_FILE))
println("recorded methods: ", [x.name for x in trace.methods])
for item in trace.items
    println("item ", item.name, " reached: ", [trace.methods[i].name for i in item.methods])
end
write(source, replace(read(source, String), "factor(n::Int) = 2" => "factor(n::Int) = 3"))
run_tests(R.MODE_PLAN)
println("plan after the macro changed:")
print(read(R.recording_file(pkg, R.REPORT_FILE), String))
