# Classes of the 1.13 run of 551877d (with 1.13-spike-load-fix.patch), decided after reading each failing
# assertion against the test sources; and what became of the rows that were CRASH in the first run.
# Usage: julia classify_551877d.jl NEW_ROWS.tsv OUT.tsv OLD_CLASSIFIED.tsv
function classify(file, line)
    (file == "selection.jl" && line in (123, 124)) && return "UNDER"   # a changed macro runs no test item
    (file == "load.jl" && line in (116, 117)) && return "UNDER"        # scope "none" where "all" is expected
    file == "definitions.jl" && return "NAMES"
    file == "texts.jl" && return "UNRELATED"                           # the test itself uses 1.14 names
    (file == "flows.jl" && line == 201) && return "UNRELATED"          # a flow (written to flows.tsv) is missed
    file in ("sources.jl", "selection.jl", "regressions.jl", "unfollowed.jl") && return "OVER"
    return "UNCLASSIFIED"
end

rows = [split(l, '\t') for l in eachline(ARGS[1])]
counts = Dict{Tuple{String,String},Int}()
new = Dict{Tuple{String,String},String}()   # (file:line, item) -> class
open(ARGS[2], "w") do io
    for r in rows
        file, line = split(r[2], ':')
        class = classify(file, parse(Int, line))
        counts[(class, r[1])] = get(counts, (class, r[1]), 0) + 1
        new[(r[2], r[3])] = class
        println(io, join([class, r[1], r[2], r[3]], '\t'))
    end
end
foreach(p -> println(p), sort(collect(counts)))

old = [split(l, '\t') for l in eachline(ARGS[3])]
became = Dict{String,Int}()
for r in old
    r[1] == "CRASH" || continue
    class = get(new, (r[3], r[4]), "no failure")
    became[class] = get(became, class, 0) + 1
end
println("old CRASH rows now: ", sort(collect(became)))
