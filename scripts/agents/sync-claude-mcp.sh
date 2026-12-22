#!/usr/bin/env bash

# Claude Code MCP-server sync
# Registers every server in a declarative mcp.json as a user-scope Claude Code
# MCP server.
#
# Claude Code stores user-scope servers inside ~/.claude.json, alongside
# per-project runtime state, so that file can't be symlinked the way Rovo's
# mcp.json is. This script applies the servers through the `claude` CLI instead.
#
# Adds and updates only: a server missing from the source file is left alone.
#
# Usage:
#   ./scripts/agents/sync-claude-mcp.sh <path/to/mcp.json>

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

source "$DOTFILES_ROOT/scripts/utils/logging.sh"

CLAUDE_STATE="$HOME/.claude.json"

# Claude fills in these defaults when it stores a stdio server, so apply the
# same ones before comparing the source with what is already registered.
JQ_NORMALIZE='if has("command") then {type: "stdio", env: {}} + . else . end'

# Echo the stored definition of a user-scope server, or "null" if absent.
current_server() {
  local name="$1"
  if [[ -f "$CLAUDE_STATE" ]]; then
    jq -c --arg name "$name" '.mcpServers[$name] // null' "$CLAUDE_STATE"
  else
    echo "null"
  fi
}

sync_server() {
  local source_file="$1" name="$2" desired current
  desired="$(jq -c --arg name "$name" ".mcpServers[\$name] | $JQ_NORMALIZE" "$source_file")"
  current="$(current_server "$name")"

  if jq -en --argjson a "$desired" --argjson b "$current" '$a == $b' >/dev/null; then
    log-info "Already configured: $name"
    return 0
  fi

  if [[ "$current" != "null" ]]; then
    claude mcp remove --scope user "$name" >/dev/null
  fi

  if claude mcp add-json --scope user "$name" "$desired" >/dev/null; then
    log-success "Configured Claude MCP server: $name"
  else
    log-error "Failed to configure Claude MCP server: $name"
    return 1
  fi
}

main() {
  local source_file="${1:-}"

  if [[ -z "$source_file" ]]; then
    log-error "Usage: sync-claude-mcp.sh <path/to/mcp.json>"
    return 1
  fi

  if [[ ! -f "$source_file" ]]; then
    log-warning "Claude MCP source missing, skipping: $source_file"
    return 0
  fi

  local tool
  for tool in claude jq; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      log-warning "$tool not found, skipping Claude MCP sync"
      return 0
    fi
  done

  local name failed=0
  while IFS= read -r name; do
    [[ -n "$name" ]] || continue
    sync_server "$source_file" "$name" || failed=1
  done < <(jq -r '.mcpServers // {} | keys[]' "$source_file")

  return "$failed"
}

main "$@"
