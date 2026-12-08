src = read("/private/tmp/claude-501/slow/stages.jl", String)
include_string(Main, src[1:first(findfirst("stamp = Ref(0)", src))-1])
const S = "/private/tmp/claude-501/slow2"
for v in ("113", "114")
    pk = fixture(v); child(v, pk, `$(joinpath(pk, "test", "runtests.jl"))`; mode="record")
    for o in ("-O0", "-O2")
        println(v, " ", o, " ", only(filter(startswith("N\t"), split(child(v, pk, `$o $(joinpath(S, "native.jl"))`)[2], '\n')))[3:end])
    end
end
