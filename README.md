# dotFiles

Dotfiles for [alxjrvs](https://github.com/alxjrvs)'s three machines, a personal Mac, a work Mac
and Memnarch, a CachyOS desktop, managed by [chezmoi](https://www.chezmoi.io). `home/` is the source
state; `home/.chezmoiignore` decides what lands on which OS. Principles: [`CLAUDE.md`](CLAUDE.md).

## Fresh Mac

Run this, then open a new terminal (the applied `~/.zprofile` puts `gh` and `chezmoi` on PATH):

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b ~/.local/bin init --apply --use-builtin-git=true alxjrvs/dotFiles
```

```bash
gh auth login --scopes workflow && chezmoi apply
```

The first apply asks which Mac this is (personal or work), then for your password once, for
Homebrew. A Mac set up before the question existed answers it with `chezmoi init`. Anything that needs `gh auth login` lands on the second. The `workflow` scope lets a push change
`.github/workflows/`.

Between the two commands:

- Sign in to 1Password. Under Settings › Developer, turn on Use the SSH Agent and Integrate with
  1Password CLI. Commits sign through the agent.
- Run `claude` once to log in.
- Log out and back in once, for the keyboard defaults.

After the second, register the commit-signing key once. That needs `admin:ssh_signing_key`, a
scope that could mint Verified commits as you, so it is granted for this one command and dropped:

```bash
gh auth refresh -s admin:ssh_signing_key && chezmoi data | jq -r .signingKey | gh ssh-key add - --type signing && gh auth refresh -r admin:ssh_signing_key
```

## Fresh CachyOS

The same environment where Linux allows: zsh, the starship prompt, Ghostty, git signing through
1Password, mise, Claude Code and desktop, the Brewfile's apps from pacman and the AUR, and Caps Lock
as Control. `reboot-to-windows` and `reboot-to-bios` (also in the start menu, under System) restart
into the dual-booted Windows or the BIOS setup once. Memnarch's own commands land there too:
`gpu-mode` (the GPU's LACT profile), `memnarch-game-watch` (a user service that unloads Ollama's
models while a game runs) and `souls-launch` (a Steam launch option, set by full path, that offers Seamless Co-op). KRunner (Alt+Space) stands in for Raycast; noTunes, Tuple, OrbStack (rootless Docker instead)
and the extra Claude desktop apps are the Mac's alone. Bring the install current first, then the
same two commands as a Mac:

```bash
sudo pacman -Syu
```

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b ~/.local/bin init --apply --use-builtin-git=true alxjrvs/dotFiles
```

```bash
gh auth login --scopes workflow && chezmoi apply
```

The first apply asks for your password for pacman, and paru asks before it builds an AUR package.
It makes zsh the login shell, adds you to `kvm` and runs Docker rootless, as your own daemon, so
log out and back in after it.
Between the two commands, set up 1Password as on a Mac (Settings › Developer: the SSH agent and the
CLI integration); its agent socket is `~/.1password/agent.sock`. Then open the `claude-agent`
Environment in the app and connect a Local .env file at `~/.config/claude-agent/.env`, so Claude's
`op` calls read as the agent service account, as on the personal Mac
([ADR 0003](docs/adr/0003-claude-op-identity.md)). Upkeep is a systemd user timer;
a failure is a notification pointing at `~/.local/state/upkeep.log`.

To hack on this repo, clone it to `~/Code/dotFiles`; chezmoi keeps its own copy.

## Day to day

| | |
|---|---|
| change something | in a worktree: edit, `mise run lint`, `mise run apply-check`, commit, PR; an agent's `claude/` PR merges itself on green only if it stays on `agent-auto-merge.yml`'s allowlist |
| a PR landed | nothing: the nightly upkeep applies a main whose `lint` is green. `chezmoi update` for it now, or when upkeep skipped it: a red main, a file edited by hand (it names them), or no network |
| drift | `chezmoi verify` |
| upgrade | nightly: `mise run upkeep` upgrades, then applies main; a failure is a notification pointing at `~/Library/Logs/upkeep.log` (CachyOS: `~/.local/state/upkeep.log`, and `paru -Syu` for packages, with a notification when updates wait: `pacman -Syu` skips the AUR's, 1Password, Chrome and Slack among them). Apps update themselves |
| a pin | monthly: a Routine runs `/bump` ([`.claude/skills/bump`](.claude/skills/bump/SKILL.md)) |
| add a work org | one entry in `home/.chezmoidata.toml` |
| the repo settings | [`.github/gate.sh`](.github/gate.sh), run by the owner |

The Claude app keeps the Mac awake while a session works; closing the lid still sleeps it. On the
web, an expired claude.ai login stalls a session until the next `/login`.
A push that changes `.github/workflows/` needs the `workflow` scope; its rejection reads like
branch protection.

GitHub is the gate: `main` takes only squash-merged pull requests with the `lint` check green,
and push protection stops a secret before it lands. Agents act as you, through `gh` or any connector
available.

## Layout

```
.chezmoiroot            "home": the source state lives one directory down
mise.toml               this repo's pinned linters and its two checks, lint and apply-check
.github/                CI, apply-check.sh, gate.sh (the repo settings that are not files)
.claude/                this repo's Claude Code config: the verify and bump skills, and a web-session setup hook
docs/adr/               decisions that reversed an earlier one, and when to reopen them
home/                   what lands in ~  (dot_zshrc → ~/.zshrc, dot_config/… → ~/.config/…)
home/.chezmoiscripts/   machine setup: Homebrew, mise, launchd agents, macOS defaults, provisioning, apps, and one
                        Claude desktop app per extra account; on CachyOS, pacman, systemd units and Plasma
home/.chezmoitemplates/ the declared keys of ~/.claude/settings.json
home/dot_claude/        user-global Claude Code config and skills
home/.chezmoi*          chezmoi's own files: config template (which Mac), data (who and which orgs), what each OS
                        ignores and the remove list
```

## Forking

Use this template, or fork it to keep pulling upstream (then turn on its Actions, which GitHub
leaves off in a fork). Edit `home/.chezmoidata.toml`: who you are lives there alone, and lint fails
on your GitHub user anywhere else. Then run `.github/gate.sh` from your
clone, and the Fresh Mac command with your fork's name. The monthly bump is a Routine on your own
account: `/schedule` one whose prompt is `/bump`. Give it a cloud environment whose setup script is
`cd <repo dir> && CLAUDE_CODE_REMOTE=true CLAUDE_PROJECT_DIR=$PWD .claude/hooks/session-start.sh`,
so its VM snapshot holds the linters and chezmoi rather than building them on every run. Keep
LICENSE's copyright line; MIT requires it.

MIT — see [`LICENSE`](LICENSE).
