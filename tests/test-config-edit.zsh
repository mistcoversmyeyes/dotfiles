#!/usr/bin/env zsh
# Boundary tests: removing snapshot validation, NUL transport or cancellation
# handling must fail these tests. External editors are replaced, not the core.
emulate -R zsh
setopt pipefail
zmodload zsh/zpty
zmodload zsh/zselect
repo_root=${0:A:h:h}
module=$repo_root/dot_oh-my-zsh/custom/config/config_edit.zsh
fail() { print -u2 -r -- "FAIL: $*"; exit 1; }
assert_eq() { [[ $1 == $2 ]] || fail "$3: expected <$1>, got <$2>"; }
assert_status() { local want=$1; shift; "$@"; local got=$?; assert_eq "$want" "$got" "status $*"; }
if [[ $1 == core ]]; then
  export CONFIG_EDIT_TEST_ROOT=$(mktemp -d)
  trap 'if (( ZSH_SUBSHELL == 0 )); then zpty -d suite 2>/dev/null; rm -rf -- "$CONFIG_EDIT_TEST_ROOT"; fi' EXIT
  zpty -b suite "exec zsh -f ${(q)${0:A}} core-child"
  for ((i=0; i<1000; i++)); do
    while zpty -r suite chunk; do print -rn -- "$chunk" >> "$CONFIG_EDIT_TEST_ROOT/tty-output"; done
    [[ -f $CONFIG_EDIT_TEST_ROOT/done ]] && break
    zselect -t 2
  done
  if [[ ! -f $CONFIG_EDIT_TEST_ROOT/done ]]; then
    [[ -f $CONFIG_EDIT_TEST_ROOT/output ]] && cat "$CONFIG_EDIT_TEST_ROOT/output"
    fail 'core PTY timeout'
  fi
  cat "$CONFIG_EDIT_TEST_ROOT/output" "$CONFIG_EDIT_TEST_ROOT/tty-output" 2>/dev/null
  exit "$(<$CONFIG_EDIT_TEST_ROOT/done)"
fi
[[ $1 == core-child ]] || fail 'expected core mode'
exec 2> "$CONFIG_EDIT_TEST_ROOT/output"
trap 'print -r -- $? > "$CONFIG_EDIT_TEST_ROOT/done"' EXIT
[[ -f $module ]] || fail 'config editing implementation missing'
task_root=$CONFIG_EDIT_TEST_ROOT
export task_root
mkdir -p "$task_root/bin" "$task_root/log"
cat > "$task_root/bin/chezmoi" <<'SH'
#!/bin/zsh
n=1; while [[ -e $task_root/log/chezmoi.$n ]]; do ((n++)); done
printf '%s\0' "$@" > "$task_root/log/chezmoi.$n"
if [[ $1 == managed ]]; then
  cat "$task_root/managed"
  exit ${MANAGED_STATUS:-0}
