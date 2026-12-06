# Compare two report.tsv files of RTS (see notes/stage3-plan.md). Standard library only.
#
#   julia compare.jl A B     prints one line: STATUS, the scopes, how many items ran, and whether the `why` texts agree
#
# The criterion is the set of test items whose decision is `run`; the seconds field of the scope line is
# ignored. Exit status: 0 EQUAL, 1 DIFFERENT, 2 NOT_COMPARABLE (the lists of items differ, or a file is unreadable).

struct Report
    scope::Union{Nothing,Tuple{String,String}}      # scope, reason (the seconds are left out)
    items::Dict{String,Tuple{String,String}}        # name => (run|skip, why)
end

function read_report(path::AbstractString)
    scope = nothing
    items = Dict{String,Tuple{String,String}}()
    for line in eachline(path)
        p = split(line, '\t')
        if p[1] == "scope"
            scope = (String(p[2]), String(p[3]))
        elseif p[1] == "item"
            items[String(p[2])] = (String(p[3]), length(p) > 3 ? String(p[4]) : "")
        end
    end
    return Report(scope, items)
end

"""
    compare_reports(a, b) -> NamedTuple

`status` is `:EQUAL`, `:DIFFERENT` or `:NOT_COMPARABLE`; the other fields describe why.
"""
function compare_reports(a::AbstractString, b::AbstractString)
    ra, rb = try
        read_report(a), read_report(b)
    catch e
        return (; status=:NOT_COMPARABLE, error=sprint(showerror, e))
    end
    scope_a = ra.scope === nothing ? "-" : ra.scope[1]
    scope_b = rb.scope === nothing ? "-" : rb.scope[1]
    if Set(keys(ra.items)) != Set(keys(rb.items))
        return (; status=:NOT_COMPARABLE, scope_a, scope_b, items_a=length(ra.items), items_b=length(rb.items),
                only_a=sort!(collect(setdiff(keys(ra.items), keys(rb.items)))),
                only_b=sort!(collect(setdiff(keys(rb.items), keys(ra.items)))))
    end
    ran(r) = Set(n for (n, (d, _)) in r.items if d == "run")
    run_a, run_b = ran(ra), ran(rb)
    return (; status=run_a == run_b ? :EQUAL : :DIFFERENT, scope_a, scope_b, items_a=length(ra.items),
            ran_a=length(run_a), ran_b=length(run_b), scope_equal=ra.scope == rb.scope,
            why_equal=all(ra.items[n][2] == rb.items[n][2] for n in keys(ra.items)),
            only_run_a=sort!(collect(setdiff(run_a, run_b))), only_run_b=sort!(collect(setdiff(run_b, run_a))))
end

exit_code(status::Symbol) = status === :EQUAL ? 0 : status === :DIFFERENT ? 1 : 2

function describe(r)
    r.status === :NOT_COMPARABLE && !haskey(r, :scope_a) && return "NOT_COMPARABLE $(r.error)"
    r.status === :NOT_COMPARABLE && return "NOT_COMPARABLE scope $(r.scope_a) / $(r.scope_b) items $(r.items_a) / $(r.items_b) only_a=$(r.only_a) only_b=$(r.only_b)"
    return "$(r.status) scope $(r.scope_a) / $(r.scope_b) ran $(r.ran_a) / $(r.ran_b) of $(r.items_a) why_equal $(r.why_equal)" *
           (isempty(r.only_run_a) && isempty(r.only_run_b) ? "" : " only_run_a=$(r.only_run_a) only_run_b=$(r.only_run_b)")
end

function main(args)
    length(args) == 2 || (println(stderr, "usage: julia compare.jl A B"); return 2)
    r = compare_reports(args[1], args[2])
    println(describe(r))
    return exit_code(r.status)
end

if abspath(PROGRAM_FILE) == @__FILE__
    exit(main(ARGS))
end
