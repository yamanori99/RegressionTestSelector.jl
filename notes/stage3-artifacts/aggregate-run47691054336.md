## Steps

| Step | Commit | Subject | scope 1.14 | scope 1.15 | ran 1.14 | ran 1.15 | items | same set | A = B (1.14 / 1.15) | full record 1.14 | full record 1.15 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | a635d8a | List only the extensions in extension_names | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1082 1082 13m30.0s | pass 1082 1082 13m24.4s |
| 2 | 363d169 | Keep locations as files and lines | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1082 1082 14m04.2s | pass 1082 1082 13m07.0s |
| 3 | 43f9885 | Keep callees in explanations as code | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1083 1083 10m10.2s | pass 1083 1083 13m14.6s |
| 4 | 58d3a7f | Find test item modules in a registry | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1083 1083 13m26.3s | pass 1083 1083 13m58.7s |
| 5 | 6715730 | Name modules in their header definitions | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1084 1084 10m29.1s | pass 1084 1084 13m32.4s |
| 6 | 0a16b76 | Compare other definitions by file and code | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1085 1085 10m32.3s | pass 1085 1085 10m03.8s |
| 7 | 5a595da | Keep changed types as definitions | all | all | 144 | 144 | 144 | yes | yes / yes | pass 1085 1085 14m12.9s | pass 1085 1085 11m32.7s |
| 8 | 284028b | Keep qualified names as module paths | refused | refused | - | - | - | **format change**: "version 12 → 13" on both | refused / refused | pass 1085 1085 10m33.1s | pass 1085 1085 10m25.9s |
| 9 | a7e7c1d | tweak README | some | some | 51 | 51 | 144 | yes | yes / yes | pass 1097 1097 15m24.6s | pass 1097 1097 10m39.4s |
| 10 | a46b451 | Read exports from bindings | refused | refused | - | - | - | **format change**: "version 13 → 14" on both | refused / refused | pass 1097 1097 12m57.0s | pass 1097 1097 14m52.8s |
| 11 | 211d655 | Move files and io out of core | all | all | 145 | 145 | 145 | yes | yes / yes | pass 1116 1116 12m40.9s | pass 1116 1116 12m48.2s |
| 12 | 3c28018 | Split large source files | all | all | 145 | 145 | 145 | yes | yes / yes | pass 1116 1116 16m03.9s | pass 1116 1116 13m56.4s |
| 13 | 33f901d | Rethrow interrupts in catch blocks | all | all | 145 | 145 | 145 | yes | yes / yes | pass 1116 1116 10m48.4s | pass 1116 1116 15m35.1s |
| 14 | 706103f | Read project files in one place | all | all | 146 | 146 | 146 | yes | yes / yes | pass 1116 1116 10m39.1s | pass 1116 1116 15m32.3s |
| 15 | fff6857 | Name constants in one place | all | all | 146 | 146 | 146 | yes | yes / yes | pass 1119 1119 16m10.3s | pass 1119 1119 15m23.4s |
| 16 | 4554165 | Rename and share helpers | all | all | 146 | 146 | 146 | yes | yes / yes | pass 1119 1119 12m52.7s | pass 1119 1119 12m20.4s |
| 17 | 0c5e2c3 | Tidy handler records | refused | refused | - | - | - | **format change**: "version 14 → 15" on both | refused / refused | pass 1119 1119 16m37.1s | pass 1119 1119 13m22.0s |
| 18 | c4ed240 | Simplify Dispatch change | all | all | 147 | 147 | 147 | yes | yes / yes | pass 1120 1120 16m23.0s | pass 1120 1120 19m42.4s |
| 19 | 52975e1 | Split Recorder and runner | all | all | 147 | 147 | 147 | yes | yes / yes | pass 1120 1120 15m44.5s | pass 1120 1120 15m29.3s |
| 20 | 87f3895 | Simplify graph traversals | all | all | 147 | 147 | 147 | yes | yes / yes | pass 1120 1120 14m37.7s | pass 1120 1120 10m53.1s |

## Counts

- Steps: 20 (same set of test items selected: 17; different: 0; not comparable: 0; recording of an older format refused, the same on both: 3; missing: 0)
- Both versions select every test item (trivially equal): 16
- Both versions select only some test items (**meaningful steps**): 1
- One version selects every item and the other only some: 0

## Controls

All controls as expected in every job: plan A = plan B (where a report exists), the recording names the Julia of its job, selftest as expected.

## Full records

- Julia 1.14: passed at 20 of 20 parents
- Julia 1.15: passed at 20 of 20 parents
