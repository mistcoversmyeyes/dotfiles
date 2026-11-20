# Source from an interactive Bash or Zsh after user customizations.
# Ordinary Git stays on the command path; only worktree cd changes shell state.

if alias git >/dev/null 2>&1; then
    printf '%s\n' 'git worktree cd: conflict with existing git alias; integration not loaded' >&2
    return 1
fi
if typeset -f git >/dev/null 2>&1; then
    if [ "${__CGW_GIT_DEFINITION-}" = "$(typeset -f git)" ]; then
        return 0
    fi
    printf '%s\n' 'git worktree cd: conflict with existing git function; integration not loaded' >&2
    return 1
fi

if [ -n "${ZSH_VERSION-}" ]; then
    # shellcheck disable=SC2296
    __CGW_DIR=${(%):-%x}
else
    __CGW_DIR=${BASH_SOURCE[0]}
fi
__CGW_DIR=$(CDPATH='' builtin cd -- "$(dirname -- "$__CGW_DIR")" && pwd -P) || return 1

# Outputs into the caller's local cgw_prefix array and cgw_command integer.
# Never scan through unknown options or through -c/-C values looking for cd.
__cgw_parse() {
    cgw_prefix=()
    cgw_command=0
    while [ "$#" -gt 0 ]; do
        case "$1" in
            -C|-c)
                [ "$#" -ge 2 ] || return 1
                cgw_prefix+=("$1" "$2")
                cgw_command=$((cgw_command + 2))
                shift 2 ;;
            -p|-P|--paginate|--no-pager)
                cgw_prefix+=("$1")
                cgw_command=$((cgw_command + 1))
                shift ;;
            -*) return 1 ;;
            *) break ;;
        esac
    done
}

__cgw_usage() {
    printf '%s\n' 'usage: git [-C <directory>] [-c <key=value>] worktree cd <registered-worktree-root>'
}

function git {
    local -a cgw_original cgw_prefix
    local cgw_command=0 cgw_target
    cgw_original=("$@")
    if ! __cgw_parse "$@"; then
        command git "${cgw_original[@]}"
        return $?
    fi
    shift "$cgw_command"
    if [ "${1-}" != worktree ] || [ "${2-}" != cd ]; then
        command git "${cgw_original[@]}"
        return $?
    fi
    if [ "$#" -eq 3 ] && { [ "$3" = --help ] || [ "$3" = -h ]; }; then
        __cgw_usage
        return 0
    fi
    if [ "$#" -ne 3 ]; then
        __cgw_usage >&2
        return 2
    fi
    if ! command -v python3 >/dev/null 2>&1 || [ ! -r "$__CGW_DIR/worktrees.py" ]; then
        printf '%s\n' 'git worktree cd: Python 3 or worktrees.py is unavailable' >&2
        return 1
    fi
    # The helper emits a NUL-terminated path only after successful validation.
    # read therefore fails even when the process-substitution exit code is lost.
    IFS= read -r -d '' cgw_target < <(
        command python3 "$__CGW_DIR/worktrees.py" resolve "${#cgw_prefix[@]}" "${cgw_prefix[@]}" "$3"
    ) || return 1
    builtin cd -- "$cgw_target" || return
}
__CGW_GIT_DEFINITION=$(typeset -f git)
