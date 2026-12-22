# SSH Configuration

SSH client config symlinked to `~/.ssh/config` by `scripts/setup.ssh.sh`.

## Files

- **`config`** — the SSH client config: personal hosts plus an `Include` of the
  private work config.

## Public + private split

Personal hosts live in this repo. Work hosts, machine-managed includes and the
catch-all `Host *` default live in the **private** dotfiles repo
(`$DIR_DOTFILES_PRIVATE/ssh/config`). `scripts/setup.ssh.sh` symlinks that file
to `~/.ssh/config.private`, which the public config pulls in with
`Include config.private`. ssh silently ignores a missing include, so a
public-only checkout works without it.

| Host pattern | Identity file | Where it lives |
|---|---|---|
| `github.com` | `~/.ssh/id_ed25519_personal` | public `configs/ssh/config` |
| work hosts, `*` default | work key | private `ssh/config` |

All hosts use `AddKeysToAgent yes` and `UseKeychain yes` so passphrases are
stored in the macOS Keychain.

Order matters in `ssh_config`: the first value seen for an option wins, so the
personal block comes first and the private include (ending in `Host *`) comes
last. The `Match all` line before the `Include` ends the preceding `Host` block
so the include applies globally.

## Notes

- **`UseKeychain` is Apple-specific.** It only works with Apple's bundled
  `/usr/bin/ssh`. If a Homebrew `openssh` shadows it on `PATH`, you'll get
  `Bad configuration option: usekeychain`. Fix: `brew uninstall openssh` so
  `/usr/bin/ssh` wins (`which -a ssh` to check).
- **Devbox/RDE is skipped.** `scripts/setup.ssh.sh` does **not** symlink on a
  devbox — those are configured manually with machine-specific settings.
- Verify with `ssh -G github.com` and `ssh -G <work-host>`; check the
  `identityfile` lines.
