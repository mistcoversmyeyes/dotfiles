# Managed configuration editing. Loaded again by source ~/.zshrc to refresh data.
# Helpers return arrays through the caller's local reply (Zsh dynamic scope).
typeset -g _config_edit_registry_file=${_config_edit_registry_file:-$HOME/.config/config-edit/registry.zsh}
typeset -ga _config_edit_registry
typeset -gi _config_edit_ready=${_config_edit_ready:-0}

_config_edit_reload_registry() {
  emulate -L zsh
  local i
  unset _config_edit_entries
  if [[ ! -r $_config_edit_registry_file ]] || ! source "$_config_edit_registry_file"; then
    print -u2 -r -- "config: cannot read registry: $_config_edit_registry_file"
    return 2
  fi
  if [[ ${parameters[_config_edit_entries]} != array* ]] || (( ${#_config_edit_entries} % 2 )); then
    print -u2 'config: registry must declare an array of tool/path pairs'
    return 2
  fi
  for ((i=1; i<=${#_config_edit_entries}; i+=2)); do
    if [[ -z $_config_edit_entries[i] || -z $_config_edit_entries[i+1] || $_config_edit_entries[i] == reload ]]; then
      print -u2 'config: registry has an empty field or reserved tool name (reload)'
      return 2
    fi
  done
  _config_edit_registry=("${_config_edit_entries[@]}")
  _config_edit_ready=1
}

_config_edit_tools() {
  emulate -L zsh
  reply=()
  (( _config_edit_ready )) || { print -u2 'config: registry is not ready; use config reload'; return 2; }
  local i tool
  local -A seen
  for ((i=1; i<=${#_config_edit_registry}; i+=2)); do
    tool=$_config_edit_registry[i]
    [[ -n ${seen[$tool]} ]] && continue
    seen[$tool]=1
    reply+=("$tool")
  done
  return 0
}

_config_edit_registered_paths() {
  emulate -L zsh
  reply=()
  (( _config_edit_ready )) || { print -u2 'config: registry is not ready; use config reload'; return 2; }
  local i
  for ((i=1; i<=${#_config_edit_registry}; i+=2)); do
    [[ $_config_edit_registry[i] == "$1" ]] && reply+=("$_config_edit_registry[i+1]")
  done
  (( ${#reply} )) || { print -u2 -r -- "config: unknown tool: $1"; return 2; }
  return 0
}

_config_edit_candidates() {
  emulate -L zsh
  _config_edit_registered_paths "$1" || return $?
  local -a registered=("${reply[@]}") expanded targets
  local item target raw
  local -A seen
  reply=()
  for item in "${registered[@]}"; do
    if [[ $item == */ ]]; then
      raw=$(command chezmoi managed --include=files,symlinks --path-style=absolute --nul-path-separator "$item") || return $?
      expanded=("${(@0)raw}")
    else
      expanded=("$item")
    fi
    for target in "${expanded[@]}"; do
      [[ -z $target || -n ${seen[$target]} ]] && continue
      seen[$target]=1
      targets+=("$target")
    done
  done
  reply=("${targets[@]}")
  (( ${#reply} )) || { print -u2 'config: no managed configuration files'; return 2; }
  return 0
}

_config_edit_choose_targets() {
  emulate -L zsh
  setopt localoptions pipefail
  reply=()
  (( $# )) || return 2
  if (( $# == 1 )); then reply=("$1"); return 0; fi
  [[ -t 0 && -t 1 ]] || { print -u2 'config: multiple files require an interactive terminal'; return 2; }
  (( $+commands[fzf] )) || { print -u2 'config: fzf is required to choose multiple files'; return 127; }
  local -a targets=("$@") rows chosen
  local i raw row id count=$#
  local -A seen
  for ((i=1; i<=$#; i++)); do
    # Quoting makes embedded newlines/tabs readable; output paths come from IDs.
    rows+=("$i"$'\t'"${(q)targets[i]}")
  done
  raw=$(printf '%s\0' "${rows[@]}" | FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= command fzf \
    --multi --layout=reverse --read0 --print0 --delimiter=$'\t' --with-nth=2.. \
    --bind='enter:accept,tab:toggle+down,shift-tab:toggle+up,esc:abort,ctrl-c:abort' \
    --prompt='config> ') || return $?
  for row in "${(@0)raw}"; do
    [[ -z $row ]] && continue
    id=${row%%$'\t'*}
    [[ $id =~ '^[1-9][0-9]*$' && ${#id} -le ${#count} ]] || return 2
    (( id <= ${#targets} )) || return 2
    [[ -n ${seen[$id]} ]] && continue
    seen[$id]=1
    chosen+=("$targets[id]")
  done
  (( ${#chosen} )) || { print -u2 'config: picker returned no valid files'; return 2; }
  reply=("${chosen[@]}")
}

config() {
  emulate -L zsh
  local tool=${1:-}
  local -a reply selected
  case $tool in
    ''|-h|--help)
      print 'Usage: config <tool> [chezmoi edit options...]'
      print '       config reload'
      _config_edit_tools || return $?
      print -rl -- "${reply[@]}" reload
      return 0 ;;
    reload)
      shift
      if (( $# == 0 )); then _config_edit_reload_registry; return $?; fi
      if (( $# == 1 )) && [[ $1 == --help || $1 == -h ]]; then
        print 'config reload: read deployed registry and replace the current shell snapshot'
        return 0
      fi
      print -u2 'config reload takes no editing options'
      return 2 ;;
  esac
  shift
  _config_edit_registered_paths "$tool" || return $?
  # Only the standalone help spelling belongs to this wrapper. In other argv
  # positions --help/-h can be an option's value; native parsing owns those.
  if (( $# == 1 )) && [[ $1 == --help || $1 == -h ]]; then
    print -r -- "Registered paths for $tool:"
    print -rl -- "${reply[@]}"
    command chezmoi edit "$@"
    return $?
  fi
  _config_edit_candidates "$tool" || return $?
  _config_edit_choose_targets "${reply[@]}" || return $?
  selected=("${reply[@]}")
  command chezmoi edit "${selected[@]}" "$@"
}

# A failed initial read must not stop the rest of the shell's initialization.
_config_edit_reload_registry || :
