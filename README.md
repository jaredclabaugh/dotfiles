# dotfiles

Shell, git, Neovim, Ghostty and VS Code config for macOS and Ubuntu. The repo is
the source of truth and `install.sh` only creates symlinks, so after the first
install a `git pull` is all a machine needs.

## New machine

### Ubuntu

1. Install git and clone this repo:
   ```bash
   sudo apt-get update && sudo apt-get install -y git
   mkdir -p ~/Projects && git clone https://github.com/jaredclabaugh/dotfiles.git ~/Projects/dotfiles
   ```
2. NVIDIA driver, then reboot:
   ```bash
   sudo ubuntu-drivers install
   sudo reboot
   ```
   Check with `nvidia-smi`.
3. VS Code: download the `.deb` from code.visualstudio.com and install it with
   `sudo apt install ./code_*.deb`. It adds Microsoft's apt repo, so later
   updates come through `apt upgrade`. Do this before step 4 so the Brewfile can
   install the vim extension.
4. Run the bootstrap. It installs `linux/apt-packages.txt`, Homebrew, the
   Brewfile, switches the login shell to zsh and links the config:
   ```bash
   cd ~/Projects/dotfiles && ./bootstrap.sh
   ```
   Log out and back in before installing anything else, so installers see
   zsh (see "Shell: zsh everywhere" below).
5. Ghostty: check ghostty.org/docs/install/binary first. If it is in the
   Ubuntu archive for this release, `sudo apt install ghostty`; otherwise use
   the snap or the community `.deb` listed there.
6. Font: download `JetBrainsMono.zip` from the latest release at
   github.com/ryanoasis/nerd-fonts/releases, then
   ```bash
   mkdir -p ~/.local/share/fonts && unzip JetBrainsMono.zip -d ~/.local/share/fonts/JetBrainsMono
   fc-cache -f
   ```
7. Ollama: `curl -fsSL https://ollama.com/install.sh | sh` (sets up GPU support
   and the systemd service).
8. Continue with **Both** below.

Optional, when needed:

- **CUDA toolkit**, only to compile GPU code (building llama.cpp or flash-attn
  from source). PyTorch wheels bundle their own CUDA runtime and need only the
  driver. Use NVIDIA's apt repo instructions for the current Ubuntu release.
- **Docker with GPU access**: Docker's apt repo, then NVIDIA Container Toolkit.

Notes for Ubuntu 26.04 LTS (confirmed on the first install, 26.04.1):

- **Ghostty is in the Ubuntu archive** (1.3.0), so step 5 is just
  `sudo apt install ghostty`. No snap or community `.deb` needed.
- **No frosted glass under GNOME.** The session is Wayland-only, and GNOME
  honours Ghostty's `background-opacity` but not `background-blur` (blur needs
  KDE). `ghostty/linux.conf` sets `background-opacity` to 0.98 (macOS keeps
  0.88): without blur, a lower value is just clear glass, which hurts
  legibility.
- **`xclip` is redundant on Wayland.** `wl-clipboard` is what nvim's
  clipboard uses there. `xclip` stays in `linux/apt-packages.txt` only for an
  X11 session.
- **Rust `sudo` and coreutils.** 26.04 ships sudo-rs and the uutils coreutils
  (`ls` is uutils; `cp` is still GNU). The bootstrap ran cleanly on them, but
  if a future step fails with an unexpected option error, suspect these
  first. One known quirk: uutils `tail -5` is rejected, use `tail -n 5`.
- **Python:** the system Python is 3.14 and Homebrew's is 3.15. Run
  `uv python install` so projects get a uv-managed interpreter instead of
  either of those.
- **Order matters.** Install VS Code (step 3) before running the bootstrap, or
  the Brewfile's vim-extension line fails. That is harmless: re-run
  `brew bundle` once `code` is on PATH.
- **The Claude installer appends a `PATH` line to `~/.bashrc`.** Harmless:
  `home/zshrc` already puts `~/.local/bin` on PATH.

### macOS

1. Install Homebrew from an admin account. It asks for your password, and
   installs the Xcode command line tools (git and compilers) if they are missing:
   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```
   Do this before the bootstrap, whose own Homebrew install cannot prompt for a
   password. Skip the installer's "Next steps" about PATH: `home/zprofile`
   handles it.
2. Clone this repo:
   ```bash
   mkdir -p ~/Projects && git clone https://github.com/jaredclabaugh/dotfiles.git ~/Projects/dotfiles
   ```
3. `cd ~/Projects/dotfiles && ./bootstrap.sh`. It installs everything in the
   Brewfile, including Ghostty, VS Code and the font, then links the config. If
   the vscode line fails because `code` is not on PATH yet, open VS Code once,
   run "Shell Command: Install 'code' command in PATH", and re-run
   `brew bundle`.
4. Continue with **Both** below.

### Both

1. `gh auth login` (git uses `gh` for GitHub credentials).
2. Open `nvim` once so lazy.nvim installs the plugins, then install the
   language servers and formatters:
   ```
   :MasonInstall basedpyright ruff lua-language-server stylua json-lsp yaml-language-server
   ```
3. Python is `uv`: `uv python install`, and per project `uv init` / `uv sync`.
   The nvim Python REPL (`<leader>sr` in a `.py` file) uses the project's
   `.venv`, so add ipython there with `uv add --dev ipython`.
4. Optional, Rust (personal machines; everything here is inert without it):
   ```bash
   curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path -c rust-analyzer
   ```
   `--no-modify-path` keeps the installer out of `~/.bashrc` and `~/.profile`;
   `home/zshrc` adds `~/.cargo/bin` to PATH when it exists. The default profile
   includes clippy and rustfmt, and nvim uses the rustup `rust-analyzer`
   (clippy as the check, `<leader>cf` runs rustfmt). Needs `build-essential`
   for the linker. Update with `rustup update`.
5. Optional, Claude Code: `curl -fsSL https://claude.ai/install.sh | bash`. Its
   settings and global instructions are already linked from
   `claude/settings.json` and `claude/CLAUDE.md`.

