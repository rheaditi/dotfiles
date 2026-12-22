#!/usr/bin/env bash

# git-subtree shim
# Some git builds (for example a managed install earlier on PATH) ship without
# the contrib `git subtree` command. Apple's git from the Command Line Tools
# includes it. git looks up `git-<subcommand>` on PATH, so when the active git
# lacks subtree and an Apple-signed /usr/bin/git provides it, this links the
# script into ~/.local/bin (added to PATH by configs/zsh/dotzshrc). The shim is
# removed again once the active git gains subtree, and nothing happens when no
# Apple-signed git is present.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../utils/logging.sh"
source "$SCRIPT_DIR/../utils/file-operations.sh"
source "$SCRIPT_DIR/../utils/environment.sh"

APPLE_GIT="/usr/bin/git"
SHIM_DIR="$HOME/.local/bin"
SHIM="$SHIM_DIR/git-subtree"

# Does the git first on PATH ship git-subtree in its own exec path? (Checked
# against the exec path, not PATH, so an existing shim doesn't mask the answer.)
active-git-has-subtree() {
  local exec_path
  exec_path="$(git --exec-path 2>/dev/null)" || return 1
  [[ -x "$exec_path/git-subtree" ]]
}

# Echo the path to Apple's git-subtree if /usr/bin/git is Apple-signed and has
# it; fail otherwise.
apple-git-subtree() {
  [[ -x "$APPLE_GIT" ]] || return 1
  codesign --verify -R='anchor apple' "$APPLE_GIT" >/dev/null 2>&1 || return 1
  local exec_path
  exec_path="$("$APPLE_GIT" --exec-path 2>/dev/null)" || return 1
  [[ -x "$exec_path/git-subtree" ]] || return 1
  printf '%s\n' "$exec_path/git-subtree"
}

setup-git-subtree-shim() {
  if ! is-macos; then
    log-info "Not macOS, skipping git-subtree shim"
    return 0
  fi

  if active-git-has-subtree; then
    if [[ -L "$SHIM" ]]; then
      rm -f "$SHIM"
      log-info "Active git provides subtree; removed stale shim $SHIM"
    else
      log-info "Active git provides subtree, no shim needed"
    fi
    return 0
  fi

  local src
  if ! src="$(apple-git-subtree)"; then
    log-warning "Active git ($(command -v git)) lacks 'subtree' and no Apple-signed git provides it; skipping shim"
    return 0
  fi

  mkdir -p "$SHIM_DIR"

  if [[ -L "$SHIM" && "$(readlink "$SHIM")" == "$src" ]]; then
    log-already-exists "git-subtree shim already linked: $SHIM -> $src"
    return 0
  fi

  # Back up a real file (not a symlink) before replacing it.
  if [[ -e "$SHIM" && ! -L "$SHIM" ]]; then
    backup-file "$SHIM"
  fi

  ln -sf "$src" "$SHIM"
  log-success "Linked git-subtree shim: $SHIM -> $src"

  if git subtree -h >/dev/null 2>&1; then
    log-info "'git subtree' now resolves via the shim"
  else
    log-warning "Shim linked, but 'git subtree' still fails. Is $SHIM_DIR on PATH?"
  fi
}

setup-git-subtree-shim
