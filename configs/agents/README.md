# Agent instruction-file system

Shared context for AI coding agents ("how I work, what I expect"), composed
from modular `.md` fragments and installed into each tool's global location.

## How it works

```
configs/agents/
  sources/              # ← edit these (the source of truth)
    00-principles.md
    10-workflow.md
    30-communication.md
    rovo/               # tool-specific addenda (small)
  build/                # ← generated, gitignored — do not edit
    rovo.md
    claude.md
```

A build script concatenates the fragments (public + an optional private
overlay) into one file per tool, then symlinks it into place:

| Tool | Built file | Symlinked to |
|------|-----------|--------------|
| Rovo CLI | `build/rovo.md` | `~/.rovo/AGENTS.md` |
| Claude Code | `build/claude.md` | `~/.claude/CLAUDE.md` |

The private overlay is also the source of truth for Rovo's global `/prompts`
library. `scripts/setup.agents.sh` symlinks its registry and Markdown prompt
bodies into `~/.rovo`. In a local checkout, see
`$DIR_DOTFILES_PRIVATE/rovo/README.md` for authoring details.

## Public + private overlay

Generic content (how I communicate, git/PR preferences) lives here in the
public repo. Work-specific content (internal hosts, APIs, table names) lives
in the **private** dotfiles repo at `$DIR_DOTFILES_PRIVATE/agents/sources/`
(see `scripts/utils/paths.sh`). Each target merges both overlays when the
private repo is present and falls back gracefully when it isn't. Tool-specific
fragments are included only for their corresponding target.

## Fragment ordering

Files are concatenated in sorted order, in this sequence:

1. public general — `sources/*.md`
2. public tool-specific — `sources/<tool>/*.md`
3. private general — `$DIR_DOTFILES_PRIVATE/agents/sources/*.md`
4. private tool-specific — `$DIR_DOTFILES_PRIVATE/agents/sources/<tool>/*.md`

Use numeric prefixes for explicit ordering: `00-09` foundational,
`10-29` workflow/conventions, `30+` stylistic.

## Rovo runtime configuration and prompts

Beyond `AGENTS.md`, `scripts/setup.agents.sh` also symlinks Rovo's `config.yml`
(model, UI, tool-permission, and hook settings), `mcp.json` (MCP server config),
and global `/prompts` library from the **private** dotfiles repo:

```
$DIR_DOTFILES_PRIVATE/rovo/config.yml   →  ~/.rovo/config.yml
$DIR_DOTFILES_PRIVATE/rovo/mcp.json     →  ~/.rovo/mcp.json
$DIR_DOTFILES_PRIVATE/rovo/prompts.yml  →  ~/.rovo/prompts.yml
$DIR_DOTFILES_PRIVATE/rovo/prompts/     →  ~/.rovo/prompts/
```

Setup links these private source files only into Rovo's `~/.rovo/` runtime
home. They live in the private repo because they reference work-internal hooks
and MCP servers (no secrets, but not for a public repo). Notes:

- **Symlinked**, so Rovo's runtime rewrites flow back into the private repo
  (expect occasional churn in app-managed fields like `announcementTracking`).
- **Skipped on devbox/RDE** (`REMOTE_DEV_ENV=true`): the committed files have
  machine-specific absolute paths (`/Users/...`) that would be wrong there, so
  the devbox keeps Rovo's own native config.
- **Skipped if the private repo isn't present** — public-only setups just won't
  get them.

## Claude Code runtime configuration

Claude Code is configured the same way, from a sibling `claude/` directory in
the **private** dotfiles repo:

```
$DIR_DOTFILES_PRIVATE/claude/settings.json  →  ~/.claude/settings.json            (symlink)
$DIR_DOTFILES_PRIVATE/claude/mcp.json       →  mcpServers in ~/.claude.json       (synced)
```

- **`settings.json` is symlinked**, so rewrites by Claude Code or by endpoint
  tooling that injects hooks flow back into the private repo.
- **`mcp.json` is synced, not symlinked.** Claude Code keeps user-scope MCP
  servers inside `~/.claude.json`, next to per-project runtime state, so
  `scripts/agents/sync-claude-mcp.sh` registers each server with
  `claude mcp add-json --scope user`. It adds and updates servers but never
  removes one. It needs the `claude` CLI and `jq`, and is skipped without them.
- **Skipped on devbox/RDE** and **skipped if the private repo isn't present**,
  as for Rovo.

In a local checkout, see `$DIR_DOTFILES_PRIVATE/claude/README.md` for details.

### Why Claude's MCP servers are synced instead of symlinked

Rovo reads `~/.rovo/mcp.json`, a file that holds nothing but MCP servers, so a
symlink into the private repo is enough. Claude Code has no equivalent file at
user level: user-scope servers are one key, `mcpServers`, inside
`~/.claude.json`.

Symlinking `~/.claude.json` itself into dotfiles is possible but wrong, because
almost everything else in it is not configuration:

- **Identity:** `machineID`, `userID`, `oauthAccount`.
- **Per-project state:** `projects`, keyed by absolute paths on this machine.
- **Caches and counters:** model caches, skill and plugin usage, seen
  notifications, migration flags.

Tracking it would keep the repo permanently dirty (Claude rewrites the file in
normal use), commit account and machine identifiers, and hand a second machine
this machine's ID and project list.

So the declarative source is `claude/mcp.json`, and
`scripts/agents/sync-claude-mcp.sh` applies it. For each server it compares the
source definition with what is stored in `~/.claude.json`; if they differ it
runs `claude mcp remove` (when the server already exists) and then
`claude mcp add-json --scope user`. Identical servers are left alone, so
re-running setup is a no-op.

A project-root `.mcp.json` is a plain file and can be symlinked, but it only
applies inside that project. User scope is what makes a server available in
every repo, and that scope lives only in `~/.claude.json`.

## Usage

```bash
./scripts/agents/build-agents.sh          # rebuild build/ from sources
./scripts/agents/build-agents.sh --diff   # preview changes vs current build/
./scripts/setup.agents.sh                 # build + (re)create the symlinks + sync Claude MCP
./scripts/agents/sync-claude-mcp.sh FILE  # sync Claude MCP servers only
```

`setup.sh` runs `setup.agents.sh` automatically, so the symlinks are
re-established on every setup. After editing a source, re-run the build (or
just `./setup.sh`).

## Legacy Rovo Dev archive

`~/.rovodev` is no longer managed or referenced by Rovo's active configuration.
It is retained as an archive until the week of **August 10, 2026**. Before
archiving it, run a normal Rovo session; its remaining `skills/`, `hooks/`,
`logs/`, and `prompt_history/` do not need migration unless Rovo develops a
specific dependency on them.

## Add a fragment

Drop a new `*.md` into `sources/` (or `sources/<tool>/` for tool-specific
content), then rebuild. That's it.

## Add a new target (e.g. Cursor, cmux)

1. Add the target name to `TARGETS` in `scripts/agents/build-agents.sh`.
2. Create `sources/<target>/` for any tool-specific addenda.
3. Add a `setup-<target>` function in `scripts/setup.agents.sh` that calls
   `link-agent-path` for the tool's global config location, and call it from
   `setup-agents`.

The architecture doesn't change — a new target is just a new case.
