# Claude's op calls sign in as the owner, through the 1Password CLI beta

- Status: accepted
- Date: 2026-12-08
- Supersedes: [ADR 0003](0003-claude-op-identity.md)

## Context and Problem Statement

ADR 0003 routed Claude's `op` calls through `~/.claude/bin/op`, a shim that signed in as the
read-only `claude-agent` service account, because the desktop app approved one shell at a time and
Claude starts a shell per command. Its "Reopen when" named the fix: a desktop-app approval that
outlasts one shell.

1Password CLI beta 2.40.0-beta.02 does that on macOS: an agent's repeated `op` calls share one
desktop-app authorization. Tested on the personal Mac on 2026-12-08: 20 calls in a row took one
Touch ID on 2.45.0-beta.01 and 20 on stable 2.43.0, and calls from a subagent and a second Claude
session reused the same approval.

## Decision Drivers

- An agent never sees a secret value.
- No biometric prompt for routine reads.
- One identity, so nothing has to route calls by verb or retry on error text.
- Work's 1Password tooling makes the beta its local way too.

## Considered Options

1. Keep the shim and the service account (ADR 0003).
2. The owner for everything, through the desktop app, on the CLI beta.

## Decision Outcome

Option 2. Every `op` call signs in as the owner through the desktop app. The Mac installs
`1password-cli@beta`; the shim, the SessionStart hook that put it on PATH and the
`~/.config/claude-agent/.env` deny go. `op read` stays denied: a value still goes to its consumer
through `op run`.

Amended 2026-12-24: `op inject` is denied too. It prints the resolved values to stdout unless told
otherwise, which is what the `op read` deny is there to stop, and nothing in the owner's
repositories calls it.

### Consequences

- Good: one approval per unlock, for reads and writes alike, with no verb table or error-text retry.
- Good: one fewer credential: the `claude-agent` Environment and service account can be deleted.
- Bad: the CLI is a beta until 1Password ships the change in a stable release.
- Bad: Memnarch (CachyOS) loses the shim too. The shared approval is macOS-only, so `op` there asks
  on every call until 1Password brings it to Linux.
- The Brewfile's `1password-cli@beta` conflicts with `1password-cli`, and apply never uninstalls:
  a Mac that has the stable cask swaps it once by hand
  (`brew uninstall --cask 1password-cli && brew install --cask 1password-cli@beta`).

## Reopen when

- 1Password ships the shared approval in a stable release: move the Brewfile back to
  `1password-cli`.
- 1Password brings it to Linux, or Memnarch's per-call prompts get in the way.
- The beta regresses: approvals stop being shared, or it breaks `op run`.
- A consumer turns up that `op run` cannot serve and `op inject` can: name it, and narrow the deny.
