# Which of the internal names that RTS uses exist, without calling any of them. Tolerant of missing modules.
println("VERSION = ", VERSION, "  commit = ", Base.GIT_VERSION_INFO.commit_short)
function look(path::AbstractString)
    parts = split(path, '.')
    obj = Main
    for (i, p) in enumerate(parts)
        s = Symbol(p)
        if !(obj isa Module) || !isdefined(obj, s)
            println(rpad(path, 52), "MISSING (at ", join(parts[1:i], '.'), ")")
            return
        end
        obj = getfield(obj, s)
    end
    info = obj isa Function ? "function, $(length(methods(obj))) method(s)" :
           obj isa Union{DataType,UnionAll} ? "type, fields = $(Tuple(fieldnames(Base.unwrap_unionall(obj))))" :
           obj isa Module ? "module" : string(typeof(obj))
    println(rpad(path, 52), info)
end
for p in ["Base.JuliaLowering", "Base.JuliaSyntax", "Base.Syntax", "Base.SyntaxContext", "Base.ScopeLayer", "Base.expr_to_syntax",
          "Base.JuliaLowering.rebase_layers", "Base.JuliaLowering.expand_forms_1", "Base.JuliaLowering.expand_forms_2",
          "Base.JuliaLowering.resolve_scopes", "Base.JuliaLowering.get_binding", "Base.JuliaLowering.eval_closure_type",
          "Base.Compiler", "Base.Compiler.verify_method", "Base.Compiler.may_invoke_generator", "Base.get_ci_mi",
          "Core.PossiblyAmbiguous", "Core.Binding", "Core.CodeInstance", "Core.MethodTable", "Core.BindingPartition",
          "Base.lookup_binding_partition", "Base.binding_kind", "Base.partition_restriction",
          "Base.is_some_explicit_imported", "Base.is_some_implicit", "Core._setlowerer!", "Core._lower", "Base.fl_lower"]
    look(p)
end
println("-- Base names with PARTITION_KIND_ or BINDING_KIND_:")
for n in names(Base; all=true)
    s = string(n)
    (startswith(s, "PARTITION_KIND_") || startswith(s, "BINDING_KIND_")) && println("  ", s, " = ", getfield(Base, n))
end
