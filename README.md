# dev-workflow

My development workflow with Claude Code, versioned and packaged as a plugin.

It builds on the skills from [Matt Pocock](https://github.com/mattpocock/skills) and adds my own rules:
one epic per batch of issues, human approvals, tests at three levels, a PR linked to its issue,
a board that tracks the work.

## Contents

| Path | Role |
|---|---|
| `.claude-plugin/` | The plugin manifest (`plugin.json`, with its dependencies `mattpocock-skills` and `pstack`) and its marketplace (`marketplace.json`). |
| `skills/setup-dev-workflow/SKILL.md` | The skill that installs the workflow in a repo (`CLAUDE.md`, config, PR template, issue template). It is also the **single source** of the rules. |
| `skills/open-pr/`, `skills/epic-end/` | Open a PR and finish an epic, with their check scripts (`pr-check.sh`, `epic-sweep.sh`). |
| `hooks/` | The session guardrails: `guard-validation.sh` (confirmation before commit, push, PR, merge, closing an issue), `welcome.sh` (reminder of the rules) and `upstream-check.sh` (check of the upstream skills, see below). Inactive in a repo without `.claude/dev-workflow.json`. |
| `upstream.json` | The upstream skills the cycle calls, by plugin. The only place where they are named. |
| `skills/save/` | `/dev-workflow:save`: save the session to pick it up in a fresh session (`REPRISE.md` handoff note, copy of uncommitted work, memory), without committing anything. Called by hand only. |
| `skills/blast-radius/` | The wrapper around pstack's `blast-radius`: the model can launch it (upstream does not allow that), it reads the upstream file on every call and leaves out the `arena`. Triggered by `issue-scope.sh --shared`. |
| `scripts/config.sh` | Reads `.claude/dev-workflow.json`, shared by the hooks and the scripts. |
| `scripts/upstream-skill.sh` | The path to the `SKILL.md` of an installed upstream skill, read from `installed_plugins.json` (the cache is versioned). |
| `templates/` | What stays specific to each repo: the config template (`dev-workflow.json`) and the `format.sh` hook, to adapt to the stack. |
| `tests/` | Tests for the hooks, the scripts and the manifest: `bash tests/run.sh`. |

## The flow at a glance

1. **Once per machine**: install the plugin (below).
2. **Once per repo**: `/dev-workflow:setup-dev-workflow`, then `setup-matt-pocock-skills`.
3. **Per epic**: `grill-with-docs` on the batch, `to-tickets` if the split is wrong, an `epic/<slug>` branch, fixtures to test on dev.
4. **Per issue**: `implement` (TDD, `code-review`; mutation testing runs once per epic, except outside an epic), stop before commit, PR "Closes #N" into the epic, no CI; several independent issues can be worked on in parallel.
5. **End of epic**: recap, test procedure, acceptance checklist with checkboxes, approval before the merge.
6. **Every 2 or 3 epics**: `improve-codebase-architecture`.

The details, the delegated agents (D1 to D3) and the rules for tests, the board and proof are in the skill.

## Install

### Upstream plugins, once per machine

Two plugins, each from its author's repository, never copied or modified here:
[Matt Pocock](https://github.com/mattpocock/skills) and [pstack](https://github.com/cursor/plugins/tree/main/pstack)
(Lauren Tan, Cursor). Install each one only once: two plugins with the same name shadow each other, and the
session then runs on a version you did not choose.

```bash
claude plugin marketplace add mattpocock/skills
claude plugin install mattpocock-skills@mattpocock
claude plugin marketplace add cursor/plugins
claude plugin install pstack@cursor-plugins
```

Auto-update is off by default for a third-party marketplace. Turn it on in `~/.claude/settings.json`,
on each marketplace's entry (the CLI has no option for this; `/plugin` > Marketplaces does it too):

```json
"extraKnownMarketplaces": {
  "mattpocock": { "source": { "source": "github", "repo": "mattpocock/skills" }, "autoUpdate": true },
  "cursor-plugins": { "source": { "source": "github", "repo": "cursor/plugins" }, "autoUpdate": true }
}
```

Then, in a fresh session: `/pstack:setup-pstack`. It writes `~/.claude/rules/pstack-models.md` (one
model per role; Grok does not exist under Claude Code, so the "code" roles take the session's model).

Check: `claude plugin list` shows a single `mattpocock-skills` entry and one `pstack` entry.

### This repository

```bash
claude plugin marketplace add petite-olive-verte/dev-workflow
claude plugin install dev-workflow@dev-workflow
```

The install also adds its dependencies, `mattpocock-skills@mattpocock` and `pstack@cursor-plugins`,
if they are missing (the marketplace allows them through `allowCrossMarketplaceDependenciesOn`).

The repository is private: git reaches it with the machine's credentials (SSH key or `gh auth setup-git`),
with no separate token. Background auto-update goes the same way, with no prompt. If it fails,
it fails silently and the old version stays. To turn it on, in `~/.claude/settings.json`:

```json
"extraKnownMarketplaces": {
  "dev-workflow": { "source": { "source": "github", "repo": "petite-olive-verte/dev-workflow" }, "autoUpdate": true }
}
```

A machine that had the old symlink install removes it, otherwise two
`setup-dev-workflow` skills compete with each other: `rm ~/.claude/skills/setup-dev-workflow`.

## Configure a repo

`/dev-workflow:setup-dev-workflow` writes `.claude/dev-workflow.json` from `templates/dev-workflow.json`:

| Key | Role | Default if missing |
|---|---|---|
| `name` | The project name, in the session welcome | "de développement" |
| `developer` | Who approves, named in the confirmations | "le développeur" |
| `language` | The language used in conversation | "la langue du repo" |
| `defaultBranch` | The branch where a merged PR counts as "Done" | `main` |
| `epicBranchPrefix` | The prefix for epic branches | `epic/` |
| `project.owner`, `project.number` | The GitHub Project for the board | — |
| `project.id`, `project.statusFieldId` | The GraphQL ids of the Project and of its Status field, to move a card | — |
| `columns.inProgress`, `inReview`, `inEpic`, `done` | The names of the board columns | `In progress`, `In review`, `In epic`, `Done` |
| `columnIds.inProgress`, `inReview`, `inEpic`, `done` | The ids of those columns | — |
| `apps` | The folder of each app (`{"web": "web/"}`), for the "single app" triage criterion | — (criterion uncertain) |
| `triage.labels.simple`, `triage.labels.complex` | The triage labels | `simple`, `complexe` |
| `triage.paths.contract`, `migrations`, `rights`, `shared` | The paths for triage criteria 2 to 4: prefixes, `*` and `**` allowed | — |

Check the triage on a diff with `scripts/issue-scope.sh [<base>]`: exit 0 if criteria 1 to 4
hold, 1 if one of them fails or stays uncertain (criteria 5 and 6 are still a judgment call).

An empty or missing value takes the default. The defaults live in `scripts/config.sh`. The GitHub repository
is not in the config: the scripts read it with `gh repo view`, from the current directory.

Without this file, the hooks stay silent and the scripts refuse to run (exit 2), with a message that says so.

## Update

Change this repository, run `bash tests/run.sh`, commit and push to `main`. The plugin has
no version number: every commit on `main` is one, and machines with auto-update
get it when a session starts.

## What the cycle takes from pstack

The cycle calls skills from [pstack](https://github.com/cursor/plugins/tree/main/pstack), read from the
installed plugin, never copied. They only run by hand (`disable-model-invocation`): the
developer types them, or the plugin reads the upstream file for the agent. Their list is in `upstream.json`,
their rules in `setup-dev-workflow`. Besides `blast-radius`, `reflect` and `correct`, two methods
come from pstack:

- **formal verification**: `create-formal-verification-skill` writes the model of a guarantee the repo makes
  and a repo-specific `verify-*` skill, which the agent follows when a diff touches the covered code;
  `maintain-formal-verification-skill` brings the model back in line with the code;
- **the test filter**: `principle-test-behavior-not-implementation`, which keeps only the tests that
  break when the behavior breaks and still pass when only the internals change.

A test checks that every pstack skill the plugin names (`/pstack:<nom>` or
`upstream-skill.sh pstack@cursor-plugins <nom>`) is listed in `upstream.json`.

## When upstream plugins change

Matt Pocock and pstack update on their own. At each session start, in a configured repo,
`upstream-check.sh` compares the installed plugins with `upstream.json` and with the state of the previous session
(kept in `${CLAUDE_PLUGIN_DATA}`, outside the repositories):

- a skill from `upstream.json` that cannot be found, or an upstream that was uninstalled: a "✗" that names it, at the top,
  shown to the user every session for as long as it lasts;
- a new version, skills added or removed: one line per upstream, shown only once;
- nothing changed: nothing.

When a skill the cycle calls disappears, adapt the cycle (and `upstream.json`), or pin that upstream while
you adapt. The check reads only local files (about one second) and never blocks the session.
