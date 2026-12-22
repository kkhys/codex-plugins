# codex-plugins

> A personal Codex plugin marketplace for custom development workflows and tooling

## Plugins

| Plugin | Description |
|---|---|
| `base` | An entry skill that a SessionStart hook loads into every session. It routes a request in words to its playbooks (investigation, bug fix, feature, refactoring, branch, commit and PR creation, reviewing a PR through to the submitted verdict, stacked PRs, merging Renovate PRs in kkhys-owned repositories, shipping, writing a skill, reflect) and to six tool skills: `babysit` (watch a PR, diagnose a failed CI run), `fix-review` (review comments, from reading to resolving), `post-review` (a pending review on GitHub), `conflicts` (merge and rebase conflicts), `pr-qa` (a PR's manual test, recorded in a headless browser) and `illustrate` (one picture of how a PR works). The Codex port of `base` in [kkhys/claude-code-marketplace](https://github.com/kkhys/claude-code-marketplace) |

## Installation

```shell
codex plugin marketplace add kkhys/codex-plugins
codex plugin add base@codex-plugins
```

Then, once, and again after every update of the plugin: open `/hooks` in Codex and trust the plugin's two hooks. Codex does not run a plugin hook it was not shown, and without the SessionStart hook the entry skill is not loaded.

No skill name has to be typed: ask in words (「〜を直して PR まで」, 「コミットして」, 「この PR をレビューして」) and the entry skill picks the playbook. A tool skill can still be named, as `$base:<name>`.

Codex refreshes git marketplaces at launch and caches each plugin by version under `~/.codex/plugins/cache/codex-plugins/<plugin>/<version>/`, so every change bumps the patch number of `version` in `plugins/base/.codex-plugin/plugin.json`.

### Settings the plugin relies on

```toml
# ~/.codex/config.toml

# On medium, gpt-6-luna closed its turn on a progress report before the commit
# in five runs of five; on high it went from the request to the draft PR.
model_reasoning_effort = "high"

[features]
multi_agent_v2 = true      # the verifier and the other roles are subagents

[sandbox_workspace_write]
# Progress notes, decision logs and the reflect log live here. Without this
# line every write asks for an escalation; with it a note is written inside
# the sandbox, and only the call that has to read the PR is escalated.
writable_roots = ["/Users/<you>/.local/state/base-mode-codex"]
```

`gh`, `git push` and `git commit` are refused by the workspace-write sandbox (no network, `.git` read-only), so the session asks for an escalation for each; with `approvals_reviewer = "auto_review"` the reviewer answers instead of a keystroke.

## Development

```shell
python3 scripts/validate-manifests.py
find plugins -name '*.sh' -print0 | xargs -0 -r shellcheck
python3 -m compileall -q plugins scripts

for test in plugins/*/skills/*/scripts/test-*.sh plugins/*/scripts/test-*.sh; do bash "${test}"; done

# One real session on the working tree's plugin, sealed off from your own Codex
bash plugins/base/skills/mode/scripts/headless-run.sh run --dir <a repository> --out <a new directory outside this one> --prompt-file <file>
```

The first three and the tests run in CI via `.github/workflows/validate.yml`.

See [AGENTS.md](./AGENTS.md) for the repository layout, what Codex does with a plugin, and the conventions.

## License

This marketplace and its included plugins are intended for personal use.

Parts of `base` are adapted from [backnotprop/pstack](https://github.com/backnotprop/pstack) (MIT), [openai/codex](https://github.com/openai/codex) (Apache-2.0), [mattpocock/skills](https://github.com/mattpocock/skills) (MIT) and [dietrichgebert/ponytail](https://github.com/dietrichgebert/ponytail) (MIT) — see [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md).
