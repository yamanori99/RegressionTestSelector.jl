# The number of assertions of each test item (and nested test set) in the summary tables of two Pkg.test logs,
# and where they differ. Standard library only. Usage: julia compare_counts.jl LOG_A LOG_B
function totals(log)
    out = Dict{String,Int}()
    inside = false
    path = Tuple{Int,String}[]
    for line in eachline(log)
        startswith(line, "Test Summary:") && (inside = true; continue)
        inside || continue
        m = match(r"^( *)(\S.*?)\s*\|(.*)$", line)
        m === nothing && break
        depth, name = length(m[1]), String(m[2])
        numbers = [parse(Int, t) for t in split(m[3]) if occursin(r"^\d+$", t)]
        while !isempty(path) && path[end][1] >= depth
            pop!(path)
        end
        push!(path, (depth, name))
        key = join(last.(path)[2:end], " / ")
        out[key] = get(out, key, 0) + (isempty(numbers) ? 0 : numbers[end])
    end
    return out
end
a, b = totals(ARGS[1]), totals(ARGS[2])
println("total: ", get(a, "", 0), " -> ", get(b, "", 0), "   rows: ", length(a), " -> ", length(b))
for k in sort!(collect(union(keys(a), keys(b))))
    get(a, k, -1) == get(b, k, -1) || println(get(a, k, "absent"), " -> ", get(b, k, "absent"), "  ", k)
end
