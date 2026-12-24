#!/bin/bash
# CachyOS: the Brewfile's CLIs and apps from pacman, or the AUR where Arch has no package, zsh as
# the login shell, and what Claude Code's sandbox and Claude desktop's Cowork need. Re-runs when
# this script changes; installs, never upgrades (that is `paru -Syu`, by hand: `pacman -Syu` alone
# skips the AUR packages below; upkeep says when updates wait, with pacman-contrib's checkupdates).
# Each step says what it does first.
set -euo pipefail
say() { printf 'cachyos: %s\n' "$*"; }
sudo -v

# Brewfile → pacman: gh is github-cli, Fira Code is ttf-fira-code, OrbStack is Docker's own
# engine, and Raycast is Plasma's KRunner (Alt+Space), already there. wl-clipboard and xdg-utils
# back the zshrc's pbcopy, pbpaste and open; without bubblewrap and socat Claude Code's sandbox
# cannot start, and commands run outside it. noTunes is the Mac's alone, and Tuple has no Linux build.
say "packages"
sudo pacman -S --needed --noconfirm \
  zsh git curl jq ripgrep fd fzf github-cli starship wl-clipboard xdg-utils unzip ttf-fira-code \
  ghostty obs-studio discord claude-desktop docker docker-buildx docker-compose slirp4netns \
  bubblewrap socat paru pacman-contrib

# What Memnarch's ~/.local/bin commands call: LACT (gpu-mode), Ollama on ROCm and Steam
# (memnarch-game-watch), kdialog (souls-launch), efibootmgr (reboot-to-windows). Each only when its
# command is missing, so a copy installed another way (Ollama's script, lact-git) is left alone.
say "Memnarch's command dependencies"
missing=()
for pair in lact:lact ollama:ollama-rocm steam:steam kdialog:kdialog efibootmgr:efibootmgr; do
  command -v "${pair%%:*}" > /dev/null || missing+=("${pair#*:}")
done
if ((${#missing[@]})); then sudo pacman -S --needed --noconfirm "${missing[@]}"; fi

# The AUR's, built by paru, which asks before it builds anything new. VS Code is Microsoft's build,
# as the Brewfile's cask is: Arch's `code` is Code-OSS, which can't install Microsoft's extensions,
# the Dev Containers one among them. The two conflict, so paru asks once to remove `code`.
say "AUR packages"
paru -S --needed 1password 1password-cli google-chrome slack-desktop google-cloud-cli ngrok \
  visual-studio-code-bin docker-rootless-extras

# Containers as OrbStack gives them on the Mac: the engine on demand, docker without sudo, and no
# root behind it. The docker group is root by another name, so the daemon is rootless Docker, the
# user's own, started by its socket; environment.d's DOCKER_HOST points every app at it.
say "Docker: rootless, on demand"
# Its user namespace maps 65536 subordinate IDs, the range Docker's docs give.
grep -qs "^$USER:" /etc/subuid || sudo usermod --add-subuids 231072-296607 "$USER"
grep -qs "^$USER:" /etc/subgid || sudo usermod --add-subgids 231072-296607 "$USER"
# A machine set up before this ran the system daemon with $USER in docker; both go. The group
# leaves at the next login.
sudo systemctl disable --now docker.service docker.socket
if grep -qw docker <<< "$(id -nG "$USER")"; then sudo gpasswd -d "$USER" docker; fi
systemctl --user enable --now docker.socket

# Cowork's VM talks over vhost-vsock, which only kvm members can open: the module at every boot,
# as Claude desktop's docs give it. Groups apply from the next login.
if [ ! -e /etc/modules-load.d/vhost_vsock.conf ]; then
  say "loading vhost_vsock at boot, for Cowork"
  echo vhost_vsock | sudo tee /etc/modules-load.d/vhost_vsock.conf > /dev/null
fi
sudo modprobe vhost_vsock || say "no vhost_vsock in this kernel; Cowork will say what it lacks"
if ! grep -qw kvm <<< "$(id -nG "$USER")"; then
  say "adding $USER to kvm, for Cowork"
  sudo usermod -aG kvm "$USER"
fi

zsh=$(command -v zsh)
if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$zsh" ]; then
  say "login shell: $zsh"
  sudo chsh -s "$zsh" "$USER"
fi