fi
[[ $2 == --help || $2 == -h ]] && print NATIVE_HELP
exit ${NATIVE_STATUS:-0}
SH
cat > "$task_root/bin/fzf" <<'SH'
#!/bin/zsh
n=1; while [[ -e $task_root/log/fzf.$n ]]; do ((n++)); done
printf '%s\0' "$@" > "$task_root/log/fzf.$n"
[[ -z $FZF_DEFAULT_OPTS && -z $FZF_DEFAULT_OPTS_FILE ]] || exit 91
cat > "$task_root/picker-input"
cat "$task_root/picker-output"
exit ${PICKER_STATUS:-0}
SH
chmod +x "$task_root/bin/chezmoi" "$task_root/bin/fzf"
export PATH="$task_root/bin:$PATH"
_config_edit_registry_file=$task_root/registry.zsh
local -a reply
registry() {
  print -r -- 'typeset -ga _config_edit_entries=(' > "$_config_edit_registry_file"
  local value
  for value in "$@"; do print -r -- "${(qqq)value}" >> "$_config_edit_registry_file"; done
  print ')' >> "$_config_edit_registry_file"
}
reset_logs() { rm -f -- "$task_root"/log/*(N); unset PICKER_STATUS NATIVE_STATUS MANAGED_STATUS; }
call_count() { local -a items=("$task_root"/log/$1.*(N)); print ${#items}; }
assert_argv() {
  local cmd=$1 index=$2 value; shift 2
  local -a actual=()
  while IFS= read -r -d '' value; do actual+=("$value"); done < "$task_root/log/$cmd.$index"
  assert_eq $# ${#actual} "$cmd argc"
  local i; for ((i=1; i<=$#; i++)); do assert_eq "$argv[i]" "$actual[i]" "$cmd arg $i"; done
}
load_ssh() { registry ssh "$task_root/ssh config"; source "$module"; }
test_snapshot_reload() {
  load_ssh; registry git "$task_root/git"
  _config_edit_tools; assert_eq ssh "${(j: :)reply}" 'cached tool'
  assert_status 0 config reload
  _config_edit_tools; assert_eq git "${(j: :)reply}" 'new tool'
}
test_failed_reload() {
  local bad
  for bad in 'typeset -ga _config_edit_entries=(' 'typeset -ga _config_edit_entries=(git)' 'typeset -ga _config_edit_entries=("" /tmp/a)' 'typeset -ga _config_edit_entries=(git "")' 'typeset -ga _config_edit_entries=(reload /tmp/a)'; do
    load_ssh; print -r -- "$bad" > "$_config_edit_registry_file"
    assert_status 2 config reload
    _config_edit_tools; assert_eq ssh "${(j: :)reply}" 'failed reload retained snapshot'
  done
}
test_repeated_source() {
  load_ssh; registry git "$task_root/git"; source "$module"
  _config_edit_tools; assert_eq git "${(j: :)reply}" 'source refresh'
  ( unset _config_edit_registry _config_edit_ready; print '(' > "$_config_edit_registry_file"; source "$module"; print alive > "$task_root/alive"; assert_status 2 config ssh )
  [[ -f $task_root/alive ]] || fail 'initial failure interrupted source chain'
}
test_single_and_multi() {
  reset_logs; load_ssh; assert_status 0 config ssh
  assert_eq 0 "$(call_count fzf)" 'single skips picker'
  assert_argv chezmoi 1 edit "$task_root/ssh config"
  reset_logs; registry zsh "$task_root/a" zsh "$task_root/dir/" zsh "$task_root/a"; source "$module"
  printf '%s\0' "$task_root/a" "$task_root/b" > "$task_root/managed"
  printf '%s\0' $'1\tanything' $'2\tanything' > "$task_root/picker-output"
  assert_status 0 config zsh
  assert_argv chezmoi 1 managed --include=files,symlinks --path-style=absolute --nul-path-separator "$task_root/dir/"
  assert_argv chezmoi 2 edit "$task_root/a" "$task_root/b"
  local -a records=(); local value
  while IFS= read -r -d '' value; do records+=("$value"); done < "$task_root/picker-input"
  assert_eq 2 ${#records} 'overlap deduplicated'
  export MANAGED_STATUS=31; assert_status 31 _config_edit_candidates zsh
}
test_cancel_and_empty() {
  local code
  for code in 130 1 29; do
    reset_logs; registry zsh "$task_root/a" zsh "$task_root/b"; source "$module"
    : > "$task_root/picker-output"; export PICKER_STATUS=$code
    assert_status "$code" config zsh
    assert_eq 0 "$(call_count chezmoi)" 'no edit on picker failure'
  done
  for value in '' $'99\tbad' $'0\tbad' $'1+1\tbad' $'01\tbad'; do
    reset_logs; [[ -n $value ]] && printf '%s\0' "$value" > "$task_root/picker-output" || : > "$task_root/picker-output"
    assert_status 2 config zsh
    assert_eq 0 "$(call_count chezmoi)" 'no edit for invalid selection'
  done
  assert_status 2 zsh -f -c '_config_edit_registry_file=$1; source "$2"; config zsh' _ "$_config_edit_registry_file" "$module" < /dev/null
  mv "$task_root/bin/fzf" "$task_root/bin/fzf-disabled"
  ( PATH="$task_root/bin"; rehash; assert_status 127 config zsh )
  mv "$task_root/bin/fzf-disabled" "$task_root/bin/fzf"
}
test_literal_arguments() {
  reset_logs
  local target=$task_root/$'space quote\' newline\n$(touch sentinel)'
  registry zsh "$target"; source "$module"
  assert_status 0 config zsh --source '/tmp/a b' --destination '$()' -- 'a"b'
  assert_argv chezmoi 1 edit "$target" --source '/tmp/a b' --destination '$()' -- 'a"b'
  [[ ! -e sentinel ]] || fail 'literal executed'
}
test_help_and_unknown() {
  reset_logs; registry zsh "$task_root/dir/"; source "$module"
  assert_status 0 config zsh --help > "$task_root/help"
  assert_argv chezmoi 1 edit --help
  [[ $(<$task_root/help) == *"$task_root/dir/"*NATIVE_HELP* ]] || fail 'help ordering'
  assert_eq 0 "$(call_count fzf)" 'help skips picker'
  assert_status 2 config unknown
  assert_status 0 config reload --help
  assert_status 2 config reload --watch
}
test_native_status() {
  reset_logs; load_ssh; export NATIVE_STATUS=23
  assert_status 23 config ssh --source '/tmp/a b' -D /tmp/b -- '--help'
  assert_argv chezmoi 1 edit "$task_root/ssh config" --source '/tmp/a b' -D /tmp/b -- '--help'
}
test_picker_environment() {
  reset_logs; registry zsh "$task_root/a" zsh "$task_root/b"; source "$module"
  export FZF_DEFAULT_OPTS='--expect=enter --print-query --bind=enter:abort' FZF_DEFAULT_OPTS_FILE=/tmp/not-present
  printf '%s\0' $'2\tignored' > "$task_root/picker-output"
  assert_status 0 config zsh
  assert_argv chezmoi 1 edit "$task_root/b"
  assert_eq '--expect=enter --print-query --bind=enter:abort' "$FZF_DEFAULT_OPTS" 'global opts intact'
  assert_eq /tmp/not-present "$FZF_DEFAULT_OPTS_FILE" 'global opts file intact'
}
for test in test_snapshot_reload test_failed_reload test_repeated_source test_single_and_multi test_cancel_and_empty test_literal_arguments test_help_and_unknown test_native_status test_picker_environment; do "$test"; print -r -- "ok $test"; done
print 'PASS core'
