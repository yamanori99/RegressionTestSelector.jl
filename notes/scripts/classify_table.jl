# SPIKE: classify the rows of stub-failures-1.13.tsv (made by classify_failures.jl) by what they mean for selection.
# The rules were written after reading every distinct failure (see notes/1.13-spike.md); a row that no rule covers is "UNCLASSIFIED".
#   OVER       a selection (or a classification of code) that runs more than the test expects: safe
#   UNDER      a selection that runs less than the test expects: unsafe (none was found)
#   CRASH      the record or the analysis stops with an exception: no recording or selection is made, the job fails loudly
#   NAMES      the names a test item uses were not found (the stub of JuliaLowering): the effect is not shown by these tests
#   UNRELATED  the text of an explanation or a reason, or a test that uses a 1.14 name itself
rows = [split(l, '\t') for l in eachline(ARGS[1])]
function classify(kind, where, item, msg, expr, evald)
    file, line = split(where, ':')
    line = parse(Int, line)
    occursin("define_method", msg) && return "CRASH", "UndefVarError Core.define_method (lowered.jl:143)"
    file == "texts.jl" && return "UNRELATED", "the test itself uses Base.SyntaxContext / Core.TypeEgal"
    endswith(expr, ".ok") && return "CRASH", "the record run failed (Core.define_method), so there is no recording"
    msg == "Got exception outside of a @test" && file in ("load.jl", "unfollowed.jl", "flows.jl", "sources.jl") && return "CRASH", "no recording: the record run failed"
    msg == "the selection failed:" && return "CRASH", "no recording: the record run failed"
    file == "unfollowed.jl" && line == 136 && return "CRASH", "no recording: the record run failed"
    file == "regressions.jl" && line == 220 && return "CRASH", "no plan: the record run failed"
    file == "flows.jl" && line in (201, 211) && return "CRASH", "follows a failed record run"
    file == "definitions.jl" && return "NAMES", "names of a test item (stub JuliaLowering); a query for the whole table is added or refs are missing"
    file == "sources.jl" && line in (32, 45, 78, 91, 92, 112) && return "OVER", "a statement is classified as other code (OTHER_KIND) where a method is expected: a change of it runs every test item"
    file == "sources.jl" && line == 272 && return "OVER", "more names than expected are recorded for a statement"
    file == "selection.jl" && line in (258, 259, 260, 261, 263, 265) && return "OVER", "runs more test items than expected (e.g. [circle, perimeter, square] for [square])"
    file == "selection.jl" && line in (202, 203, 205, 272, 273, 276, 277) && return "UNRELATED", "the text of the explanation (reasons read 'a definition that is not a method')"
    file == "shuffle.jl" && return "OVER", "runs 6 of 6 where 3 are expected"
    file == "regressions.jl" && line in (118, 121, 122) && return "OVER", "runs more than expected; reason: 'its code could not be read' (the fallback)"
    file == "load.jl" && line in (101, 102, 162) && return "OVER", "scope all or more test items than expected"
    file == "load.jl" && line in (117, 129, 159) && return "UNRELATED", "the text of the reason differs; the scope is all either way"
    file == "unfollowed.jl" && line in (51, 66, 69, 81, 205, 206, 207, 228, 240, 242) && return "OVER", "runs [other, uses] where [uses] or [] is expected"
    file == "unfollowed.jl" && line in (52, 67) && return "UNRELATED", "the text of the reason"
    file == "job.jl" && return "OVER", "3 of 3 test items run where 1 is expected"
    return "UNCLASSIFIED", ""
end
counts = Dict{String,Int}()
byitem = Dict{Tuple{String,String},Int}()
open(ARGS[2], "w") do io
    for r in rows
        kind, where, item, _frame, msg, expr, evald = (r..., ntuple(_ -> "", 7 - length(r))...)
        cls, why = classify(kind, where, item, msg, expr, evald)
        counts[cls] = get(counts, cls, 0) + 1
        byitem[(cls, item)] = get(byitem, (cls, item), 0) + 1
        println(io, join([cls, kind, where, item, why], '\t'))
    end
end
println("total rows: ", length(rows))
for (c, n) in sort(collect(counts); by=last, rev=true)
    println(rpad(c, 14), n)
end
println("\nrows by class and test item:")
for ((c, item), n) in sort(collect(byitem); by=x -> (x[1][1], -x[2]))
    println(rpad(c, 13), lpad(n, 3), "  ", item)
end
