# Checks run_limited (`.github/stage3/limited.jl` on the stage3 branch; copy kept here): normal exit, failing
# exit, a timeout, and a timeout of a command whose child process keeps running. Standard library only.
include(joinpath(@__DIR__, "limited.jl"))

function alive(pidfile)
    pid = parse(Int, strip(read(pidfile, String)))
    return ccall(:kill, Cint, (Cint, Cint), pid, 0) == 0
end

function check()
    dir = mktempdir(); log = joinpath(dir, "log"); ok = true
    expect(name, got, want) = (good = got == want; println(rpad(name, 34), "got ", got, ", expected ", want, good ? "" : "   UNEXPECTED"); ok &= good)
    expect("exits 0", run_limited(`sh -c 'echo out; echo err >&2'`, log, 10), 0)
    expect("output kept", occursin("out", read(log, String)) && occursin("err", read(log, String)), true)
    expect("exits 3", run_limited(`sh -c 'exit 3'`, log, 10), 3)
    t = @elapsed rc = run_limited(`sleep 60`, log, 2; grace=2)
    expect("times out", rc, 124)
    expect("stopped soon after the limit", t < 10, true)
    # A shell that starts a child and waits: the child must go with the group.
    pidfile = joinpath(dir, "child.pid")
    rc = run_limited(`sh -c "sleep 100 & echo \$! > $pidfile; wait"`, log, 2; grace=2)
    sleep(1)
    expect("times out with a child", rc, 124)
    expect("the child is gone", alive(pidfile), false)
    # A command that ignores SIGTERM is killed after the grace period.
    t = @elapsed rc = run_limited(`sh -c 'trap "" TERM; while true; do sleep 1; done'`, log, 1; grace=2)
    expect("SIGTERM ignored, SIGKILL after", (rc, t < 15), (124, true))
    return ok
end

exit(check() ? 0 : 1)