## Shell: zsh everywhere

zsh is the login shell on every machine, including Ubuntu, which defaults to
bash. `bootstrap.sh` switches it with `chsh`, and it takes effect at the next
login.

Installers decide which file to edit by reading `$SHELL`, which comes from the
login shell. So:

- **Install things only after logging back in from the bootstrap.** Before
  that, `$SHELL` still says bash, and installers write their setup to
  `~/.bashrc` or `~/.profile`, which zsh never reads. Check with
  `echo $SHELL`: it should end in `zsh`.
- **Some installers write to the bash files regardless.** If a newly
  installed tool is "command not found" in a new terminal, look at the end of
  `~/.bashrc` and `~/.profile` for what it added. Move the line to
  `~/.zshrc.local` if it is for this machine only, or into `home/zshrc` if
  every machine should have it.
- Ubuntu's own `~/.bashrc` and `~/.profile` are left alone. Nothing here reads
  them.

## Layout

| Path | Links to |
|---|---|
| `home/zshrc` | `~/.zshrc` |
| `home/zprofile` | `~/.zprofile` |
| `home/gitconfig` | `~/.gitconfig` |
| `home/vimrc` | `~/.vimrc` (VS Code's vim mode reads it too) |
| `zsh/worktree.zsh` | `~/.zsh/worktree.zsh` |
| `config/git/ignore` | `~/.config/git/ignore` |
| `config/git/identity` | `~/.config/git/identity` |
| `ghostty/config` | `~/.config/ghostty/config` |
| `ghostty/macos.conf` or `ghostty/linux.conf` | `~/.config/ghostty/os.conf` (window size, opacity, font size per OS) |
| `nvim/` | `~/.config/nvim` |
| `ipython/00-autoreload.py` | `~/.ipython/profile_default/startup/` |
| `claude/settings.json` | `~/.claude/settings.json` |
| `claude/CLAUDE.md` | `~/.claude/CLAUDE.md` |
| `vscode/settings.json` | VS Code user `settings.json` (macOS or Linux path) |

Not linked: `Brewfile` (read by `brew bundle`), `linux/apt-packages.txt` (read
by `bootstrap.sh`).

`install.sh --dry-run` prints the plan without changing anything. It refuses
to replace a real directory, backs up a real file it replaces to
`<path>.bak.<timestamp>`, and reports links that are already correct as `ok`.

## Git identity

Commits use the GitHub noreply address in `config/git/identity`, so no real
email is published. GitHub's "Keep my email addresses private" and "Block
command line pushes that expose my email" settings are on for this account.

## Overlays: machine-specific additions

A second, private repo can add to this one on a particular machine without
this repo knowing what it adds. The hooks:

| Hook | How an overlay uses it |
|---|---|
| `~/.config/zsh/conf.d/*.zsh` | sourced by `zshrc`, in name order, before direnv |
| `~/.zshrc.local` | sourced by `zshrc`; for secrets, never committed |
| `~/.gitconfig.local` | included last by `gitconfig`, so it can override the email |
| `~/.config/nvim-overlay/lua/overlay/` | `init.lua` runs first and fills the slots in `nvim/lua/config/ext.lua`; `plugins/` specs are imported after this repo's |
| `~/.config/dotfiles/overlay` | symlink to the overlay repo; `install.sh` leaves alone any target already linked into it |

Claude Code and VS Code settings cannot include a second file, so an overlay
that needs different ones replaces the whole file: it links its own copy, and
`install.sh` here then reports that target as `overlay` and leaves it.

## Neovim

Built for nvim 0.12, which configures LSP natively through `vim.lsp.config()`
and `vim.lsp.enable()`. `nvim-lspconfig` is on the runtimepath only to supply
the per-server data those read, and mason installs the servers.

**The colorscheme is transparent, and that is the point.** `ghostty/config`
runs a translucent `background-opacity` (0.88 on macOS with blur, 0.98 on
Linux without) and `background-blur = 40`. An
opaque colorscheme would paint over that, so going in and out of nvim would look like
switching applications. `github_dark_default` is generated from the same GitHub
Primer palette as the Ghostty theme, so the match is exact. Floats and the
completion menu keep an opaque background on purpose: a transparent float over
glass is unreadable.

**REPL.** `iron.nvim` runs ipython in a real split (not a float, so `<C-w>j`
reaches it) and sends code from the buffer. `config/repl_gate.lua` waits for
the REPL's prompt before the first send, because bytes written to a REPL that
has not switched its pty to raw mode yet are silently swallowed. `<leader>sj`
jumps into the REPL in insert mode; `<Esc><Esc>` gets back out.

**Python interpreter** (`config/python.lua`), shared by the REPL and
basedpyright so they never disagree: an activated virtualenv, then a non-base
conda env, then the nearest project `.venv`, then an overlay's fallback, then
`python3` on PATH.

Nothing formats on save. `<leader>cf` formats, `<leader>cl` lints.

## Not in this repo

Helix, tmux and WezTerm were all tried and dropped. Do not reinstall them
by reflex.
