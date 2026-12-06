# Run a command with a time limit, with the standard library only (no `timeout` command, which macOS lacks).

"""
    run_limited(cmd, log, seconds; grace=30) -> Int

Runs `cmd` with its output in the file `log`, in a process group of its own. When `seconds` have passed, the
whole group gets SIGTERM, and SIGKILL `grace` seconds later if it is still there. Returns the exit status of
`cmd`, or 124 (as `timeout` does) when the limit stopped it.
"""
function run_limited(cmd::Cmd, log::AbstractString, seconds::Real; grace::Real=30)
    return open(log, "w") do io
        proc = run(pipeline(ignorestatus(detach(cmd)); stdout=io, stderr=io); wait=false)
        group = -getpid(proc)                 # a negative pid is the process group of `proc`
        timed_out = Ref(false)
        timer = Timer(seconds) do _
            timed_out[] = true
            ccall(:kill, Cint, (Cint, Cint), group, 15)
            kill_later = Timer(grace) do _
                process_running(proc) && ccall(:kill, Cint, (Cint, Cint), group, 9)
            end
            @async (wait(proc); close(kill_later))
        end
        wait(proc)
        close(timer)
        timed_out[] ? 124 : proc.exitcode
    end
end
