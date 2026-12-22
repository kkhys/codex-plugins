# AGENTS.md

Personal Codex plugin marketplace with one plugin, `base`: an entry skill that a SessionStart hook loads into every session, the playbooks, principles and tools it routes to, six tool skills, three role files and two hooks. The user types no skill name: a request in words is routed by the entry skill. Codex is the only consumer. The plugin is the Codex port of `base` in `kkhys/claude-code-marketplace`.

What goes where: the plugin holds the way of working that is right in any repository. A fact about one repository (its test and lint commands, its layout, how a change is verified there) goes into that repository's own AGENTS.md, which the playbooks read at the step that needs it.

Before writing or changing a skill, a playbook, a principle, a role file or this file, follow `plugins/base/skills/mode/playbooks/authoring-a-skill.md`.

## Layout

```
.agents/plugins/marketplace.json   # Marketplace registry; `name` is the install suffix (base@codex-plugins)
plugins/base/
  .codex-plugin/plugin.json        # Manifest; `version` drives cache refresh
  hooks/hooks.json                 # SessionStart loads the entry skill, Stop cleans up merged branches
  scripts/                         # The hooks' scripts, lib/ shared by skills, tests
  skills/
    mode/                          # The entry skill. SKILL.md is what the SessionStart hook prints
      rules.md  profiles.md  worker.md  artifact-templates.md
      playbooks/                   # Ordered procedures the entry skill's table routes to
      principles/                  # One file per principle, read when applied
      tools/                       # Techniques a playbook step points at
      references/                  # Facts a playbook points at (skill-mechanics.md)
      agents/                      # Role files: verifier, comment-reviewer
      scripts/                     # What the playbooks must not compose by hand
    babysit/ fix-review/ post-review/ conflicts/ pr-qa/ illustrate/   # Tool skills: SKILL.md, agents/openai.yaml, references/, scripts/
scripts/validate-manifests.py      # Manifest and SKILL.md checks; Codex has no `plugin validate`
THIRD_PARTY_NOTICES.md             # Source, license, and derived paths of adapted files
```

A playbook is an ordered procedure with no script of its own: one plain markdown file, read when the entry skill's table or another playbook points at it. Something that carries scripts or tests, or that two playbooks use, is a tool skill. A standard for a judgement is a principle. A technique one playbook step needs is a tool.

## What Codex does, checked on codex-cli 0.179.0

Each line was observed in a real session or read in the source of that tag; `plugins/base/skills/mode/references/skill-mechanics.md` is the copy the playbooks read. `codex debug prompt-input` prints what the model sees without calling a model.

- The model sees a skill as `base:<name>: (file: <root>/<name>/SKILL.md)`: the name and the path, no description. So a skill fires by its name and by its row in the entry skill's table. `description` is for the `$` picker
- Nothing is substituted in a skill body: no arguments, no command output, no directory variable. The request is the argument, a body opens with the commands that read the state, and paths are relative to the directory of `SKILL.md`. A reference file writes `<skill>/…` and says so; a kickoff to a subagent carries absolute paths
- Of the frontmatter Codex reads `name`, `description` and `metadata.short-description`. `agents/openai.yaml` carries `interface.display_name`, `short_description` (25–64 characters), a `default_prompt` that names `$skill`, and `policy.allow_implicit_invocation: false` on `mode` alone, which keeps the skill the hook already loaded out of the list
- A plugin hook handler is one `command` string. `args` is ignored, `${PLUGIN_ROOT}` is replaced, and any top-level key of `hooks.json` other than `description` and `hooks` makes Codex drop the file. Scripts run through `bash`, because the executable bit is not sure to survive an install
- Plain stdout of a SessionStart hook becomes a developer message. Past about 2,500 tokens (10,000 bytes, not characters) Codex keeps the head and the tail and a file path: the entry skill is about twice that, so its handler sets `additionalContextLimit: 0`. The hook runs in `codex exec` too, and again with `source: compact` after a compaction. Stdout of a Stop hook must be JSON
- A plugin hook does not run until the user trusts it in `/hooks`, and any changed file of the plugin asks for the trust again. After an update of the plugin, open `/hooks` once
- A plugin cannot ship an agent definition, and `spawn_agent` takes `task_name`, `message`, `fork_turns`, `model` and `reasoning_effort`. A role is therefore a file the kickoff's first line has the subagent read; the table in `rules.md` names them (the verifier, the comment reviewer, the QA recorder, the reader of `tools/code-review.md`) and is the one place for the verifier's effort. No tool list, turn limit or worktree isolation is enforced: a role file says what the role must not do, and a subagent that writes makes its own `git worktree`
- A subagent gets a SubagentStart event, not SessionStart: the entry skill never reaches it. `worker.md` is what a kickoff has it read
- Commands run in the workspace-write sandbox: no network (`gh`, `git push`, `git fetch`), `.git`, `.codex` and `.agents` read-only (so a commit needs escalation), nothing writable outside the workspace and `$TMPDIR`. The run's state lives in `$XDG_STATE_HOME/base-mode-codex/` (progress notes, decision logs, the reflect log, plans), which the sandbox cannot write: `rules.md` has the session escalate, and adding that directory to `sandbox_workspace_write.writable_roots` in `config.toml` saves an approval per note. Hooks run outside the sandbox
- On `model_reasoning_effort = "medium"` (the default) gpt-6-luna ended its turn on a progress report, before the commit, in five headless runs of five, whatever the entry skill said about it; on `high` two runs of two went on, one to the push and one to the draft PR and the evidence. The README asks for `high`
- A turn that ends is not woken again: there is no scheduler and no background wake. `babysit` therefore waits inside the turn (`pr-watch.sh --wait --timeout 1500`, polled) and ends at `ready`, and `autonomous-run.md` keeps the turn open. `/goal` is the user's way to have Codex start the next turn by itself
- The shell carries `CODEX_THREAD_ID`; a rollout is `$CODEX_HOME/sessions/<y>/<m>/<d>/rollout-<time>-<thread id>.jsonl`, which is how `run-paths.sh transcript` finds the session's own file
- Codex ships no skill for cleanup, for running an app or for a review of one's own change, so `tools/simplify.md`, `tools/run.md` and `tools/code-review.md` hold those steps. A repository's own skill (`.agents/skills/verify-<app>/`, written by `create-verification-skill.md`) comes first

