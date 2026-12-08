using Statistics
bin(v, m) = "/Users/admin/.julia/juliaup/julia-$v+0.aarch64.apple.darwin14/Julia-$m.app/Contents/Resources/julia/bin/julia"
cs = [("1.13", bin("1.13.4", "1.13"), nothing), ("1.14 default", bin("1.14.0-beta2", "1.14"), nothing), ("1.14 OBJCACHE=0", bin("1.14.0-beta2", "1.14"), "0")]
acc = Dict{Tuple{String,String},Vector{Float64}}()
for round in 1:3, (name, exe, cache) in cs, what in ("arith", "generic")
    e = Dict(k => x for (k, x) in ENV if !startswith(k, "JULIA_OBJCACHE")); cache === nothing || (e["JULIA_OBJCACHE"] = cache)
    out = read(setenv(`$exe --depwarn=yes -g1 --startup-file=no /private/tmp/claude-501/slow2/synthetic.jl $what`, e), String)
    f = split(only(filter(startswith("M\t"), split(out, '\n'))), '\t')
    push!(get!(acc, (name, what), Float64[]), parse(Float64, f[4]))
end
for what in ("arith", "generic"), (name, _, _) in cs
    println(what, " ", rpad(name, 18), round(median(acc[(name, what)]); digits=2), "  ", round.(acc[(name, what)]; digits=2))
end
