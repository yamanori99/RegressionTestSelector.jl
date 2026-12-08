# README draft: the requirements for Julia 1.14

## 現在の結論

- 役目を終えた草案。上流 `b025580` の README の Requirements は、Proposal の1行目と同じ文になっている。
- **未確認:** `setup-julia` で 1.14 を入れる書き方 (根拠: The CI example)。


For the human to read. **Not committed**: the README is the author's text. The wording is in the author's register ("for now", "just for my own fun"); change it freely.

## Now (`README.md:14-17`)

```markdown
### Requirements

- Julia 1.15 (for now, the nightly build).
  - This is just for my own fun. I think supporting 1.14 should not be difficult, and PRs for it are welcome.
```

## Proposal

```markdown
### Requirements

- Julia 1.14 or 1.15 (for now, 1.15 is the nightly build, and 1.14 is a beta).
```

The second line (the invitation to send a PR for 1.14) is dropped: this PR is that. If the author prefers to keep a note, a shorter one:

```markdown
- Julia 1.14 or 1.15 (for now, 1.15 is the nightly build, and 1.14 is a beta).
  - CI tests 1.14.0-beta2 and a pinned nightly build of 1.15.
```

What each claim rests on:

| Claim | Evidence |
| --- | --- |
| It works on 1.14 | The test suite passes on 1.14.0-beta2 (1120/1120), and the selection agrees with 1.15 on the replay of the last 20 commits (`notes/stage3-result.md`; most of those steps select everything, so it is weak evidence for the selection itself) |
| 1.14 is a beta | Only 1.14.0-beta2 was tested (`ae67d51790`, the build that CI pins) |
| `[compat] julia = "1.14 - 1.15"` | `Project.toml` of the package and of the command line |

## The CI example (`README.md:23-35`)

The example sets up Julia with `version: nightly`, which is right for 1.15 and is left as it is. A line for 1.14 could go below the example, optional:

```markdown
For Julia 1.14, set up that version instead of the nightly build in `julia-actions/setup-julia`.
```

Not verified: whether `julia-actions/setup-julia` can install 1.14.0-beta2 by `version: "1.14"` or only as `pre` or `1.14.0-beta2` (the CI of this repository does not use `setup-julia`; it uses its own Julia action with a pinned build). If the sentence is wanted, check it first; the safe alternative is to leave the example as it is.

## Not proposed

- No change to the "Inputs" table: the action has no new input (the `version` input is that of `.github/actions/julia`, an internal action of this repository's CI).
- No mention of macOS or Linux: nothing changed there.
