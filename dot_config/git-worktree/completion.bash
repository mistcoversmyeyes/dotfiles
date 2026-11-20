# Preserve Git's completion service and its lazy loader; extend only worktree cd.
declare -F __cgw_parse >/dev/null || return 1

__cgw_bash_capture_native() {
    local cgw_spec cgw_function
    cgw_spec=$(complete -p git 2>/dev/null) || return 1
    [[ $cgw_spec =~ [[:space:]]-F[[:space:]]+([^[:space:]]+) ]] || return 1
    cgw_function=${BASH_REMATCH[1]}
    [[ $cgw_function != __cgw_complete_bash ]] || return 1
    declare -F "$cgw_function" >/dev/null || return 1
    __CGW_BASH_NATIVE_FUNCTION=$cgw_function
    __CGW_BASH_NATIVE_SPEC=$cgw_spec
}

__cgw_bash_register() {
    if [[ -n ${__CGW_BASH_NATIVE_SPEC-} ]]; then
        # complete -p emits trusted shell-quoted registration code, not user argv.
        eval "${__CGW_BASH_NATIVE_SPEC/ -F $__CGW_BASH_NATIVE_FUNCTION/ -F __cgw_complete_bash}"
    else
        complete -o bashdefault -o default -o nospace -F __cgw_complete_bash git
    fi
}

__cgw_bash_ensure_native() {
    if [[ -n ${__CGW_BASH_NATIVE_FUNCTION-} ]] && declare -F "$__CGW_BASH_NATIVE_FUNCTION" >/dev/null; then
        return 0
    fi
    if declare -F _completion_loader >/dev/null; then
        _completion_loader git >/dev/null 2>&1 || :
        __cgw_bash_capture_native || :
    fi
    if [[ -z ${__CGW_BASH_NATIVE_FUNCTION-} ]]; then
        local cgw_file
        for cgw_file in /usr/share/bash-completion/completions/git /usr/share/git/completion/git-completion.bash; do
            if [[ -r $cgw_file ]]; then
                # shellcheck disable=SC1090
                source "$cgw_file"
                __cgw_bash_capture_native || :
                break
            fi
        done
    fi
    __cgw_bash_register
    [[ -n ${__CGW_BASH_NATIVE_FUNCTION-} ]]
}

__cgw_complete_bash() {
    __cgw_bash_ensure_native || return 1
    local -a words=() cgw_prefix=() cgw_words=()
    local cword=0 cgw_command=0 cgw_index cgw_root cgw_hash cgw_label cgw_cur
    if declare -F _get_comp_words_by_ref >/dev/null; then
        _get_comp_words_by_ref -n =: words cword
    else
        words=("${COMP_WORDS[@]}")
        cword=$COMP_CWORD
    fi
    cgw_words=("${words[@]}")
    if declare -F __git_dequote >/dev/null; then
        local dequoted_word cgw_word_index
        for cgw_word_index in "${!words[@]}"; do
            __git_dequote "${words[cgw_word_index]}"
            cgw_words[cgw_word_index]=$dequoted_word
        done
    fi
    cgw_cur=${cgw_words[cword]-}
    if ! __cgw_parse "${cgw_words[@]:1}"; then
        "$__CGW_BASH_NATIVE_FUNCTION" "$@"
        return $?
    fi
    cgw_index=$((cgw_command + 1))
    if [[ ${cgw_words[cgw_index]-} == worktree && ${cgw_words[cgw_index+1]-} == cd ]]; then
        COMPREPLY=()
        compopt +o default +o bashdefault -o filenames +o nospace 2>/dev/null || :
        [[ $cword -eq $((cgw_index + 2)) ]] || return 0
        while IFS= read -r -d '' cgw_root; do
            IFS= read -r -d '' cgw_hash || break
            IFS= read -r -d '' cgw_label || break
            [[ $cgw_root == "$cgw_cur"* ]] && COMPREPLY+=("$cgw_root")
        done < <(command python3 "$__CGW_DIR/worktrees.py" records "${#cgw_prefix[@]}" "${cgw_prefix[@]}" 2>/dev/null)
    else
        "$__CGW_BASH_NATIVE_FUNCTION" "$@"
        if [[ ${cgw_words[cgw_index]-} == worktree && $cword -eq $((cgw_index + 1)) && cd == "$cgw_cur"* ]]; then
            COMPREPLY+=('cd ')
        fi
    fi
    return 0
}

