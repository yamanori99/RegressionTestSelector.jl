# Stage 4 plan: what has to change to support 1.14

## 現在の結論

- 実施済みの計画 (冒頭の "Nothing below is changed yet" は当時の状態)。結果の正は `stage4-result.md`。
- **未確認:** なし。判断の経緯として残す。


Nothing below is changed yet. Read at upstream `87f3895` (`julia-1.14` = `main` + nothing). Stage 4 per AGENTS.md: set `julia = "1.14 - 1.15"`, add 1.14 to the CI matrix, CI green on the fork.

## Must change

| # | File | Now | Needed |
| --- | --- | --- | --- |
| 1 | `Project.toml:12` | `julia = "1.15"` | `julia = "1.14 - 1.15"` (AGENTS.md). The experiments used `"1.14, 1.15"`, which Pkg accepted for `1.14.0-beta2` and `1.15.0-DEV` |
| 2 | `RegressionTestSelectorCLI/Project.toml:15` | `julia = "1.15"` | Same value as #1. The CLI is a separate package whose `[sources]` points at `..`, so the root and CLI compat have to agree |
| 3 | `action.yml:8-9` (the `description:`) | "Julia 1.15 must be set up before (julia-actions/setup-julia, version nightly)." | Say that 1.14 or 1.15 must be set up before, and how (see #7) |
| 4 | `README.md:16-17` (Requirements) | "Julia 1.15 (for now, the nightly build). This is just for my own fun. I think supporting 1.14 should not be difficult, and PRs for it are welcome." | Julia 1.14 or 1.15; drop the "PRs are welcome" sentence once 1.14 works. The wording is the author's, so this is a text for the upstream PR to settle |
| 5 | `.github/workflows/CI.yml` | Matrix: `os: [ubuntu-latest, macos-latest]`; header comment: "on the Julia that it supports (1.15, a nightly build pinned by .github/actions/julia)" | Add a `julia` axis (`1.14`, `1.15`) to the matrix, pass it to the Julia setup step, and update the comment |
| 6 | `.github/workflows/e2e.yml` | One job, `ubuntu-latest`, `uses: ./.github/actions/julia` (1.15 only) | **Decided: unchanged in the upstream-bound change (stays 1.15).** E2E on 1.14 runs once on the fork as the stage 4 check |
| 7 | `.github/actions/julia/action.yml` | Downloads a nightly build of **1.15** by commit (`julialangnightlies-s3…/bin/$path/1.15/julia-$COMMIT-$platform.tar.gz`, default `71b65b3a0a` = 1.15.0-DEV.1108); description says "Julia 1.15 … a nightly build" | **Decided: extend it with a version input (1.14 / 1.15); the 1.15 behavior and default stay.** 1.14 is pinned by commit in the same nightlies bucket, as 1.15 is. See "The 1.14 pin" below |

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

## The 1.14 pin (checked 2026-12-07 with `curl -I` and a listing of the bucket; nothing downloaded)

The bucket `julialangnightlies-s3.julialang.org` has `release-1.14` builds under `bin/<os>/<arch>/1.14/`, with the same file naming as the 1.15 ones used now:

| Object | Status |
| --- | --- |
| `bin/linux/x86_64/1.14/julia-ae67d51790-linux-x86_64.tar.gz` | 200, 222,039,958 bytes, modified 2026-11-30 |
| `bin/macos/aarch64/1.14/julia-ae67d51790-macos-aarch64.tar.gz` | 200, 167,898,471 bytes, modified 2026-11-30 |
| `bin/linux/x86_64/1.15/julia-71b65b3a0a-linux-x86_64.tar.gz` (the current 1.15 pin, for comparison) | 200 |
| newest 1.14 build, both platforms | `1eaa2a1bb5`, 2026-12-04 |

Both platforms of the CI matrix (Linux/X64, macOS/ARM64) are covered. So the existing URL only needs the `1.15` path segment to become the version.

Proposed pin: **`ae67d51790`**. It is the commit of the local `1.14.0-beta2` (`versioninfo`: `ae67d51790a`) that all stage 1 tests ran on, so CI would test exactly the build already tested. `1eaa2a1bb5` is newer but untested. Whether the bucket's tarball of `ae67d51790` identifies as `1.14.0-beta2` was not checked (the action prints `Julia <VERSION> <commit>` when it runs, which will show it).

Shape of the change (not made): inputs `version` (default `1.15`) and `commit` (default empty = the pin of that version: `1.15` → `71b65b3a0a`, `1.14` → `ae67d51790`); the URL uses `$version`; the description and the `# 1.15.0-DEV.1108` comment become per version. With `version` unset, the action does what it does now.

If the pin is rejected, the fallback would be the official `1.14.0-beta2` tarball from `julialang-s3` (not probed, as it is not needed).

## Open questions for the human

1. #7: the pin `ae67d51790` (above) or the newer `1eaa2a1bb5`.
2. #4: wording of the requirements, which is the author's.
3. `CI.yml` only runs on a push to `main`: to check CI on the fork, a draft PR from `julia-1.14` to the fork's `main` is planned. Enabling CI and creating that PR wait for the human's instruction when stage 4 starts.

## CI on the fork (撤回: stage4-result.md を参照)

State on 2026-12-07 (`gh api .../actions/workflows`): `E2E` is `active`, `CI` is `disabled_fork`. No run exists yet. So `CI` (the workflow that gets the 1.14 matrix) does not run on the fork until it is enabled (Actions tab, or `gh workflow enable CI`). "CI green on the fork" in stage 4 needs that first. Nothing was enabled by this work.
