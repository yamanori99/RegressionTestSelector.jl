# Control 2 of stage 3: the comparison can fail. Four synthetic reports against compare.jl.
# Standard library only. Exit status 0 when all four behave as expected.
include(joinpath(@__DIR__, "compare.jl"))

function selftest()
    dir = mktempdir()
    base = "scope\tall\tno recording\t0.5\nitem\ta\trun\tx\nitem\tb\tskip\ty\nitem\tc\trun\tz\n"
    write(joinpath(dir, "a.tsv"), base)
    write(joinpath(dir, "b.tsv"), replace(base, "item\tb\tskip" => "item\tb\trun"))   # one decision changed
    write(joinpath(dir, "c.tsv"), replace(base, "0.5" => "9.9"))                       # only the seconds
    write(joinpath(dir, "d.tsv"), join(split(base, '\n')[1:3], '\n') * "\n")           # one item missing
    ok = true
    for (file, status) in (("a.tsv", :EQUAL), ("c.tsv", :EQUAL), ("b.tsv", :DIFFERENT), ("d.tsv", :NOT_COMPARABLE))
        r = compare_reports(joinpath(dir, "a.tsv"), joinpath(dir, file))
        good = r.status === status && exit_code(r.status) == exit_code(status)
        println("a vs ", file, ": ", describe(r), "  (expected ", status, ")", good ? "" : "  UNEXPECTED")
        ok &= good
    end
    return ok
end

exit(selftest() ? 0 : 1)
