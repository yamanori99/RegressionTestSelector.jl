# The differences between versions of Julia that the rest of the package sees.
# Everything is chosen here by the version of Julia: the other files call only
# what this file defines.  The numbers are the `VERSION` of the first build of
# master (1.14.0-DEV.N) that has the change, counted from the commit that set
# `VERSION` to 1.14.0-DEV (JuliaLang/julia#59818), as `git rev-list --count`
# does; a build of release-1.14 or later is above all of them.

# Lowering spells the type of the function in the signature of a method, `typeof(f)`
# for a function and `Type{T}` for a type, with `Core.TypeEqOf` (JuliaLang/julia#62287,
# 1.14.0-DEV.2615).  Before, the call is `Core.Typeof`.
@static if VERSION >= v"1.14.0-DEV.2615"
    const SELF_TYPE_FUNCTION = Core.TypeEqOf
else
    const SELF_TYPE_FUNCTION = Core.Typeof
end

# `Core.PossiblyAmbiguous` marks the next item of the edges of a code instance
# (JuliaLang/julia#62322, 1.14.0-DEV.3498).  Before, there is no such item.
@static if VERSION >= v"1.14.0-DEV.3498"
    is_possibly_ambiguous_marker(@nospecialize(x)) = x isa Core.PossiblyAmbiguous
else
    is_possibly_ambiguous_marker(@nospecialize(x)) = false
end

# A method is defined by a call of `Core.define_method` (JuliaLang/julia#62320, "Turn
# Expr(:method) into a builtin", 1.14.0-DEV.2828).  Before, lowered code defines a
# method with an `Expr(:method, ...)` statement of its own.
@static if VERSION >= v"1.14.0-DEV.2828"
    is_define_method(@nospecialize(f)) = f === Core.define_method
    is_method_expr(@nospecialize(stmt)) = false
else
    is_define_method(@nospecialize(f)) = false
    is_method_expr(@nospecialize(stmt)) = Meta.isexpr(stmt, :method)
end

# The syntax trees of JuliaLowering and its functions.  They are in Base from
# 1.14 (the build that has `Base.Syntax`); a name of this file is the name that
# the rest of the package uses.
@static if isdefined(Base, :Syntax)
    const Syntax = Base.Syntax
    const SyntaxContext = Base.SyntaxContext
    const ScopeLayer = Base.ScopeLayer
    const expr_to_syntax = Base.expr_to_syntax
    const JuliaLowering = Base.JuliaLowering
    const JuliaSyntax = Base.JuliaSyntax
else
    # SPIKE (julia-1.13-spike only): placeholders, so that the package loads on 1.13, where lowering is
    # flisp and there is no JuliaLowering in Base.  Nothing is a `Syntax`, and the functions that analyze
    # syntax trees raise: `names!` catches that and does not find the names of a statement.  The packages
    # that JETLS.jl pins (BaseSyntax, JuliaSyntax, JuliaLowering) would replace this.
    struct Syntax end
    struct SyntaxContext end
    struct ScopeLayer end
    expr_to_syntax(@nospecialize(ex)) = error("no JuliaLowering on this version of Julia (placeholder)")
    # A `module` expression has to be at top level, which a branch of `@static if` is not: `@eval` it, so
    # that the modules exist only on this branch.
    const JuliaSyntax = @eval module PlaceholderJuliaSyntax end
    const JuliaLowering = @eval module PlaceholderJuliaLowering
    unavailable(args...) = error("no JuliaLowering on this version of Julia (placeholder)")
    rebase_layers(args...) = unavailable()
    expand_forms_1(args...) = unavailable()
    expand_forms_2(args...) = unavailable()
    resolve_scopes(args...) = unavailable()
    get_binding(args...) = unavailable()
    eval_closure_type(args...) = unavailable()
    end
end

# Whether expanding a macro leaves an entry in the dispatch cache, by which a
# recording knows the test items that expand it.  Observed on 1.14.0-beta2; on
# 1.13.4, where flisp expands macros, it does not.  Chosen as above, since the
# build that changed it was not looked for.
@static if isdefined(Base, :Syntax)
    const MACRO_CALLS_RECORDED = true
else
    const MACRO_CALLS_RECORDED = false
end

# The functions with which lowering defines the type of a closure in one call
# (JuliaLowering), and the modules whose methods are lowering.
const CLOSURE_TYPE_CALL = JuliaLowering.eval_closure_type
const LOWERING_MODULES = (JuliaLowering, JuliaSyntax)
