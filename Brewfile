# Developer CLIs, the same on macOS and Linux. Install with `brew bundle`.
# On Linux the system layer (drivers, GUI apps) comes from apt instead; see
# linux/apt-packages.txt and the README.

brew "git"
brew "gh"
brew "neovim"
brew "uv"
brew "node"        # some nvim language servers (json, yaml) run on node
brew "cmake"       # builds telescope-fzf-native
brew "ripgrep"     # telescope live grep
brew "fd"          # telescope file finder
brew "direnv"
brew "shellcheck"
brew "fastfetch"
brew "hf"          # Hugging Face CLI

if OS.mac?
  # On Linux, ollama comes from its own install script, which sets up GPU
  # support and the systemd service (README).
  brew "ollama"

  cask "ghostty"
  cask "font-jetbrains-mono-nerd-font"
  cask "visual-studio-code"
  cask "firefox"
  cask "bitwarden"
  cask "obsidian"
end

# Installed through the `code` CLI, so VS Code has to be installed first. On
# Linux that is the apt step in the README.
vscode "vscodevim.vim"
vscode "rust-lang.rust-analyzer"

# Rust is deliberately not a brew formula: rustup comes from its own installer
# (see the README), which manages toolchains under ~/.cargo and ~/.rustup.
