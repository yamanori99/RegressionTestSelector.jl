# Aggregate the artifacts of the stage 3 replay (see notes/stage3-plan.md). Standard library only.
#
#   julia aggregate.jl <directory of the downloaded artifacts> [<repository for `git log`>]
#
# The directory holds `stage3-step<N>-julia<V>/` (what `gh run download` writes). Prints Markdown.
include(joinpath(@__DIR__, "compare.jl"))

function read_result(dir)
    r = Dict{String,String}()
    isfile(joinpath(dir, "result.tsv")) || return r
    for line in eachline(joinpath(dir, "result.tsv"))
        k, _, v = partition(line)
        r[k] = v
    end
    return r
end
partition(line) = (i = findfirst('\t', line); i === nothing ? (line, "", "") : (line[1:prevind(line, i)], "\t", line[nextind(line, i):end]))

function subject(repo, sha)
    try
        return readchomp(`git -C $repo log -1 --format=%s $sha`)
    catch
        return "?"
    end
end

short(s) = length(s) > 7 ? s[1:7] : s

# "recording of version N, not M" if the plan log shows that the recording was refused for its format; else nothing.
function refused(log)
    isfile(log) || return nothing
    m = match(r"is a recording of version (\d+), not (\d+)", read(log, String))
    return m === nothing ? nothing : "version $(m.captures[1]) → $(m.captures[2])"
end

function main(dir, repo)
    versions = ("1.14", "1.15")
    steps = sort!(unique(parse(Int, m.captures[1]) for n in readdir(dir) for m in [match(r"^stage3-step(\d+)-julia", n)] if m !== nothing))
    rows = []
    for s in steps
        res = Dict(v => read_result(joinpath(dir, "stage3-step$s-julia$v")) for v in versions)
        rep(v, p="A") = joinpath(dir, "stage3-step$s-julia$v", "plan$p.report.tsv")
        cmp = isfile(rep("1.14")) && isfile(rep("1.15")) ? compare_reports(rep("1.14"), rep("1.15")) : (; status=:MISSING)
        push!(rows, (; s, res, cmp, commit=get(res["1.14"], "child", get(res["1.15"], "child", "-"))))
    end

    println("## Steps\n")
    println("| Step | Commit | Subject | scope 1.14 | scope 1.15 | ran 1.14 | ran 1.15 | items | same set | A = B (1.14 / 1.15) | full record 1.14 | full record 1.15 |")
    println("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
    nall = npartial = nmixed = nother = nrefused = 0
    equal = different = incomparable = 0
    for r in rows
        c = r.cmp
        rec(v) = (x = r.res[v]; get(x, "record_exit", "-") == "0" ? "pass " * replace(get(x, "record_summary", "-"), r"^RegressionTestSelector \| " => "") : "exit " * get(x, "record_exit", "?") * " " * get(x, "record_summary", "-"))
        ab(v) = startswith(get(r.res[v], "plan_AB", "-"), "EQUAL") ? "yes" : "NO"
        if c.status === :MISSING
            # The recording of the parent is of an older format (TRACE_VERSION): `select_items` refuses it, and the
            # command line of a job records again, i.e. runs everything. Same message on both versions or not?
            msgs = Dict(v => refused(joinpath(dir, "stage3-step$(r.s)-julia$v", "planA.log")) for v in versions)
            if all(!isnothing, values(msgs)) && msgs["1.14"] == msgs["1.15"]
                println("| $(r.s) | $(short(r.commit)) | $(subject(repo, r.commit)) | refused | refused | - | - | - | **format change**: \"$(msgs["1.14"])\" on both | refused / refused | $(rec("1.14")) | $(rec("1.15")) |")
                nrefused += 1
            else
                println("| $(r.s) | $(short(r.commit)) | $(subject(repo, r.commit)) | - | - | - | - | - | MISSING | - | $(rec("1.14")) | $(rec("1.15")) |")
                nother += 1
            end
            continue
        end
        if c.status === :NOT_COMPARABLE
            println("| $(r.s) | $(short(r.commit)) | $(subject(repo, r.commit)) | $(c.scope_a) | $(c.scope_b) | - | - | $(c.items_a) / $(c.items_b) | NOT_COMPARABLE | $(ab("1.14")) / $(ab("1.15")) | $(rec("1.14")) | $(rec("1.15")) |")
            incomparable += 1
            continue
        end
        all_a = c.ran_a == c.items_a; all_b = c.ran_b == c.items_a    # the same items on both sides, or the step is not comparable
        all_a && all_b ? (nall += 1) : (!all_a && !all_b) ? (npartial += 1) : (nmixed += 1)
        c.status === :EQUAL ? (equal += 1) : (different += 1)
        println("| $(r.s) | $(short(r.commit)) | $(subject(repo, r.commit)) | $(c.scope_a) | $(c.scope_b) | $(c.ran_a) | $(c.ran_b) | $(c.items_a) | ",
                c.status === :EQUAL ? "yes" : "**NO** (only 1.14: $(c.only_run_a); only 1.15: $(c.only_run_b))", " | $(ab("1.14")) / $(ab("1.15")) | $(rec("1.14")) | $(rec("1.15")) |")
    end

    println("\n## Counts\n")
    println("- Steps: ", length(rows), " (same set of test items selected: ", equal, "; different: ", different, "; not comparable: ", incomparable, "; recording of an older format refused, the same on both: ", nrefused, "; missing: ", nother, ")")
    println("- Both versions select every test item (trivially equal): ", nall)
    println("- Both versions select only some test items (**meaningful steps**): ", npartial)
    println("- One version selects every item and the other only some: ", nmixed)

    println("\n## Controls\n")
    bad = String[]
    for r in rows, v in versions
        x = r.res[v]
        get(x, "julia", "") == get(x, "trace_julia", "?") || push!(bad, "step $(r.s) julia $v: trace_julia $(get(x, "trace_julia", "?")) is not the Julia of the job ($(get(x, "julia", "?")))")
        # A step whose recording was refused for its format has no report to compare (plan A = plan B does not apply).
        refused(joinpath(dir, "stage3-step$(r.s)-julia$v", "planA.log")) === nothing &&
            !startswith(get(x, "plan_AB", ""), "EQUAL") && push!(bad, "step $(r.s) julia $v: plan A vs B: $(get(x, "plan_AB", "missing"))")
        st = joinpath(dir, "stage3-step$(r.s)-julia$v", "selftest.log")
        (isfile(st) && !occursin("UNEXPECTED", read(st, String))) || push!(bad, "step $(r.s) julia $v: selftest missing or unexpected")
    end
    println(isempty(bad) ? "All controls as expected in every job: plan A = plan B (where a report exists), the recording names the Julia of its job, selftest as expected." : join("- " .* bad, '\n'))
    println("\n## Full records\n")
    for v in versions
        ok = [r.s for r in rows if get(r.res[v], "record_exit", "-") == "0"]
        notok = [r.s for r in rows if get(r.res[v], "record_exit", "-") != "0"]
        println("- Julia ", v, ": passed at ", length(ok), " of ", length(rows), " parents", isempty(notok) ? "" : "; did not pass at steps " * join(notok, ", "))
    end
    return 0
end

length(ARGS) >= 1 || (println(stderr, "usage: julia aggregate.jl <artifact dir> [<repo>]"); exit(2))
exit(main(ARGS[1], get(ARGS, 2, ".")))
