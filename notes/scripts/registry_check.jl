# SPIKE: are BaseSyntax, JuliaSyntax and JuliaLowering in the registries that Pkg reaches, and for which Julia versions?
using Pkg, UUIDs
Pkg.Registry.update()
regs = Pkg.Registry.reachable_registries()
println("VERSION = ", VERSION, "; registries: ", [r.name for r in regs])
candidates = ["BaseSyntax" => "a901ca6a-331f-4dff-b5f6-9ec4ddfd738c",
              "JuliaSyntax" => "70703baa-626e-46a2-a12c-08ffd08c73b4",
              "JuliaLowering" => "f3c80556-a63f-4383-b822-37d64f81a311"]
const JULIA_UUID = UUID("1222c4b2-2114-5bfd-aeef-88e4692bbb3e")
function julia_compat(info, v)
    for (range, d) in info.compat
        v in range && haskey(d, JULIA_UUID) && return string(d[JULIA_UUID])
    end
    return "(no entry)"
end
for (name, uuid) in candidates
    hits = [(r, e) for r in regs for (u, e) in r.pkgs if u == UUID(uuid)]
    # also by name, in case the uuid differs
    byname = [(r, u) for r in regs for (u, e) in r.pkgs if e.name == name && u != UUID(uuid)]
    if isempty(hits)
        println(rpad(name, 15), "NOT registered under uuid ", uuid, isempty(byname) ? " (and no package of that name)" : "; same name, other uuid: $(byname)")
        continue
    end
    for (r, e) in hits
        info = Pkg.Registry.registry_info(r, e)
        println(rpad(name, 15), "registered in ", r.name, "; repo ", info.repo, "; subdir ", repr(info.subdir), "; deprecated ", info.deprecated)
        for v in sort(collect(keys(info.version_info)))
            println("    ", v, "  yanked=", info.version_info[v].yanked, "  julia = ", julia_compat(info, v))
        end
    end
end
