# Run the whole test suite on Julia 1.13 and require its failures to be exactly
# those of expected-failures-1.13.tsv, with the same values, and its totals to be
# those of that file: a new failure, a failure that is gone or whose value
# changed, and an assertion that no longer runs all fail the job (SPIKE, fork only).
# It rewrites the `julia` compat of the projects of this checkout, so run it only
# on a checkout that is thrown away.
# Usage: julia check_1.13.jl [LOG]   (with LOG, only compare that log of Pkg.test)

const ROOT = dirname(dirname(@__DIR__))
const EXPECTED = joinpath(@__DIR__, "expected-failures-1.13.tsv")

function relax_compat()
    for file in ("Project.toml", joinpath("RegressionTestSelectorCLI", "Project.toml"))
        path = joinpath(ROOT, file)
        old = read(path, String)
        new = replace(old, "julia = \"1.14 - 1.15\"" => "julia = \"1.13 - 1.15\"")
        old == new && error("the compat of julia was not found in $file")
        write(path, new)
    end
end

# The output of `Pkg.test`, also printed as it comes.
function run_suite()
    relax_compat()
    code = "using Pkg; Pkg.test()"
    cmd = `$(Base.julia_cmd()) --startup-file=no --color=no --project=$ROOT -e $code`
    output = Pipe()
    process = run(pipeline(ignorestatus(cmd); stdout=output, stderr=output); wait=false)
    close(output.in)
    lines = String[]
    for line in eachline(output)
        println(line)
        flush(stdout)
        push!(lines, line)
    end
    wait(process)
    return lines
end

# What differs between runs and machines is blanked: the directories of absolute
# paths, temporary names, the numbers of generated names, addresses, and the time a test item took.
normalize(text) = replace(text,
    r"(?:~|(?<![\w.])/(?:private|tmp|var|home|Users|opt))/(?:[\w.+@-]+/)*" => "PATH/",
    r"\bjl_\w+" => "jl_X",
    r"#\d+" => "#N",
    r"\b0x[0-9a-f]+" => "0xN",
    r"(?<= passed in )[\d.]+(?= m?s\b)" => "T")

# "kind  file:line  test item  value" of each failure that the log reports, where
# the value is what the log says between that line and the stack trace (the
# expression, what it evaluated to, or the error), on one line.  The candidates
# that a `MethodError` suggests are left out: they differ between systems.
function failures(lines)
    header = r"^(.+): (Test Failed|Error During Test) at \S*?([^/\s]+\.jl:\d+)$"
    found = String[]
    for (i, line) in enumerate(lines)
        m = match(header, line)
        m === nothing && continue
        kind = m[2] == "Test Failed" ? "FAIL" : "ERROR"
        value = String[]
        for next in @view lines[i+1:end]
            (strip(next) in ("Stacktrace:", "Closest candidates are:") || occursin(header, next)) && break
            push!(value, strip(next))
        end
        text = replace(normalize(join(value, "\\n")), '\t' => ' ')
        push!(found, join((kind, m[3], m[1], text), '\t'))
    end
    return found
end

# The counts of the outermost test set, by the columns of the summary; nothing
# when the suite did not get as far as its summary.
function summary_counts(lines)
    i = findfirst(startswith("Test Summary:"), lines)
    (i === nothing || i == length(lines)) && return nothing
    header, row = split(lines[i], '|'; limit=2)[2], split(lines[i + 1], '|'; limit=2)[2]
    counts = Dict{String,Int}()
    start = 1
    for column in eachmatch(r"[A-Za-z]+", header)
        stop = column.offset + ncodeunits(column.match) - 1
        value = tryparse(Int, strip(row[start:min(stop, end)]))
        value === nothing || (counts[column.match] = value)
        start = stop + 1
    end
    return counts
end

# The rows of the file that are not comments: "total  Name  count" for the totals
# of the summary, and "class  kind  file:line  test item  value" for a failure.
expected_rows() = [split(l, '\t'; limit=2) for l in eachline(EXPECTED) if !startswith(l, '#') && !isempty(l)]
expected_failures() = [String(rest) for (class, rest) in expected_rows() if class != "total"]
function expected_totals()
    totals = Dict{String,Int}()
    for (class, rest) in expected_rows()
        class == "total" || continue
        name, count = split(rest, '\t')
        totals[name] = parse(Int, count)
    end
    return totals
end

tally(rows) = foldl((d, r) -> (d[r] = get(d, r, 0) + 1; d), rows; init=Dict{String,Int}())

function main()
    lines = isempty(ARGS) ? run_suite() : readlines(ARGS[1])
    counts = summary_counts(lines)
    if counts === nothing
        println("check_1.13: the test suite printed no summary: it did not run to the end")
        return 1
    end
    found = failures(lines)
    reported = get(counts, "Fail", 0) + get(counts, "Error", 0)
    println("check_1.13: summary ", join(("$k=$v" for (k, v) in sort!(collect(counts))), ' '))
    want, got = tally(expected_failures()), tally(found)
    status = 0
    if reported != length(found)
        println("check_1.13: the summary counts $reported failures and errors, but $(length(found)) were read from the log")
        status = 1
    end
    totals = expected_totals()
    isempty(totals) && error("no totals in $EXPECTED")
    for (name, w) in sort!(collect(totals))
        g = get(counts, name, 0)
        w == g && continue
        println("check_1.13: $name is $g, expected $w")
        status = 1
    end
    for row in sort!(collect(union(keys(want), keys(got))))
        w, g = get(want, row, 0), get(got, row, 0)
        w == g && continue
        println("check_1.13: ", g > w ? "not expected" : "missing", " (expected $w, found $g): ", row)
        status = 1
    end
    status == 0 && println("check_1.13: the totals and the $(length(found)) failures, with their values, are exactly the expected ones")
    return status
end

abspath(PROGRAM_FILE) == @__FILE__() && exit(main())
