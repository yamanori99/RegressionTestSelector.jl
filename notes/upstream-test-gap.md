# Upstream test coverage of `decode_edges!` (direct-callee edges)

## 現在の結論

- `decode_edges!` の直接呼び出しの分岐を壊しても、選択そのもののテストは通る (根拠: Finding、The 13 failures)。それで誤った選択が起きるかは**示せていない** (根拠: The scenario that did not produce a wrong selection)。
- 調査は終了。上流への報告は人が決める。
- **未確認:** ほかの分岐の変異、テストが漏れる例の探索 (根拠: Not done)。


Status: investigation closed. Independent of the 1.14 work. Whether to report it upstream is for the human to decide. Nothing was reported.

## Finding

At upstream `87f3895`, if `decode_edges!` (`src/core/edges.jl`) ignores the direct-callee items (`Core.CodeInstance` / `Core.MethodInstance` / `Method`), 13 assertions fail, in 5 test items. The test items that check which test items a change selects ("a change of each kind runs the test items that it can affect", "the example package Shapes") still pass. The same 13 failures occur on 1.14.0-beta2 and on nightly 1.15.0-DEV.1083, so this has nothing to do with 1.14.

What this shows and does not show:

- The direct-callee branch is checked by the tests of recordings, explanations and some special queries (below).
- The selection tests do not fail without it. One scenario written to depend on that branch (below) selected the same test item with and without it, so no wrong selection was produced.
- It is therefore **not established** that the missing edges cause a wrong selection. It may be that another path reaches the same methods, or that the tests lack the right scenario. This was not investigated further.

## Reproduce

Needs only a checkout of upstream `main` (`87f3895`) and Julia 1.15 nightly (or 1.14 with `[compat] julia` relaxed).

```sh
# 1. a throwaway copy, so that the checkout stays clean
mkdir /tmp/rts-edges && git archive 87f3895 | tar -x -C /tmp/rts-edges
cd /tmp/rts-edges

# 2. the mutation: line 86 of src/core/edges.jl, in decode_edges!, the branch
#    `elseif e isa Core.CodeInstance || e isa Core.MethodInstance || e isa Method`
sed -i '86s/^            edge_target!(g, from, e)$/            nothing/' src/core/edges.jl
git diff --no-index <(git show 87f3895:src/core/edges.jl) src/core/edges.jl   # one changed line

# 3. the full suite (about 8 minutes)
julia +nightly --project -e 'using Pkg; Pkg.test()'
```

(On macOS `sed -i ''`.) Expected: `1107 pass, 13 fail, 1120 total`.

Logs of the runs made here: `notes/logs/nightly-*-edge-mutation-full.log` (nightly, `87f3895`), `notes/negctl-edges-1.14.log` (1.14, `211d655`, where the line was 83: 1103 pass, 13 fail, 1116 total).

## The 13 failures

| Test item | Failed |
| --- | --- |
| a recording finds and writes the flows between the test items | 1 |
| a recording keeps how the edges reached each method, and an explanation draws it | 7 |
| a test of the ambiguities of the package runs when a method is added | 1 |
| a test item that lists the names of the package through other code runs when an export changes | 2 |
| printing a type asks whether its name is visible, which an export of another name does not change | 2 |

Still passing without the branch: "a change of each kind runs the test items that it can affect" and "the example package Shapes" (both in `test/selection.jl`).

## Why direct-callee edges are the main kind

`scripts/edges_probe.jl` prints the item types of `CodeInstance.edges` for three small functions (same on 1.14 and nightly):

```
f (calls g and h, both concretely typed):  CodeInstance, CodeInstance, CodeInstance
k (calls h with an untyped argument):      CodeInstance
m (invoke(g, Tuple{Int}, x)):              DataType, CodeInstance
```

So most edges of ordinary compiled code are of this kind. The branch is not a corner case.

## The scenario that did not produce a wrong selection

`scripts/gap.jl`: copy the `Shapes` fixture, add `side(s::Square) = s.a` and make `perimeter(s::Square) = 4 * side(s)`, record, then edit the body of `side`. No test item names `side`; the item "perimeter" calls `perimeter`, which calls `side` with concrete types. Expected selection: `["perimeter"]`. With the mutation (nightly, `87f3895`): `["perimeter"]` as well (2 of 2 assertions passed in both the plain and the mutated copy; logs `notes/logs/nightly-*-gap-plain.log`, `…-gap-mutated.log`).

## Not done

- No other branch of `decode_edges!` (`Int` matches, `Type` + `invoke`, `Binding`, `PossiblyAmbiguous`) was mutated.
- No scenario in which the dropped edges lead to a skipped test item was found, and none was searched for beyond the one above.

## The same finding as first written (moved from `1.14-survey.md`, "Negative controls on 1.14")

Gap found: with the direct-callee edges dropped, "a change of each kind runs the test items that it can affect" and "the example package Shapes" still **pass**. These core selection tests do not depend on that branch of `decode_edges!` alone. Its loss is caught only by the recording/explanation tests and the special-query tests above. Presumably another path, such as the names an item's code uses or the matches of `Int` edges, reaches the same methods in those fixtures, but this was not investigated. No other branch of `decode_edges!` (`Int` matches, `Type`+`invoke`, `Binding`, `PossiblyAmbiguous`) was mutated, so whether the tests check those is unverified.
