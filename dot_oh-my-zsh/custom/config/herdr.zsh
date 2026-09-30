# Herdr external subcommand dispatcher for interactive Zsh.
herdr() {
  if (( $# > 0 )); then
    local herdr_external="herdr-$1"
    if (( $+commands[$herdr_external] )); then
      shift
      command "$herdr_external" "$@"
      return $?
    fi
  fi
  command herdr "$@"
}
