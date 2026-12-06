# A callee that no test item names, reached through a concretely typed call.
@noskip @testitem "an edit of a callee that a method calls selects the test items of the method" setup=[Package, Processes] begin
    mktempdir() do dir
        pkg = joinpath(dir, "Shapes")
        cp(joinpath(ROOT, "test", "fixtures", "Shapes"), pkg)
        edit!(pkg, "src/Shapes.jl", "perimeter(s::Square) = 4 * s.a" => "side(s::Square) = s.a\nperimeter(s::Square) = 4 * side(s)")
        @test record!(pkg).ok
        runs(edit) = chosen(planned(pkg, "src/Shapes.jl" => edit))
        # `side` is named by no test item; `perimeter` calls it, and the item "perimeter" calls `perimeter`.
        @test runs("side(s::Square) = s.a" => "side(s::Square) = s.a + 0") == ["perimeter"]
    end
end
