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
