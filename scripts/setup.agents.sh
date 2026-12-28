#!/usr/bin/env bash

# Agent instruction-file setup
# Builds the composed agent-context files and symlinks them into each tool's
# global location. Idempotent and safe to re-run.
#
#   ./scripts/setup.agents.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$SCRIPT_DIR/utils/logging.sh"
source "$SCRIPT_DIR/utils/file-operations.sh"
source "$SCRIPT_DIR/utils/environment.sh"
# Single source of truth for DIR_DOTFILES_PRIVATE.
source "$SCRIPT_DIR/utils/paths.sh"

BUILD_DIR="$DOTFILES_ROOT/configs/agents/build"

# Rovo runtime configuration lives in the private dotfiles repo. config.yml and
# mcp.json can contain local absolute paths, while the prompt registry and its
# content directory are portable and can also be linked on devbox.
ROVO_PRIVATE_CONFIG="${DIR_DOTFILES_PRIVATE:-}/rovo/config.yml"
ROVO_PRIVATE_MCP="${DIR_DOTFILES_PRIVATE:-}/rovo/mcp.json"
ROVO_PRIVATE_PROMPTS="${DIR_DOTFILES_PRIVATE:-}/rovo/prompts.yml"
ROVO_PRIVATE_PROMPT_DIR="${DIR_DOTFILES_PRIVATE:-}/rovo/prompts"

# Rovo CLI runtime home.
ROVO_HOME="$HOME/.rovo"

# Claude Code runtime configuration also lives in the private dotfiles repo, as
# a sibling of rovo/. settings.json is symlinked; mcp.json is applied through
# the claude CLI because Claude keeps user-scope MCP servers in ~/.claude.json,
# next to runtime state.
CLAUDE_PRIVATE_SETTINGS="${DIR_DOTFILES_PRIVATE:-}/claude/settings.json"
CLAUDE_PRIVATE_MCP="${DIR_DOTFILES_PRIVATE:-}/claude/mcp.json"
# Desktop-app scheduled tasks ({taskId}/SKILL.md). Linked as a directory so
# tasks created or edited in the app land in the private repo directly.
CLAUDE_PRIVATE_SCHEDULED_TASKS="${DIR_DOTFILES_PRIVATE:-}/claude/scheduled-tasks"

# Claude Code runtime home.
CLAUDE_HOME="$HOME/.claude"

# Link a file or directory into a tool's global location.
# Usage: link-agent-path <source> <destination>
link-agent-path() {
  local src="$1" dest="$2" dest_dir
  dest_dir="$(dirname "$dest")"

  if [[ ! -e "$src" ]]; then
    log-warning "Agent source missing, skipping: $src"
    return 0
  fi

  mkdir -p "$dest_dir"

  # Already the correct symlink? Nothing to do.
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    log-info "Already linked: $dest"
    return 0
  fi

  # Back up any real file (or wrong symlink) before linking.
  if [[ -e "$dest" || -L "$dest" ]]; then
    backup-file "$dest"
  fi

  ln -s "$src" "$dest"
  log-success "Linked: $dest -> $src"
}

# Rovo CLI: instructions, saved prompts, runtime config and MCP servers.
setup-rovo() {
  link-agent-path "$BUILD_DIR/rovo.md" "$ROVO_HOME/AGENTS.md"

  # Saved prompts are portable: the registry uses paths relative to ~/.rovo and
  # its Markdown bodies are linked as a directory beside it.
  if [[ -f "$ROVO_PRIVATE_PROMPTS" ]]; then
    link-agent-path "$ROVO_PRIVATE_PROMPTS" "$ROVO_HOME/prompts.yml"
  else
    log-info "Private Rovo prompts registry not found, skipping: $ROVO_PRIVATE_PROMPTS"
  fi

  if [[ -d "$ROVO_PRIVATE_PROMPT_DIR" ]]; then
    link-agent-path "$ROVO_PRIVATE_PROMPT_DIR" "$ROVO_HOME/prompts"
  else
    log-info "Private Rovo prompts directory not found, skipping: $ROVO_PRIVATE_PROMPT_DIR"
  fi

  # config.yml + mcp.json come from the private repo and are skipped on
  # devbox/RDE: the committed files have machine-specific absolute paths
  # (/Users/...) that would be wrong there.
  if is-remote-dev-env; then
    log-info "Devbox detected, skipping Rovo config.yml/mcp.json symlinks (machine-specific paths)"
    return 0
  fi

  if [[ -f "$ROVO_PRIVATE_CONFIG" ]]; then
    link-agent-path "$ROVO_PRIVATE_CONFIG" "$ROVO_HOME/config.yml"
  else
    log-info "Private Rovo config not found, skipping: $ROVO_PRIVATE_CONFIG"
  fi

  if [[ -f "$ROVO_PRIVATE_MCP" ]]; then
    link-agent-path "$ROVO_PRIVATE_MCP" "$ROVO_HOME/mcp.json"
  else
    log-info "Private Rovo mcp.json not found, skipping: $ROVO_PRIVATE_MCP"
  fi
}

# Claude Code: instructions, user settings and MCP servers.
setup-claude() {
  # Claude Code reads global user instructions from this location.
  link-agent-path "$BUILD_DIR/claude.md" "$CLAUDE_HOME/CLAUDE.md"

  # settings.json + mcp.json come from the private repo and are skipped on
  # devbox/RDE for the same reason as Rovo's: machine-specific absolute paths.
  if is-remote-dev-env; then
    log-info "Devbox detected, skipping Claude settings.json/mcp.json (machine-specific paths)"
    return 0
  fi

  if [[ -f "$CLAUDE_PRIVATE_SETTINGS" ]]; then
    link-agent-path "$CLAUDE_PRIVATE_SETTINGS" "$CLAUDE_HOME/settings.json"
  else
    log-info "Private Claude settings not found, skipping: $CLAUDE_PRIVATE_SETTINGS"
  fi

  if [[ -d "$CLAUDE_PRIVATE_SCHEDULED_TASKS" ]]; then
    link-agent-path "$CLAUDE_PRIVATE_SCHEDULED_TASKS" "$CLAUDE_HOME/scheduled-tasks"
  else
    log-info "Private Claude scheduled tasks not found, skipping: $CLAUDE_PRIVATE_SCHEDULED_TASKS"
  fi

  if [[ -f "$CLAUDE_PRIVATE_MCP" ]]; then
    if ! "$DOTFILES_ROOT/scripts/agents/sync-claude-mcp.sh" "$CLAUDE_PRIVATE_MCP"; then
      log-warning "Some Claude MCP servers could not be configured"
    fi
  else
    log-info "Private Claude mcp.json not found, skipping: $CLAUDE_PRIVATE_MCP"
  fi
}

setup-agents() {
  log-info "Setting up agent instruction files..."

  # Always rebuild first (fast, idempotent).
  if ! "$DOTFILES_ROOT/scripts/agents/build-agents.sh"; then
    log-error "Failed to build agent context files"
    return 1
  fi

  setup-rovo
  setup-claude

  # Future targets follow the same pattern: add a setup-<tool> function, e.g.
  #   link-agent-path "$BUILD_DIR/cursor.md" "$HOME/.cursor/rules/00-shared-agents.mdc"

  log-success "Agent instruction-file setup complete"
}

setup-agents
