# SPIKE: the failures and errors of a Pkg.test log, one row per failure: test item, test file:line, kind, the first
# frame inside src/, and the message or the evaluated expression.  Usage: julia classify_failures.jl LOG [OUT.tsv]
log = read(ARGS[1], String)
lines = split(log, '\n')
header = r"^(.+): (Test Failed|Error During Test) at (\S+?)([^/]+\.jl):(\d+)$"
starts = [i for i in eachindex(lines) if occursin(header, lines[i])]
rows = NamedTuple[]
for (n, i) in enumerate(starts)
    stop = n < length(starts) ? starts[n + 1] - 1 : length(lines)
    block = lines[i:stop]
    m = match(header, lines[i])
    item, kind, file, line = m.captures[1], m.captures[2] == "Test Failed" ? "FAIL" : "ERROR", m.captures[4], m.captures[5]
    expr = ""; evald = ""; msg = ""; frame = ""
    for (k, l) in enumerate(block)
        startswith(strip(l), "Expression:") && (expr = strip(replace(l, "Expression:" => "")))
        startswith(strip(l), "Evaluated:") && (evald = strip(replace(l, "Evaluated:" => "")))
        if kind == "ERROR" && isempty(msg) && k > 1 && !startswith(strip(l), "Test threw") && !startswith(strip(l), "Expression:") && !isempty(strip(l))
            msg = strip(l)
        end
        if isempty(frame) && occursin(r"@ RegressionTestSelector\s+\S*/src/", l)
            frame = replace(strip(l), r"^@ RegressionTestSelector\s+\S*/src/" => "src/")
        end
    end
    push!(rows, (; item, kind, file, line, expr, evald, msg, frame))
end
out = length(ARGS) >= 2 ? open(ARGS[2], "w") : stdout
clean(s) = replace(first(string(s), 230), '\t' => ' ')
for r in rows
    println(out, join([r.kind, r.file * ":" * r.line, r.item, r.frame, clean(r.msg), clean(r.expr), clean(r.evald)], '\t'))
end
length(ARGS) >= 2 && close(out)
println(stderr, length(rows), " rows (", count(r -> r.kind == "FAIL", rows), " fail, ", count(r -> r.kind == "ERROR", rows), " error)")
