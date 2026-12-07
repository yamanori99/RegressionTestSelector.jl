# Experiment: the test item "a type reads back from its text as itself" of test/texts.jl without
# `Core.TypeEgal{Int}` (a 1.14 name). Usage: julia texts_types_113.jl REPO
push!(LOAD_PATH, ARGS[1])
using Test, RegressionTestSelector
const R = RegressionTestSelector
println("VERSION = ", VERSION)
@testset "a type reads back from its text as itself" begin
    names = R.Names(R.Target(RegressionTestSelector))
    reader = R.TypeReader(names)
    for T in Any[Val{Int32(1)}, Val{Float16(1.5)}, Val{:a}, Val{'c'}, Val{(1, :b)}, Val{0x03}, Val{nothing}, Val{sin},
                 Vector{<:Real}, Union{}, Tuple{}, Type{Tuple{}}, Tuple{Vararg{Int}}, Tuple{Vararg{Int,N}} where N,
                 Tuple{typeof(R.read_trace), String}, Tuple{Type{R.Item}, Vararg{Any}}, Type{<:AbstractVector{<:Real}},
                 Dict{K,V} where {K<:Integer,V}, Array{T,N} where N where T>:Int, Union{Int, Val{T}} where T,
                 Val{NaN}, Val{()}]
        @test R.read_type(reader, R.type_text(names, T)) == T
    end
    # `show` writes `Int32(1)` as `1`, which is another value.
    @test R.type_text(names, Val{Int32(1)}) == "Base.Val{Core.Int32(1)}"
    # A value that is written by its `show` is read back as any value.
    @test Val{1//2} <: R.read_type(reader, R.type_text(names, Val{1//2})) != Val{1//2}
    # A name that does not exist here is any type.
    @test R.read_type(reader, "Base.Val{Main.NoSuchType}") == (Val{T} where T)
    # A type is built, never evaluated.
    @test R.read_type(reader, "Base.Val{error(\"evaluated\")}") == (Val{T} where T)

end
