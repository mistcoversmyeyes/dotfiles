# Each pair is a tool name and a managed target. A trailing / denotes a directory.
# After deploying changes, run config reload (or source ~/.zshrc).
typeset -ga _config_edit_entries=(
  ssh "$HOME/.ssh/config"
  ssh "$HOME/.config/1Password/ssh/"
  zsh "$HOME/.zshrc"
  zsh "$HOME/.p10k.zsh"
  zsh "$ZSH_CUSTOM/config/config.zsh"
  registry "$HOME/.config/config-edit/registry.zsh"
)
