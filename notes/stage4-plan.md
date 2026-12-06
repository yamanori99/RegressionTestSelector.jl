# Stage 4 plan: what has to change to support 1.14

Nothing below is changed yet. Read at upstream `87f3895` (`julia-1.14` = `main` + nothing). Stage 4 per AGENTS.md: set `julia = "1.14 - 1.15"`, add 1.14 to the CI matrix, CI green on the fork.

## Must change

| # | File | Now | Needed |
| --- | --- | --- | --- |
| 1 | `Project.toml:12` | `julia = "1.15"` | `julia = "1.14 - 1.15"` (AGENTS.md). The experiments used `"1.14, 1.15"`, which Pkg accepted for `1.14.0-beta2` and `1.15.0-DEV` |
| 2 | `RegressionTestSelectorCLI/Project.toml:15` | `julia = "1.15"` | Same value as #1. The CLI is a separate package whose `[sources]` points at `..`, so the root and CLI compat have to agree |
| 3 | `action.yml:8-9` (the `description:`) | "Julia 1.15 must be set up before (julia-actions/setup-julia, version nightly)." | Say that 1.14 or 1.15 must be set up before, and how (see #7) |
| 4 | `README.md:16-17` (Requirements) | "Julia 1.15 (for now, the nightly build). This is just for my own fun. I think supporting 1.14 should not be difficult, and PRs for it are welcome." | Julia 1.14 or 1.15; drop the "PRs are welcome" sentence once 1.14 works. The wording is the author's, so this is a text for the upstream PR to settle |
| 5 | `.github/workflows/CI.yml` | Matrix: `os: [ubuntu-latest, macos-latest]`; header comment: "on the Julia that it supports (1.15, a nightly build pinned by .github/actions/julia)" | Add a `julia` axis (`1.14`, `1.15`) to the matrix, pass it to the Julia setup step, and update the comment |
| 6 | `.github/workflows/e2e.yml` | One job, `ubuntu-latest`, `uses: ./.github/actions/julia` (1.15 only) | Decide whether E2E also runs on 1.14. It tests the action's record/restore/select cycle, which depends on the Julia build (the cache key has `VERSION` and `commit_short`), so one run per version is the safer reading. Not required by AGENTS.md: ask |
| 7 | `.github/actions/julia/action.yml` | Downloads a nightly build of **1.15** by commit (`julialangnightlies-s3…/1.15/julia-$COMMIT-…`, default `71b65b3a0a`, 1.15.0-DEV.1108); description says "Julia 1.15 … a nightly build" | Needs a way to get 1.14. 1.14 is a release branch (1.14.0-beta2 locally), so its builds are not at the nightly URL for `1.15`. Options: a `version` input that switches between the pinned 1.15 nightly and a pinned 1.14 download (a beta/release tarball from julialang-s3, or `release-1.14` nightly by commit), or use `julia-actions/setup-julia` for 1.14 only. Which download to pin is a decision |

## Check, probably no change

| File | Why it is listed |
| --- | --- |
| `README.md:25-27` (CI example) | The example uses `version: nightly` for `setup-julia`. Valid for 1.15; a user on 1.14 would write `version: "1.14"`. Maybe add a note, not a requirement |
| `test/cli.jl:140` | `"linux 1.15"` is only a test string for `--key`, not a version requirement |
| `.github/actions/julia/action.yml` comment `# 1.15.0-DEV.1108` | Moves with the pinned commit (#7) |
| `test/Project.toml`, `test/fixtures/Shapes/Project.toml` | No `[compat] julia` entry |
| `src/` | No `VERSION` branch. Stage 1 found no API difference to branch on, so `src/compat.jl` is not needed so far |

## Already handled by the code (checked, nothing to change)

- Recordings of different builds do not mix: the cache key is built from `Sys.KERNEL`, `Sys.ARCH`, `VERSION` and `Base.GIT_VERSION_INFO.commit_short` (`RegressionTestSelectorCLI/src/RegressionTestSelectorCLI.jl:396`), and a recording stores the Julia of the recorded run (`julia_version()`, `src/core/special/environment.jl`).
- `action.yml` runs the selector in `--project=@rts` with `Pkg.develop`, so its `[compat] julia` check is the one of #1/#2.

## Open questions for the human

1. #7: which 1.14 build the CI should pin (a beta/release tarball, or a `release-1.14` commit like the 1.15 nightly), and whether `julia-actions/setup-julia` is acceptable instead.
2. #6: whether E2E runs on both versions.
3. #4: wording of the requirements, which is the author's.
4. Whether the Linux `x86_64` and macOS `aarch64` builds of 1.14 exist at the chosen URL (not checked; this plan only read the files).

## CI on the fork

State on 2026-12-07 (`gh api .../actions/workflows`): `E2E` is `active`, `CI` is `disabled_fork`. No run exists yet. So `CI` (the workflow that gets the 1.14 matrix) does not run on the fork until it is enabled (Actions tab, or `gh workflow enable CI`). "CI green on the fork" in stage 4 needs that first. Nothing was enabled by this work.
