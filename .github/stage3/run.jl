# One job of the stage 3 replay (fork-only; the method is in notes/stage3-plan.md of the fork-notes branch).
#
#   TOP=<commit> julia --startup-file=no run.jl <step 1..20> <output dir>
#
# Records every test item at the parent of the step's commit, then plans at the commit, twice. The Julia that
# runs this script is the Julia under test. Run it from a COPY of this directory: the checkouts below replace
# the working tree. Standard library only.

using InteractiveUtils: versioninfo

const TOP = ENV["TOP"]                 # the top of the replayed range, fixed by the workflow
const LIMIT = parse(Int, get(ENV, "STAGE3_LIMIT", "3600"))     # seconds per Pkg.test
const HERE = @__DIR__

length(ARGS) == 2 || error("usage: julia run.jl <step> <output dir>")
const STEP = parse(Int, ARGS[1])
const OUT = ARGS[2]
mkpath(OUT)
const RESULT = joinpath(OUT, "result.tsv")

include(joinpath(HERE, "compare.jl"))
include(joinpath(HERE, "limited.jl"))

kv(key, value) = open(io -> println(io, key, '\t', value), RESULT, "a")

# The commit and the parent of the step: `git rev-list --reverse --parents -n 20 TOP`, oldest first.
function step_commits(step)
    lines = split(strip(read(`git rev-list --reverse --parents -n 20 $TOP`, String)), '\n')
    1 <= step <= length(lines) || error("no step $step below $TOP")
    child, parent = split(lines[step])
    return String(child), String(parent)
end

# Checks out `sha` and relaxes `[compat] julia` in the same way for every Julia under test.
function state(sha)
    run(`git checkout -q --force $sha`)
    for file in ("Project.toml", joinpath("RegressionTestSelectorCLI", "Project.toml"))
        lines = readlines(file)
        lines = [l == "julia = \"1.15\"" ? "julia = \"1.14, 1.15\"" : l for l in lines]
        "julia = \"1.14, 1.15\"" in lines || error("no compat line to relax in $file")
        write(file, join(lines, '\n') * "\n")
    end
end

# `Pkg.test()` with the variables `vars`, its output in `log`; the exit status (124: the time limit stopped it).
function pkg_test(log, vars::Pair{String,String}...)
    julia = joinpath(Sys.BINDIR, Base.julia_exename())      # the Julia that runs this script, not the one on PATH
    cmd = addenv(`$julia --startup-file=no --project -e "using Pkg; Pkg.test()"`, vars...)
    return run_limited(cmd, log, LIMIT)
end

function test_summary(log)
    last = ""
    for line in eachline(log)
        occursin(r"^RegressionTestSelector +\|", line) && (last = join(split(line), ' '))
    end
    return isempty(last) ? "-" : last
end

# The Julia that wrote a recording (control 3): the first `VERSION commit` in the file.
function trace_julia(path)
    for line in eachline(path)
        m = match(r"\d+\.\d+\.\d+(?:-[A-Za-z0-9.]+)? [0-9a-f]{11}", line)
        m === nothing || return m.match
    end
    return "-"
end

child, parent = step_commits(STEP)
kv("step", STEP); kv("child", child); kv("parent", parent); kv("top", readchomp(`git rev-parse $TOP`))
kv("julia", string(VERSION, ' ', Base.GIT_VERSION_INFO.commit_short))
open(io -> versioninfo(io), joinpath(OUT, "versioninfo.txt"), "w")

# --- record every test item at the parent
state(parent)
rm(".rts"; recursive=true, force=true)
mkpath(".rts")
t0 = time()
rc = pkg_test(joinpath(OUT, "record.log"), "RTS_MODE" => "record")
kv("record_exit", rc); kv("record_seconds", round(Int, time() - t0))
kv("record_summary", test_summary(joinpath(OUT, "record.log")))
if isfile(".rts/trace.tsv")
    kv("trace_written", "yes")
    kv("trace_julia", trace_julia(".rts/trace.tsv"))
else
    kv("trace_written", "no")
end

# --- plan at the commit, twice (control 1)
state(child)
for p in ("A", "B")
    rm(".rts/report.tsv"; force=true)
    local rc = pkg_test(joinpath(OUT, "plan$p.log"), "RTS_MODE" => "plan", "RTS_EXPLAIN" => "on")
    kv("plan$(p)_exit", rc)
    isfile(".rts/report.tsv") ? cp(".rts/report.tsv", joinpath(OUT, "plan$p.report.tsv")) : kv("plan$(p)_report", "missing")
end
if isfile(joinpath(OUT, "planA.report.tsv")) && isfile(joinpath(OUT, "planB.report.tsv"))
    kv("plan_AB", describe(compare_reports(joinpath(OUT, "planA.report.tsv"), joinpath(OUT, "planB.report.tsv"))))
end
