# SPIKE: in the temporary environment of lowering_setup.jl, where are the names that RTS takes from Base on 1.14/1.15?
println("VERSION = ", VERSION, "  commit = ", Base.GIT_VERSION_INFO.commit_short)
using BaseSyntax, JuliaSyntax, JuliaLowering
const BS, JS, JL = BaseSyntax, JuliaSyntax, JuliaLowering
function where_is(name::Symbol)
    hits = String[]
    for (label, m) in ("BaseSyntax" => BS, "JuliaSyntax" => JS, "JuliaLowering" => JL)
        isdefined(m, name) && push!(hits, string(label, isdefined(m, name) && name in names(m) ? " (exported)" : " (unexported)"))
    end
    println(rpad(name, 20), isempty(hits) ? "NOWHERE" : join(hits, ", "))
end
println("-- where the names are (Base.X on 1.14/1.15):")
foreach(where_is, [:Syntax, :SyntaxContext, :ScopeLayer, :expr_to_syntax, :SyntaxTree, :SyntaxGraph])
println("-- JuliaLowering functions that RTS calls on 1.14/1.15:")
foreach(where_is, [:rebase_layers, :expand_forms_1, :expand_forms_2, :resolve_scopes, :get_binding, :eval_closure_type, :activate!])
for (label, T) in ("BaseSyntax.Syntax" => :Syntax, "BaseSyntax.SyntaxContext" => :SyntaxContext, "BaseSyntax.ScopeLayer" => :ScopeLayer)
    isdefined(BS, T) || continue
    X = getfield(BS, T)
    println(label, " :: ", X isa Union{DataType,UnionAll} ? Tuple(fieldnames(Base.unwrap_unionall(X))) : typeof(X))
end
for n in (:rebase_layers, :expand_forms_1, :expand_forms_2, :resolve_scopes, :get_binding, :eval_closure_type, :activate!, :expr_to_syntax)
    for (label, m) in ("BaseSyntax" => BS, "JuliaLowering" => JL)
        isdefined(m, n) || continue
        f = getfield(m, n)
        f isa Function || continue
        for me in methods(f)
            println("  ", label, ".", n, "  ", Base.unwrap_unionall(me.sig).parameters[2:end], "  ", me.file, ":", me.line)
        end
    end
end
println("-- the pipeline of resolved_syntax (src/core/special/names.jl) in this environment:")
m = Module(:Probe)
ex = :(f(x) = x + y)
try
    st = JL.rebase_layers(BS.expr_to_syntax(ex), m)
    println("rebase_layers ok: ", typeof(st))
    world = Base.get_world_counter()
    expanded = JL.expand_forms_1(st, world, true)
    ctx, desugared = JL.expand_forms_2(expanded, world)
    ctx, resolved = JL.resolve_scopes(ctx, desugared, false, false)
    println("pipeline ok: ", typeof(resolved), " ; bindings: ", typeof(ctx.bindings))
    println("isa BaseSyntax.Syntax: ", resolved isa BS.Syntax)
catch e
    println("pipeline FAILED: ", sprint(showerror, e)[1:min(end, 600)])
end
println("-- activate! :")
try
    println(" before: Core._lower methods = ", length(methods(Core._lower)))
    r = JL.activate!(true)
    println(" activate!(true) returned ", repr(r))
    println(" eval a closure and a macro after activation: ", Core.eval(m, :(let a = 2; g = x -> x + a; g(3) end)))
    JL.activate!(false)
    println(" activate!(false) ok; eval again: ", Core.eval(m, :(let a = 2; g = x -> x + a; g(3) end)))
catch e
    println(" activate! FAILED: ", sprint(showerror, e)[1:min(end, 600)])
end
