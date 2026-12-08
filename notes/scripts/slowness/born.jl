# Files under compiled/ whose birth time (written anew, not only touched) falls inside the second run of each version.
using Dates
t(s) = Dates.datetime2unix(DateTime(s, "yyyymmddHHMMSS") - (now() - now(UTC)))
for (v, from, to) in (("1.13", t("20261208120217"), t("20261208122507")), ("1.14", t("20261208123342"), t("20261208123342") + 320))
    born = Dict{String,Int}(); touched = Dict{String,Int}()
    for (root, _, files) in walkdir(joinpath(homedir(), ".julia", "compiled", "v$v")), f in files
        endswith(f, ".ji") || continue
        p = joinpath(root, f)
        b, m = parse.(Float64, split(readchomp(`/usr/bin/stat -f "%B %m" $p`)))
        k = basename(root)
        from - 2 <= b <= to + 2 && (born[k] = get(born, k, 0) + 1)
        from - 2 <= m <= to + 2 && !(from - 2 <= b) && (touched[k] = get(touched, k, 0) + 1)
    end
    show_(d) = join(("$k=$n" for (k, n) in sort!(collect(d))), ' ')
    println(v, " written in run 2: ", sum(values(born); init=0), "  ", show_(born))
    println(v, " only touched:     ", sum(values(touched); init=0), "  ", show_(touched))
end
