# The public names of the modules of the package, and whether it loads. Usage: julia public_names.jl REPO
push!(LOAD_PATH, ARGS[1])
using RegressionTestSelector
const R = RegressionTestSelector
names = R.public_names(R.Target(R))
println("VERSION = ", VERSION, ": ", length(names), " public names")
foreach(x -> println("  ", join(x.mod, "."), " : ", x.name), names)
