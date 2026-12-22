## Git & PR workflow

- Rebase, don't merge, when updating a branch (`pull.rebase=true`,
  `rebase.autoStash=true`). Keep history linear.
- Small, focused commits with clear messages. Imperative mood
  ("Add X", not "Added X"). Explain *why* in the body when it's not obvious.
- Use the [Conventional Commits](https://www.conventionalcommits.org/) format
  (`type(scope): subject`) for commit messages.
- When creating branches, unless otherwise specified, prefix with my initials
  `am/` and a short kebab-case description: `am/short-description`. Work repos
  add a ticket segment and may use a different workflow; see the work overlay
  for those rules.
- Don't perform git write operations (commit, push, merge, stash) unless I
  explicitly ask. Read operations are fine anytime.
- Clean up merged branches rather than letting them pile up.

## Review

- When reviewing or responding to reviewers, see the communication style below.
- Call out tradeoffs and risks explicitly rather than silently picking one.
