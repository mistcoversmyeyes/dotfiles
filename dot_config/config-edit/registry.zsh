# Each pair is a tool name and a managed target. A trailing / denotes a directory.
# After deploying changes, run config reload (or source ~/.zshrc).
# Register whole directories only when all their contents are configuration.
typeset -ga _config_edit_entries=(
  ssh "$HOME/.ssh/config"
  ssh "$HOME/.config/1Password/ssh/"

  zsh "$HOME/.zshrc"
  zsh "$HOME/.p10k.zsh"
  zsh "$ZSH_CUSTOM/config/config.zsh"
  bash "$HOME/.bashrc"
  profile "$HOME/.profile"

  git "$HOME/.gitconfig"
  git "$HOME/.config/git/"
  cargo "$HOME/.cargo/config.toml"
  conda "$HOME/.condarc"
  gdb "$HOME/.gdbinit"
  vim "$HOME/.vimrc"

  nvim "$HOME/.config/nvim/init.lua"
  nvim "$HOME/.config/nvim/.neoconf.json"
  nvim "$HOME/.config/nvim/lazyvim.json"
  nvim "$HOME/.config/nvim/stylua.toml"
  nvim "$HOME/.config/nvim/.gitignore"
  nvim "$HOME/.config/nvim/lua/"

  chezmoi "$HOME/.config/chezmoi/chezmoi.toml"
  gh "$HOME/.config/gh/config.yml"
  nix "$HOME/.config/nix/"
  herdr "$HOME/.config/herdr/config.toml"
  oh-my-posh "$HOME/.config/oh-my-posh/"
  opencode "$HOME/.config/opencode/opencode.json"
  opencode "$HOME/.config/opencode/package.json"
  systemd "$HOME/.config/systemd/user/1password.service"
  systemd "$HOME/.config/systemd/user/cc-switch.service"

  registry "$HOME/.config/config-edit/registry.zsh"
)
