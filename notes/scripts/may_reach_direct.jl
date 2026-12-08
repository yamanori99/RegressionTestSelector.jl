push!(LOAD_PATH, ARGS[1]); using RegressionTestSelector; const R = RegressionTestSelector
module M
    struct Op <: Function end
    (::Op)(x) = 1
    struct P{T} <: Function end
    apply(f) = 1
    apply(f::Op) = 2
end
t = R.Target(RegressionTestSelector); names_ = R.Names(t); reader = R.TypeReader(names_)
Core.eval(reader.scope, Expr(:const, Expr(:(=), :Main, Main)))
for T in (M.Op, M.P{Int})
    text = R.type_text(names_, T); println(rpad(repr(T), 20), " text = ", text, "   read = ", R.read_type(reader, text))
end
for (label, m, sig) in (("callee", which(M.Op(), (Any,)), Tuple{M.Op,Int}), ("argument", which(M.apply, (M.Op,)), Tuple{typeof(M.apply),M.Op}))
    call = R.RecordedSignature(names_, sig)
    println(label, ": truly intersects = ", typeintersect(sig, m.sig) !== Union{}, ", may_reach = ", R.may_reach(reader, m, R.type_text(names_, m.sig), call), "   (", call.text, ")")
end
# the branch for a callee that cannot be read at all
m = which(M.apply, (M.Op,))
unreadable = R.RecordedSignature(R.OTHER_CALLEE, "Main.NoSuchModule.f", "Tuple{Main.NoSuchModule.f}", R.RecordedSignature(names_, Tuple{typeof(M.apply),M.Op}).names)
println("unreadable callee: may_reach = ", R.may_reach(reader, m, "k", unreadable))
