# Which kinds of items appear in CodeInstance.edges for simple compiled code?
module P
g(x::Int) = x + 1
h(x) = x * 2
@noinline f(x::Int) = g(x) + h(x)          # g: concrete, h: concrete
@noinline k(x::Any) = h(x)                 # h: dynamic dispatch
@noinline m(x::Int) = invoke(g, Tuple{Int}, x)
end
using .P
for (name, args) in ((:f, (1,)), (:k, (1,)), (:m, (1,)))
    fn = getfield(P, name)
    fn(args...)
    mi = only(methods(fn)).specializations
    mi = mi isa Core.MethodInstance ? mi : first(mi)
    ci = mi.cache
    while true
        ci.owner === nothing && isdefined(ci, :edges) && println(name, ": ", [typeof(e) == Int ? e : typeof(e) for e in ci.edges])
        isdefined(ci, :next) || break
        ci = ci.next
    end
end
