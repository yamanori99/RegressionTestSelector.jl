# The differences between versions of Julia that the rest of the package sees:
# they are chosen here, by whether Julia has a name, and the other files use
# only what this file defines.

# Lowering spells the type of the function in the signature of a method,
# `typeof(f)` for a function and `Type{T}` for a type, with `Core.TypeEqOf`
# (JuliaLang/julia#62287).  Before, the call is `Core.Typeof`.
@static if isdefined(Core, :TypeEqOf)
    const SELF_TYPE_FUNCTION = Core.TypeEqOf
else
    const SELF_TYPE_FUNCTION = Core.Typeof
end

# `Core.TypeEgal{T}` is a kind of `Type{T}` that takes no type variable.
# Before, there is no such type.
@static if isdefined(Core, :TypeEgal)
    is_type_egal(@nospecialize(x)) = x === Core.TypeEgal
else
    is_type_egal(@nospecialize(x)) = false
end

# `Core.PossiblyAmbiguous` marks the next item of the edges of a code instance
# (JuliaLang/julia#62322).  Before, there is no such item.
@static if isdefined(Core, :PossiblyAmbiguous)
    is_possibly_ambiguous_marker(@nospecialize(x)) = x isa Core.PossiblyAmbiguous
else
    is_possibly_ambiguous_marker(@nospecialize(x)) = false
end

# A method is defined by a call of `Core.define_method` (JuliaLang/julia#62320).
# Before, lowered code defines it with an `Expr(:method, ...)` statement.
@static if isdefined(Core, :define_method)
    is_define_method(@nospecialize(f)) = f === Core.define_method
    is_method_expr(@nospecialize(stmt)) = false
else
    is_define_method(@nospecialize(f)) = false
    is_method_expr(@nospecialize(stmt)) = Meta.isexpr(stmt, :method)
end

# The syntax trees of JuliaLowering and its functions, which are in Base when
# JuliaLowering lowers the code of Julia (1.14).  Before, lowering is flisp, and
# stand-ins let the package load: no value is a `Syntax`, and the functions that
# analyze syntax raise.  `names!` catches that, so the names that a statement
# means are not found, and a selection runs more test items.
@static if isdefined(Base, :Syntax)
    const Syntax = Base.Syntax
    const SyntaxContext = Base.SyntaxContext
    const ScopeLayer = Base.ScopeLayer
    const expr_to_syntax = Base.expr_to_syntax
    const JuliaLowering = Base.JuliaLowering
    const JuliaSyntax = Base.JuliaSyntax
else
    struct Syntax end
    struct SyntaxContext end
    struct ScopeLayer end
    no_lowering(args...) = error("this version of Julia has no JuliaLowering in Base")
    const expr_to_syntax = no_lowering
    # A `module` expression has to be at top level, which a branch of
    # `@static if` is not: `@eval` defines the stand-ins in this branch only.
    const JuliaSyntax = @eval module NoJuliaSyntax end
    const JuliaLowering = @eval module NoJuliaLowering
    no_lowering(args...) = error("this version of Julia has no JuliaLowering in Base")
    const rebase_layers = no_lowering
    const expand_forms_1 = no_lowering
    const expand_forms_2 = no_lowering
    const resolve_scopes = no_lowering
    const get_binding = no_lowering
    const eval_closure_type = no_lowering
    end
end
