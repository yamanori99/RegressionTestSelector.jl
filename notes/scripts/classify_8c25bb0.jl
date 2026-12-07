# Corrects the classes of classify_551877d.jl for the 1.13 run of 8c25bb0, where a changed macro runs every
# test item: selection.jl:123,124 now run more than expected, and selection.jl:88 and load.jl:117 compare the
# text of a reason. Usage: julia classify_8c25bb0.jl CLASSIFIED.tsv
rows = [split(l, '\t') for l in eachline(ARGS[1])]
for r in rows
    r[3] in ("selection.jl:123", "selection.jl:124") && (r[1] = "OVER")
    r[3] in ("selection.jl:88", "load.jl:117") && (r[1] = "UNRELATED")
end
write(ARGS[1], join((join(r, '\t') for r in rows), '\n') * "\n")
for c in ("OVER", "UNDER", "CRASH", "NAMES", "UNRELATED")
    println(c, " ", count(r -> r[1] == c, rows), " (error ", count(r -> r[1] == c && r[2] == "ERROR", rows), ")")
end
