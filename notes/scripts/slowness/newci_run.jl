src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])
for v in ("113", "114")
    pk = fixture(v)
    child(v, pk, `$(joinpath(pk, "test", "runtests.jl"))`; mode="record")
    println(v, " ", join(filter(startswith("S "), split(child(v, pk, `$(joinpath(W, "newci.jl"))`)[2], '\n')), '\n'))
end
