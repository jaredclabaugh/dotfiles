#!/usr/bin/env bash
# Symlink this repo's files into place. The repo is the source of truth, so a
# later `git pull` updates the machine with no re-run.
#
#   ./install.sh --dry-run    print the plan, change nothing
#   ./install.sh
#
# Refuses to replace a real directory. Backs up a real file before replacing it.
# Leaves alone any target an overlay repo has already linked (see README).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY=0
[[ "${1:-}" == "--dry-run" ]] && DRY=1
TS="$(date +%Y%m%d-%H%M%S)"

case "$(uname -s)" in
  Darwin) VSCODE_USER="$HOME/Library/Application Support/Code/User"; GHOSTTY_OS=macos ;;
  *)      VSCODE_USER="$HOME/.config/Code/User"; GHOSTTY_OS=linux ;;
esac

# An overlay repo registers itself here. Targets already linked into it belong
# to the overlay, and this script does not take them back.
OVERLAY=""
[[ -L "$HOME/.config/dotfiles/overlay" ]] && OVERLAY="$(cd "$HOME/.config/dotfiles/overlay" && pwd -P)"

say() { printf '%s\n' "$*"; }
act() { if (( DRY )); then say "  would: $*"; else eval "$@"; fi; }

link() {  # link <repo-relative-source> <absolute-target>
  local src="$REPO/$1" dst="$2"
  [[ -e "$src" ]] || { say "SKIP  $1 (missing in repo)"; return; }

  if [[ -d "$dst" && ! -L "$dst" ]]; then
    say "BLOCK $dst is a real directory. Move it aside and re-run."
    return
  fi
  # Identity by inode, not by string: on a case-insensitive volume two
  # spellings of one path are the same file.
  if [[ -L "$dst" && "$dst" -ef "$src" ]]; then
    say "ok    $dst"
    return
  fi
  if [[ -n "$OVERLAY" && -L "$dst" ]]; then
    local target
    target="$(readlink "$dst")"
    if [[ "$target" == "$OVERLAY"/* ]]; then
      say "overlay $dst"
      return
    fi
  fi

  act "mkdir -p \"\$(dirname \"$dst\")\""
  if [[ -e "$dst" || -L "$dst" ]]; then
    say "BACKUP $dst -> $dst.bak.$TS"
    act "mv \"$dst\" \"$dst.bak.$TS\""
  fi
  say "LINK  $dst -> $1"
  act "ln -s \"$src\" \"$dst\""
}

say "repo: $REPO"
[[ -n "$OVERLAY" ]] && say "overlay: $OVERLAY"
(( DRY )) && say "(dry run: nothing will change)"
say

link home/zshrc                 "$HOME/.zshrc"
link home/zprofile              "$HOME/.zprofile"
link home/gitconfig             "$HOME/.gitconfig"
link home/vimrc                 "$HOME/.vimrc"
link zsh/worktree.zsh           "$HOME/.zsh/worktree.zsh"
link config/git/ignore          "$HOME/.config/git/ignore"
link config/git/identity        "$HOME/.config/git/identity"
link ghostty/config             "$HOME/.config/ghostty/config"
link ghostty/$GHOSTTY_OS.conf   "$HOME/.config/ghostty/os.conf"
link nvim                       "$HOME/.config/nvim"
link ipython/00-autoreload.py   "$HOME/.ipython/profile_default/startup/00-autoreload.py"
link claude/settings.json       "$HOME/.claude/settings.json"
link claude/CLAUDE.md           "$HOME/.claude/CLAUDE.md"
link vscode/settings.json       "$VSCODE_USER/settings.json"

say
say "Done. Restart the terminal, and reload the VS Code window."
