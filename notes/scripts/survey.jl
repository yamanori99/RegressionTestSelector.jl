# Inspect internal APIs without calling them: isdefined, methods, fieldnames/types.
println("VERSION = ", VERSION, "  commit = ", Base.GIT_VERSION_INFO.commit_short)
function fns(mod, names)
    for n in names
        if !isdefined(mod, n)
            println(rpad("$mod.$n", 55), "MISSING")
            continue
        end
        f = getfield(mod, n)
        if f isa Function
            println(rpad("$mod.$n", 55), "function")
            for m in methods(f)
                sig = Base.unwrap_unionall(m.sig).parameters[2:end]
                println("    (", join(string.(sig), ", "), ")  nargs=", m.nargs, " isva=", m.isva, "  ", m.file, ":", m.line)
            end
        elseif f isa DataType || f isa UnionAll
            T = Base.unwrap_unionall(f)
            println(rpad("$mod.$n", 55), "type  ", f)
            for (fn, ft) in zip(fieldnames(T), fieldtypes(T))
                println("    ", fn, " :: ", ft)
            end
        else
            println(rpad("$mod.$n", 55), typeof(f), "  ", repr(f))
        end
    end
end
JL = Base.JuliaLowering
println("== Lowering"); fns(JL, [:rebase_layers, :expand_forms_1, :expand_forms_2, :resolve_scopes, :get_binding, :eval_closure_type])
fns(Base, [:JuliaLowering, :JuliaSyntax, :expr_to_syntax, :Syntax, :SyntaxContext, :ScopeLayer])
println("== Compiler"); fns(Base, [:Compiler, :get_ci_mi]); fns(Base.Compiler, [:verify_method, :may_invoke_generator])
println("== Core types used by edges"); fns(Core, [:PossiblyAmbiguous, :Binding, :CodeInstance, :MethodTable])
println("== Binding partitions"); fns(Base, [:lookup_binding_partition, :binding_kind, :partition_restriction, :is_some_explicit_imported, :is_some_implicit])
fns(Core, [:BindingPartition])
println("== binding kinds"); for n in names(Base; all=true); s = string(n); startswith(s, "PARTITION_KIND_") && println("  ", s, " = ", getfield(Base, n)); end