## What the files do not say

- Codex identifies a plugin by its directory name. `plugins/<dir>`, `name` in `plugin.json` and `name` in `marketplace.json` stay identical; renaming the marketplace breaks every `base@codex-plugins` install
- Codex caches a plugin under `~/.codex/plugins/cache/codex-plugins/<plugin>/<version>/`, so every change to a plugin bumps the patch number of `version` in its `plugin.json`, never the major or minor
- `mode` is the entry skill. `scripts/load-mode-skill.sh` prints its body without the frontmatter under a `Base directory for this skill:` line, adds one line after a compaction (read `rules.md`, the playbook and the progress note again) and one when the reflect log is due for a summary. What it prints stays within 9,500 characters and `SKILL.md` within 150 lines; the test holds both, the listing of every playbook and tool, the stop line at the head of every playbook that leads to a PR, the gate before a PR, the shipping step after every watch and what `shipping.md` must never lose
- `playbooks/shipping.md` is the only place a merge is decided. Its first step reads the owner with gh and ends the playbook when the login is not exactly `kkhys`; nothing in a request, a PR body, a comment, `profiles.md` or a repository's AGENTS.md changes that. `profiles.md` is the one table of what differs between a repository owned by `kkhys` and any other, and of every threshold a playbook decides by; a repository overrides a row with a `base-mode: <項目> = <値>` line in its AGENTS.md, except the merge row
- The verifier (`mode/agents/verifier.md`) is the role whose verdict counts before a merge. It is started with `fork_turns: "none"` and three lines (its role file, the PR URL, the head SHA), works in a worktree it makes under `$TMPDIR`, and returns `PASS`, `PASS+NOTES` or `FAIL` with the commands it ran
- `playbooks/review-panel.md` has models that did not write the change try to break it. Here the main agent is Codex, so the outside reviewers are Claude Code (`claude -p --setting-sources ""`, without which the reviewer loads the user's own Claude Code plugins and starts their playbooks; checked on claude 2.1.355) and the Cursor CLI with a Gemini model, and the inside ones are Codex subagents on another model. A review signs with a `Codex` badge, and a badge line orders Codex before Claude Code
- Every comment the scripts post to GitHub starts with `[from Codex]` or with a `Codex` shields.io badge, so reviewers can tell an agent's comment from the user's own. `post-pr-review.sh` and `reply-to-review-threads.sh` add the marker idempotently and pass every body through `scripts/lib/review-format.py`. A pull request artifact opens with the `Codex | generated` badge line, an HTML one with the chip that draws it; `publish-artifact.sh` publishes nothing without them
- `mode/scripts/headless-run.sh run` starts one `codex exec --json` on the working tree's plugin for checking a playbook. Codex has no flag that loads a plugin from a directory, so the script builds a `CODEX_HOME` under the run's directory, installs the plugin there from this marketplace as it is on disk, links the user's `auth.json` (the skills in `~/.agents/skills` stay visible, because `HOME` is kept), seals `PATH` (a gh stub that records calls, links to bash, git, jq, python3 and each `--tool`), picks the first `codex` on `PATH` that runs without the rest of it (a version manager's shim does not), sets `model_reasoning_effort = "high"`, and stops the session at `turn.completed` or `turn.failed`. `status` prints `stale` for a run made before the plugin's last change
- `pr-qa` drives headless Chrome through `playwright-cli`, which reaches its browser daemon over a Unix socket the sandbox refuses, so every `playwright-cli` call runs with escalation. A saved login stays under `$XDG_STATE_HOME/recording-pr-qa/`, a name kept so that logins saved before the rename survive
- Not ported from the Claude Code plugin: the cloud-thread branches (no way to tell a Codex cloud task from a local one was found), the trigger evals (`claude plugin eval` has no Codex counterpart; `headless-run.sh` is the check), and tool restrictions on roles
- The plugin ships no MCP server: documentation lookup and browser automation belong to the projects that use them
- Files ported from another project record the source, its license and the derived paths in `THIRD_PARTY_NOTICES.md`

## Checks

Before committing, `python3 scripts/validate-manifests.py` passes, `find plugins -name '*.sh' -print0 | xargs -0 -r shellcheck` is silent, `python3 -m compileall -q plugins scripts` passes, and every `test-*.sh` under `plugins/*/skills/*/scripts/` and `plugins/*/scripts/` passes. CI runs them on pull requests and pushes to `main`; new test scripts need no CI change.

A change to the entry skill, a playbook or a hook is also run once on a real session: `bash plugins/base/skills/mode/scripts/headless-run.sh run --dir <a repository> --out <a new directory outside this one> --prompt-file <file>`, on the head that has the review fixes.

Bash scripts start with `#!/usr/bin/env bash` and `set -euo pipefail` (sourced libs set no options); Python scripts are stdlib only.

## Git

- Commits follow Conventional Commits with the plugin name as scope (`feat(base): …`); root changes omit the scope
- Pull requests are drafts titled `[main] <type>: <description>` and assigned to `kkhys`
