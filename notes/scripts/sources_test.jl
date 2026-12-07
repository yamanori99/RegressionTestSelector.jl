# SPIKE: does the `[sources]` table of a package take effect in the environment of a user who adds that package?
# Two small packages are made in a temporary directory (argument 1): `SrcDep` (not registered anywhere) and `SrcUser`,
# which depends on `SrcDep` and lists it under `[sources]` with a git url and a revision.  A user environment then adds
# `SrcUser` in three ways: by url, by path (`Pkg.develop`), and by path (`Pkg.add`).
using Pkg, UUIDs
root = abspath(ARGS[1])
if length(ARGS) == 1
    rm(root; force=true, recursive=true)
    mkpath(root)
end
println("VERSION = ", VERSION)

git(dir, args...) = run(pipeline(Cmd(`git -c user.name=spike -c user.email=spike@example.invalid $args`; dir=dir); stdout=devnull))
function write_package(dir, name, uuid, deps::Vector{Pair{String,String}}, sources::String, body)
    mkpath(joinpath(dir, "src"))
    open(joinpath(dir, "Project.toml"), "w") do io
        println(io, "name = \"$name\"\nuuid = \"$uuid\"\nversion = \"0.1.0\"\n")
        isempty(deps) || (println(io, "[deps]"); foreach(d -> println(io, d.first, " = \"", d.second, "\""), deps); println(io))
        isempty(sources) || println(io, "[sources]\n", sources, "\n")
        println(io, "[compat]\njulia = \"1.10\"")
    end
    write(joinpath(dir, "src", "$name.jl"), "module $name\n$body\nend\n")
end
if length(ARGS) == 1
    # SrcDep: a git repository with one commit.
    dep = joinpath(root, "SrcDep")
    dep_uuid = string(uuid4())
    write_package(dep, "SrcDep", dep_uuid, Pair{String,String}[], "", "answer() = 42")
    git(dep, "init", "-q"); git(dep, "add", "-A"); git(dep, "commit", "-q", "-m", "SrcDep")
    dep_rev = readchomp(Cmd(`git rev-parse HEAD`; dir=dep))
    dep_url = "file://" * dep
    # SrcUser: depends on SrcDep, with [sources] pointing at the git repository.
    usr = joinpath(root, "SrcUser")
    write_package(usr, "SrcUser", string(uuid4()), ["SrcDep" => dep_uuid],
                  "SrcDep = {url = \"$dep_url\", rev = \"$(dep_rev[1:10])\"}", "using SrcDep\nfrom_dep() = SrcDep.answer()")
    git(usr, "init", "-q"); git(usr, "add", "-A"); git(usr, "commit", "-q", "-m", "SrcUser")
    usr_url = "file://" * usr
    
    
end
usr = joinpath(root, "SrcUser"); dep = joinpath(root, "SrcDep")
usr_url = "file://" * usr; dep_url = "file://" * dep
function attempt(label, f)
    env = joinpath(root, "env-" * replace(label, r"\W+" => "-"))
    mkpath(env)
    println("\n== ", label)
    try
        Pkg.activate(env; io=devnull)
        f()
        ok = try; Base.eval(Main, :(using SrcUser)); Base.invokelatest(() -> Main.SrcUser.from_dep()); catch e; "load failed: " * sprint(showerror, e)[1:min(end, 200)]; end
        println("   result: added; using SrcUser -> from_dep() = ", ok)
        man = read(joinpath(env, "Manifest.toml"), String)
        println("   manifest entry of SrcDep:")
        m = match(r"\[\[deps\.SrcDep\]\].*?(?=\n\[\[|\z)"s, man)
        println(m === nothing ? "   (none)" : join("     " .* split(strip(m.match), "\n"), "\n"))
    catch e
        println("   FAILED: ", sprint(showerror, e)[1:min(end, 400)])
    end
end

modes = Dict("add by url" => () -> Pkg.add(url=usr_url; io=stdout),
             "develop by path" => () -> Pkg.develop(path=usr; io=stdout),
             "add by path" => () -> Pkg.add(path=usr; io=stdout))
if length(ARGS) == 1
    # one process per attempt, so that a loaded SrcUser does not hide the next result
    for mode in ["add by url", "develop by path", "add by path"]
        run(ignorestatus(`$(Base.julia_cmd()) --startup-file=no $(@__FILE__) $root $mode`))
    end
else
    attempt(ARGS[2], modes[ARGS[2]])
end
