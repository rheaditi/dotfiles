#!/usr/bin/env bash

# SSH Configuration Setup Script
# Symlinks the dotfiles configs/ssh/config to ~/.ssh/config, and the private
# repo's ssh/config (work hosts + defaults) to ~/.ssh/config.private, which the
# public config pulls in with `Include config.private`.

# Source utility functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../utils/logging.sh"
source "$SCRIPT_DIR/../utils/file-operations.sh"
# Single source of truth for DIR_DOTFILES_PRIVATE.
source "$SCRIPT_DIR/../utils/paths.sh"

DOTFILES_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
CONFIG_DIR="$DOTFILES_ROOT/configs/ssh"
SSH_CONFIG="$CONFIG_DIR/config"
SSH_DIR="$HOME/.ssh"
SSH_CONFIG_DEST="$SSH_DIR/config"

PRIVATE_SSH_CONFIG="${DIR_DOTFILES_PRIVATE:-}/ssh/config"
PRIVATE_SSH_CONFIG_DEST="$SSH_DIR/config.private"

# Set up SSH config symlink
setup-ssh-config() {
  log-info "Setting up SSH config..."

  # Ensure ~/.ssh directory exists with correct permissions
  if [[ ! -d "$SSH_DIR" ]]; then
    log-info "Creating ~/.ssh directory..."
    mkdir -p "$SSH_DIR"
    chmod 700 "$SSH_DIR"
    log-success "Created ~/.ssh directory"
  fi

  # Check if symlink already points to the correct target
  if [[ -L "$SSH_CONFIG_DEST" ]] && [[ "$(readlink "$SSH_CONFIG_DEST")" == "$SSH_CONFIG" ]]; then
    log-already-exists "SSH config symlink already set up: $SSH_CONFIG_DEST -> $SSH_CONFIG"
    return 0
  fi

  # Backup existing config if it's a real file (not a symlink)
  if [[ -f "$SSH_CONFIG_DEST" && ! -L "$SSH_CONFIG_DEST" ]]; then
    backup-file "$SSH_CONFIG_DEST"
  fi

  # Create symlink
  ln -sf "$SSH_CONFIG" "$SSH_CONFIG_DEST"
  log-success "Created symlink: $SSH_CONFIG_DEST -> $SSH_CONFIG"
}

# Link the private repo's work SSH config, if the private repo is present.
setup-private-ssh-config() {
  if [[ ! -f "$PRIVATE_SSH_CONFIG" ]]; then
    log-info "Private SSH config not found, skipping: $PRIVATE_SSH_CONFIG"
    return 0
  fi

  if [[ -L "$PRIVATE_SSH_CONFIG_DEST" ]] && [[ "$(readlink "$PRIVATE_SSH_CONFIG_DEST")" == "$PRIVATE_SSH_CONFIG" ]]; then
    log-already-exists "Private SSH config already linked: $PRIVATE_SSH_CONFIG_DEST -> $PRIVATE_SSH_CONFIG"
    return 0
  fi

  if [[ -f "$PRIVATE_SSH_CONFIG_DEST" && ! -L "$PRIVATE_SSH_CONFIG_DEST" ]]; then
    backup-file "$PRIVATE_SSH_CONFIG_DEST"
  fi

  ln -sf "$PRIVATE_SSH_CONFIG" "$PRIVATE_SSH_CONFIG_DEST"
  log-success "Created symlink: $PRIVATE_SSH_CONFIG_DEST -> $PRIVATE_SSH_CONFIG"
}

# Main execution
setup-ssh-config && setup-private-ssh-config
