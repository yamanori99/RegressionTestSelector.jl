# Time of each test item in the summary tables of two Pkg.test logs, the ratio B/A, and whether the item has a
# line of a class in the list of expected failures. Standard library only.
# Usage: julia compare_times.jl LOG_A LOG_B EXPECTED.tsv
using Statistics
function times(log)
    out = Dict{String,Float64}(); inside = false
    for line in eachline(log)
        startswith(line, "Test Summary:") && (inside = true; continue)
        inside || continue
        m = match(r"^( *)(\S.*?)\s*\|(.*)$", line)
        m === nothing && break
        length(m[1]) == 2 || continue                      # test items only, not the outermost or nested sets
        t = match(r"(?:(\d+)m)?(\d+\.\d+)s\s*$", m[3])
        t === nothing && continue
        out[m[2]] = 60 * parse(Int, something(t[1], "0")) + parse(Float64, t[2])
    end
    return out
end
a, b = times(ARGS[1]), times(ARGS[2])
class = Dict{String,Set{String}}()
for l in eachline(ARGS[3])
    (startswith(l, '#') || startswith(l, "total\t")) && continue
    f = split(l, '\t')
    push!(get!(class, f[4], Set{String}()), f[1])
end
tags(k) = join(sort!(collect(get(class, k, Set{String}()))), '+')
items = sort!(collect(intersect(keys(a), keys(b))))
over = filter(k -> "OVER" in get(class, k, Set{String}()), items)
println("items in both: ", length(items), "  only A: ", length(setdiff(keys(a), keys(b))), "  only B: ", length(setdiff(keys(b), keys(a))))
println("sum A=", round(sum(a[k] for k in items); digits=1), " B=", round(sum(b[k] for k in items); digits=1))
big = filter(k -> a[k] >= 1, items)
for (label, set) in (("OVER", filter(in(over), big)), ("not OVER", filter(!in(over), big)))
    sa, sb = sum(a[k] for k in set), sum(b[k] for k in set)
    println(label, " (A>=1s): n=", length(set), " A=", round(sa; digits=1), " B=", round(sb; digits=1), " ratio of sums=", round(sb / sa; digits=2), " median ratio=", round(median([b[k] / a[k] for k in set]); digits=2))
end
extra = sum(b[k] - a[k] for k in items)
println("extra seconds: all=", round(extra; digits=1), " in OVER items=", round(sum(b[k] - a[k] for k in over); digits=1), " (n=", length(over), ")")
row(k) = println(rpad(round(b[k] / a[k]; digits=2), 6), rpad(a[k], 8), rpad(b[k], 8), rpad(tags(k), 16), k)
println("\ntop ratios (A>=1s): ratio A B classes item")
foreach(row, first(sort(big; by=k -> -b[k] / a[k]), 15))
println("\ntop extra seconds: ratio A B classes item")
foreach(row, first(sort(items; by=k -> a[k] - b[k]), 10))
