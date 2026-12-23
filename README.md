# dotfiles

Shell, git, editor, and tool config for my Mac. Linked into `$HOME` by
[nix-darwin](https://github.com/josmo/nix-darwin-config) on every `darwin-rebuild switch`.

## How linking works

`home/` mirrors `$HOME`. The activation script runs `git ls-files` in `home/` and symlinks
every tracked path to the same path under `$HOME`. Nested paths like
`home/.config/direnv/direnvrc` are linked as individual files, never whole directories, so
caches and tokens stay out of git. Everything outside `home/` (README, CI, `.gitignore`) is
repo plumbing and never linked. Paths matching a glob in `.dotfiles-copy` are copied instead.

Paths below are relative to `home/` unless they say otherwise.

- **Add a file:** put it under `home/` at the path it should have under `$HOME`, then
  `git add` it, or run `dot-adopt ~/path/to/file`.
- **Remove a file:** `git rm` it. The stale symlink is pruned on the next activation.
- Untracked and ignored files are never linked.

## Checks

[prek](https://github.com/j178/prek) runs `.pre-commit-config.yaml` (gitleaks, JSON/YAML,
actionlint, zizmor, `zsh -n`, Python doctests) on commit and in CI. Enable it once per clone: `prek install`.

## Never commit

Anything with a credential in it: `.npmrc`, `.netrc`, `.config/gh/hosts.yml`,
`.config/sops/`, `.aws/`, `.kube/`, and so on. Those stay unmanaged in `$HOME`.

## Agent instructions

Personal instructions for coding agents (Claude, OpenCode, Antigravity) are plain markdown
in `.config/agents/`:

| File | What | Who reads it |
|------|------|--------------|
| `core.md` | Practices by area (principles, flow, infrastructure, platform, development, product), repo modes, and the keep-current rule | Every agent, on the Mac and in sandboxes |
| `host.md` | Tool preferences for this Mac (MCP servers) | Agents on the Mac |

`core.md` names the owned orgs (`pelotech`, `josmo`), where agents improve as they go. Every
other repo (including forks) is treated as a client repo: match its patterns and suggest
improvements. Agents propose edits to these files when they spot a gap, and only make them
when asked or approved.

Each agent is pointed at them its own way:

- **Claude:** `.claude/CLAUDE.md` imports them (`@~/.config/agents/core.md`, …).
- **OpenCode:** the `instructions` list in `.config/opencode/opencode.json`.
- **Antigravity:** symlinks in `.gemini/config/rules/`. Antigravity doesn't follow `@`
  imports, and loads a rule only with `trigger: always_on` frontmatter, which is why
  `core.md` and `host.md` start with it.
- **[`sandbox`](https://github.com/josmo/nix-darwin-config/tree/main/sandbox):** joins every
  `.md` in `.config/sandbox/instructions/`, in name order, after its own sandbox notes:
  `10-core.md` (a symlink to `core.md`) and `20-host.md` (host tools that aren't in the VM).
  `host.md` stays out. Its environment is `.sbxenv.yaml` (read by `bento env run` from `~/`),
  with the agent-config kit in `.config/sandbox/kits/` (copied, not linked: see
  `.dotfiles-copy`).

**Private notes** (client org names, Slack server names, anything personal) never go in this
public repo. They live in `~/.claude/CLAUDE.private.md`, which every agent above also reads
when it exists. Give it the same `trigger: always_on` frontmatter, and link it for
Antigravity and `sandbox` once:
`ln -s ~/.claude/CLAUDE.private.md ~/.gemini/config/rules/private.md` and
`ln -s ~/.claude/CLAUDE.private.md ~/.config/sandbox/instructions/90-private.md`.

**Why plain files and not APM:** APM manages plugins (skills, agents, hooks) in `.apm/`.
Instructions are a few markdown files every agent reads directly, so a package manager adds
nothing.

**Claude settings:** `~/.claude/settings.json` isn't linked: APM and Claude Code both write to
it. Common settings go in `.claude/settings.common.json` instead, and `sync-claude-settings.py`
(an APM lifecycle script, so it runs on every `darwin-rebuild switch`) merges them over it,
winning on their keys. Keys APM manages (`hooks`, `enabledPlugins`, `extraKnownMarketplaces`)
stay out of it.

**Domain packs per repo:** the global `.apm/apm.yml` holds daily drivers only. In a repo, ask
the agent to "set up apm for this repo": the `apm-repo-setup` skill (in
`.apm/packages/josmo-skills`) proposes pinned domain packs and commits the repo's `apm.yml`.
