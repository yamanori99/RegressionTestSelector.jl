# SPIKE: a temporary environment (argument 1) with the JuliaLowering that JETLS.jl pins. Not RTS's Project.toml.
using Pkg
env = ARGS[1]
rev = "9ce25db04c"
url = "https://github.com/JuliaLang/julia"
Pkg.activate(env)
println("VERSION = ", VERSION)
Pkg.add([PackageSpec(url=url, rev=rev, subdir="BaseSyntax"),
         PackageSpec(url=url, rev=rev, subdir="JuliaSyntax"),
         PackageSpec(url=url, rev=rev, subdir="JuliaLowering")])
Pkg.status()
Pkg.precompile()
