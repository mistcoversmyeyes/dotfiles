# Load after the existing completion system (OMZ). Do not initialize or style it.
(( $+functions[compdef] )) && (( $+functions[__cgw_parse] )) || return 1
if [[ ${_comps[git]-} != __cgw_complete_zsh ]]; then
    __CGW_ZSH_NATIVE_COMPLETER=${_comps[git]-_git}
fi
autoload -Uz "$__CGW_ZSH_NATIVE_COMPLETER"

__cgw_complete_zsh() {
    local -a cgw_words=("${(@Q)words}")
    local -a cgw_prefix cgw_roots cgw_descriptions expl
    local cgw_command=0 cgw_index cgw_root cgw_hash cgw_label
    if ! __cgw_parse "${cgw_words[@]:1}"; then
        "$__CGW_ZSH_NATIVE_COMPLETER" "$@"
        return $?
    fi
    cgw_index=$((cgw_command + 2))
    if [[ ${cgw_words[cgw_index]-} == worktree && ${cgw_words[cgw_index+1]-} == cd ]]; then
        (( CURRENT == cgw_index + 2 )) || return 1
        while IFS= read -r -d '' cgw_root; do
            IFS= read -r -d '' cgw_hash || break
            IFS= read -r -d '' cgw_label || break
            cgw_roots+=("$cgw_root")
            # (V) makes path control characters printable only in the menu.
            cgw_descriptions+=("${(V)cgw_root}"$'\t'"$cgw_hash $cgw_label")
        done < <(command python3 "$__CGW_DIR/worktrees.py" records "${#cgw_prefix[@]}" "${cgw_prefix[@]}" 2>/dev/null)
        _wanted directories expl 'working tree' compadd -ld cgw_descriptions -S ' ' -f -M 'r:|/=* r:|=*' -a cgw_roots
    elif [[ ${cgw_words[cgw_index]-} == worktree && CURRENT -eq $((cgw_index + 1)) ]]; then
        "$__CGW_ZSH_NATIVE_COMPLETER" "$@"
        compadd -- cd
    else
        "$__CGW_ZSH_NATIVE_COMPLETER" "$@"
    fi
}
compdef __cgw_complete_zsh git
return 0
