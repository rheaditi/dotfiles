#!/usr/bin/env bash

# Git Setup Orchestrator Script

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/utils/logging.sh"

log-info "Starting git setup..."

log-info "Step 1: Setting up git configuration..."
if "$SCRIPT_DIR/git/setup-git-config.sh"; then
  log-success "✓ Git configuration setup completed"
else
  log-error "✗ Git configuration setup failed"
  return 1
fi

log-info "Step 2: Setting up git-subtree shim (only if the active git lacks it)..."
if "$SCRIPT_DIR/git/setup-git-subtree-shim.sh"; then
  log-success "✓ git-subtree shim step completed"
else
  log-warning "✗ git-subtree shim step failed (continuing)"
fi

log-success "Git setup completed successfully!"
log-info "Next steps:"
log-info "  - Run 'git --no-pager config --list --show-origin' to verify configuration"
log-info "  - Run 'git subtree -h' to confirm subtree is available"
