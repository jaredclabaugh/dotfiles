#!/usr/bin/env bash
# Fresh-machine setup, safe to re-run. See README for the manual steps around it.
#
#   ./bootstrap.sh
#
# Ubuntu: apt system packages, then Homebrew. macOS: Homebrew.
# Both: Brewfile, zsh as the login shell, then install.sh.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"

say() { printf '\n==> %s\n' "$*"; }

if [[ "$OS" == "Linux" ]]; then
  say "apt packages (linux/apt-packages.txt)"
  sudo apt-get update
  grep -vE '^\s*(#|$)' "$REPO/linux/apt-packages.txt" | xargs sudo apt-get install -y
fi

BREW=""
for b in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  [[ -x "$b" ]] && BREW="$b"
done
if [[ -z "$BREW" ]]; then
  say "Homebrew"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  for b in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    [[ -x "$b" ]] && BREW="$b"
  done
fi
eval "$("$BREW" shellenv)"

say "Brewfile"
# A missing `code` CLI makes the vscode line fail; everything else still
# installs, so do not stop the script for it.
brew bundle --file="$REPO/Brewfile" || say "brew bundle reported failures (see above); re-run after fixing"

ZSH="$(command -v zsh)"
if [[ "${SHELL:-}" != "$ZSH" ]]; then
  say "Login shell -> $ZSH"
  if [[ "$OS" == "Linux" ]]; then
    chsh -s "$ZSH"
  else
    grep -qx "$ZSH" /etc/shells || echo "$ZSH" | sudo tee -a /etc/shells >/dev/null
    chsh -s "$ZSH"
  fi
fi

say "Symlinks"
"$REPO/install.sh"

say "Done. Log out and back in (for the shell change), then see README for the remaining manual steps."
