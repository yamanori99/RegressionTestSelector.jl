# Usage: julia +1.14 repro.jl RTS_DIR   Record a small package, add a method, select; then record afresh for the truth.
using UUIDs
const RTS = abspath(ARGS[1])
const CHANNEL = "+1.14"
const root = mktempdir(; cleanup=false)
const env = joinpath(root, "env")
run(`julia $CHANNEL --startup-file=no --project=$env -e "using Pkg; Pkg.develop([PackageSpec(path=ARGS[1]), PackageSpec(path=joinpath(ARGS[1], \"RegressionTestSelectorCLI\"))])" $RTS`)
# case => (source of the package, method that is added, the test, which holds before and fails after)
const CASES = [
    "Control" => ("""
        struct Op end
        op(x) = "generic"
        use(x) = op(x)
        """, "op(x::Int) = \"int\"", "use(1) == \"generic\""),
    "FunctionSingleton" => ("""
        struct Op <: Function end
        (::Op)(x) = "generic"
        use(x) = Op()(x)
        """, "(::Op)(x::Int) = \"int\"", "use(1) == \"generic\""),
    "PlainSingleton" => ("""
        struct Op end
        (::Op)(x) = "generic"
        use(x) = Op()(x)
        """, "(::Op)(x::Int) = \"int\"", "use(1) == \"generic\""),
    "OwnPercentOp" => ("""
        +%(a, b) = "generic"
        use(x) = x +% x
        """, "+%(a::Int, b::Int) = \"int\"", "use(1) == \"generic\""),
    "BasePercentOp" => ("""
        abstract type N end
        struct W <: N end
        Base.:+%(a::N, b::N) = "generic"
        use(x) = W() +% W()
        """, "Base.:+%(a::W, b::W) = \"int\"", "use(1) == \"generic\""),
"SingletonArgument" => ("""
    struct Op <: Function end
    (::Op)(x) = x
    apply(f) = "generic"
    use(x) = apply(Op())
    """, "apply(f::Op) = \"specific\"", "use(1) == \"generic\""),
]
for (name, (source, added, test)) in CASES
    pkg = joinpath(root, name); mkpath(joinpath(pkg, "src")); mkpath(joinpath(pkg, "test"))
    write(joinpath(pkg, "Project.toml"), """
        name = "$name"
        uuid = "$(uuid4())"
        version = "0.1.0"

        [extras]
        RegressionTestSelector = "968770ce-4f49-438f-9c1a-bedf8c449e48"
        Test = "8dfed614-e22c-5e08-85e1-65c5234f0b40"

        [sources]
        RegressionTestSelector = {path = "$RTS"}

        [compat]
        julia = "1.14"

        [targets]
        test = ["RegressionTestSelector", "Test"]
        """)
    src = joinpath(pkg, "src", "$name.jl")
    write(src, "module $name\nexport use\n$source\nend\n")
    write(joinpath(pkg, "test", "runtests.jl"), "using RegressionTestSelector, $name\n\n@testitem \"uses\" begin\n    @test $test\nend\n")
    function ci(step)
        out = tempname(); touch(out); log = joinpath(root, "$name-$step.log")
        cmd = addenv(`julia $CHANNEL --startup-file=no --project=$env -m RegressionTestSelectorCLI ci $pkg --default-branch=main --assume=`,
            "GITHUB_ACTIONS" => "true", "GITHUB_EVENT_NAME" => "pull_request", "GITHUB_REF" => "refs/pull/1/merge",
            "GITHUB_JOB" => "t", "GITHUB_OUTPUT" => out, "GITHUB_STEP_SUMMARY" => "")
        p = run(pipeline(ignorestatus(cmd); stdout=log, stderr=log))
        why = [strip(l) for l in eachline(log) if occursin(r"test items? run|selection\.reason", l)]
        println(rpad(name, 20), rpad(step, 10), "exit=", p.exitcode, " ", replace(strip(read(out, String)), '\n' => ' '), "  ", join(why, " "))
    end
    ci("record")
    write(src, "module $name\nexport use\n$source$added\nend\n")
    ci("select")
    rm(joinpath(pkg, ".rts"); recursive=true, force=true)
    ci("truth")
end
println("logs: ", root)
