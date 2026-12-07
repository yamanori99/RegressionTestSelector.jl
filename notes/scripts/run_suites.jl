# Run the full test suite of one commit on several Julia channels, one after another, each in its own export of
# the commit. Every argument of every command is passed separately. For 1.13 the `julia` compat of the exported
# copy (never of the repository) is relaxed. Standard library only.
# Usage: julia run_suites.jl REPO COMMIT WORKDIR CHANNEL...
using Dates
include(joinpath(@__DIR__, "limited.jl"))

repo, commit, work = ARGS[1:3]
channels = ARGS[4:end]
logs = joinpath(@__DIR__, "..", "logs")
sha = readchomp(`git -C $repo rev-parse --short $commit`)

for channel in channels
    stamp = Dates.format(now(), "yyyymmdd-HHMMSS")
    copy = mkpath(joinpath(work, "$channel-$stamp"))
    tarball = copy * ".tar"
    run(`git -C $repo archive --format=tar -o $tarball $commit`)
    run(`tar -xf $tarball -C $copy`)
    if channel == "1.13"
        for file in ("Project.toml", joinpath("RegressionTestSelectorCLI", "Project.toml"))
            path = joinpath(copy, file)
            old = read(path, String)
            new = replace(old, "julia = \"1.14 - 1.15\"" => "julia = \"1.13 - 1.15\"")
            old == new && error("compat not found in $file")
            write(path, new)
        end
    end
    # An experiment may patch the exported copy; the log name says so.
    patch = get(ENV, "RTS_PATCH", "")
    isempty(patch) || run(Cmd(`git apply -p1 $patch`; dir=copy))
    suffix = isempty(patch) ? "" : "-patched"
    log = joinpath(logs, "$channel-$stamp-suite-$sha$suffix.log")
    ispath(log) && error("log exists: $log")
    code = "using InteractiveUtils; println(\"VERSION = \", VERSION); versioninfo(); using Pkg; Pkg.test()"
    cmd = Cmd(`julia +$channel --startup-file=no --project=$copy -e $code`; dir=copy)
    seconds = @elapsed status = run_limited(cmd, log, 3 * 3600)
    println("channel=$channel commit=$sha exit=$status seconds=$(round(Int, seconds)) log=$log")
    flush(stdout)
end