if ! __cgw_bash_capture_native; then
    __cgw_registration=$(complete -p git 2>/dev/null) || __cgw_registration=''
    if [[ -n $__cgw_registration && $__cgw_registration != *' -F __cgw_complete_bash '* ]]; then
        printf '%s\n' 'git worktree cd: keeping unsupported existing Git completion registration unchanged' >&2
        unset __cgw_registration
        return 1
    fi
    unset __cgw_registration
fi
__cgw_bash_register

# ble.sh supports independent candidate data and display text. Keep the user's
# menu style: augment each item's display suffix, never its INSERT value.
if [[ -n ${BLE_VERSION-} && ${__CGW_BLE_INSTALLED-} != 1 ]]; then
    if declare -F ble/cmdinfo/complete:git >/dev/null; then
        __cgw_definition=$(declare -f ble/cmdinfo/complete:git)
        eval "${__cgw_definition/ble\/cmdinfo\/complete:git/__cgw_ble_native}"
        unset __cgw_definition
    fi
    function ble/complete/action:cgw/initialize { ble/complete/action:word/initialize; }
    function ble/complete/action:cgw/complete { ble/complete/action:word/complete; }
    # ble.sh supplies these dynamically scoped inputs/outputs to its callbacks.
    # shellcheck disable=SC2154,SC2034
    function ble/complete/action:cgw/init-menu-item {
        [[ $bleopt_complete_menu_style == desc* ]] || suffix="  $DATA"
    }
    # shellcheck disable=SC2034
    function ble/complete/action:cgw/get-desc { desc=$DATA; }
    __cgw_ble_fallback() {
        if declare -F __cgw_ble_native >/dev/null; then
            __cgw_ble_native "$@"
        else
            __cgw_bash_ensure_native || return 1
            ble/complete/progcomp/.compgen "$@"
        fi
    }
    # shellcheck disable=SC2154
    function ble/cmdinfo/complete:git {
        local -a cgw_tokens=() cgw_prefix=()
        local cgw_command=0 cgw_index cgw_token cgw_root cgw_hash cgw_label ret
        for cgw_token in "${comp_words[@]:1}"; do
            ble/syntax:bash/simple-word/eval "$cgw_token" noglob || { __cgw_ble_fallback "$@"; return; }
            cgw_tokens+=("${ret[@]}")
        done
        __cgw_parse "${cgw_tokens[@]}" || { __cgw_ble_fallback "$@"; return; }
        cgw_index=$cgw_command
        if [[ ${cgw_tokens[cgw_index]-} != worktree || ${cgw_tokens[cgw_index+1]-} != cd ]]; then
            __cgw_ble_fallback "$@"
            return
        fi
        [[ $comp_cword -eq $((cgw_index + 3)) ]] || return 0
        local action=cgw "${_ble_complete_yield_varnames[@]/%/=}"
        ble/complete/cand/yield.initialize "$action"
        while IFS= read -r -d '' cgw_root; do
            IFS= read -r -d '' cgw_hash || break
            IFS= read -r -d '' cgw_label || break
            [[ $cgw_root == "$COMPV"* ]] && ble/complete/cand/yield "$action" "$cgw_root" "$cgw_hash $cgw_label"
        done < <(command python3 "$__CGW_DIR/worktrees.py" records "${#cgw_prefix[@]}" "${cgw_prefix[@]}" 2>/dev/null)
        return 0
    }
    __CGW_BLE_INSTALLED=1
fi
return 0
