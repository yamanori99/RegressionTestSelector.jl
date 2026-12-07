# Stage 4 result (2026-12-07)

Branch `julia-1.14` (4 commits on upstream `87f3895`), draft PR #1 inside the fork (`julia-1.14` -> `main`). Nothing was created upstream. The fork's `main` was fast-forwarded from `211d655` to `87f3895` (approved).

| Commit | Change | Checked by |
| --- | --- | --- |
| `5ff29f8` | `.github/actions/julia`: input `version` (default 1.15; 1.14 pinned `ae67d51790`) | CI only (and the URLs: HTTP 200 for both platforms and versions) |
| `aafdafe` | `CI.yml`: `julia` axis (1.14, 1.15), comment updated | CI only |
| `089a258` | both `Project.toml`: `julia = "1.14 - 1.15"` | local nightly 1120/1120 |
| `b7859bf` | `action.yml` description | local nightly 1120/1120; 1.14 1120/1120 |

README not committed: `notes/readme-draft.md`.

## CI on the draft PR (run 47751297265)

| | attempt 1 (no recording yet) | attempt 2 (rerun) |
| --- | --- | --- |
| ubuntu 1.14 | success; all items run and recorded | success; scope `some`, 52 of 147 items run |
| ubuntu 1.15 | success; same | success; same |
| macos 1.14 | success; same | success; same |
| macos 1.15 | success; same | success; same |

Julia in the jobs: 1.14.0-beta2 `ae67d51790a`, 1.15.0-DEV.1108 `71b65b3a0ae`. In attempt 2 all four jobs report `52 of 147 test items run`, `scope = "some"`, `selection.reason = ""`, so a recording was restored and a selection was made on both versions and both systems. Not examined: which items the 52 are, and why the change selects that many (the PR changes the compat of the packages, which items may read).

## E2E on 1.14 (run 47754810464, branch `e2e-1.14`, once, by hand)

Success, all steps: Julia 1.14.0-beta2 `ae67d51790a`; recorded, then `skipped/false/true` with nothing changed, then `selected/false/true` after a method change. The branch holds one `[fork-only]` commit that gives the Julia action `version: "1.14"`; it is never offered upstream. The E2E of the PR (1.15) also passed.
