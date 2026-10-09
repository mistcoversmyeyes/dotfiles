#!/usr/bin/env zsh
# Real ZLE tests catch missing tool registration, unsafe argument construction,
# and dropping native descriptions/directives. Native completion uses chezmoi.
emulate -R zsh
zmodload zsh/zpty
zmodload zsh/zselect
repo_root=${0:A:h:h}
completion=$repo_root/dot_oh-my-zsh/custom/completions/_config_edit
fail() {
  print -u2 -r -- "FAIL: $*"
  [[ -f $CONFIG_COMPLETION_ROOT/terminal ]] && tail -8 "$CONFIG_COMPLETION_ROOT/terminal" >&2
  for item in "$CONFIG_COMPLETION_ROOT"/log/*(N); do print -u2 -r -- "${item:t}:"; tr '\0' '\n' < "$item" >&2; done
  [[ -f $CONFIG_COMPLETION_ROOT/matches ]] && tr '\0' '\n' < "$CONFIG_COMPLETION_ROOT/matches" >&2
  [[ -f $CONFIG_COMPLETION_ROOT/native-output ]] && cat "$CONFIG_COMPLETION_ROOT/native-output" >&2
  [[ -f $CONFIG_COMPLETION_ROOT/trace ]] && rg '_config_edit:|_strs|_tmpm|compadd:|descriptions' "$CONFIG_COMPLETION_ROOT/trace" >&2
  exit 1
}
assert_eq() { [[ $1 == $2 ]] || fail "$3: expected <$1>, got <$2>"; }
[[ -f $completion ]] || fail 'config completion implementation missing'
export CONFIG_COMPLETION_ROOT=$(mktemp -d)
trap 'if (( ZSH_SUBSHELL == 0 )); then zpty -d shell 2>/dev/null; rm -rf -- "$CONFIG_COMPLETION_ROOT"; fi' EXIT
export CONFIG_COMPLETION_NATIVE=${commands[chezmoi]}
mkdir -p "$CONFIG_COMPLETION_ROOT"/{bin,log,source,destination}
print -r -- 'typeset -ga _config_edit_entries=(ssh /tmp/ssh zsh /tmp/zsh registry /tmp/registry)' > "$CONFIG_COMPLETION_ROOT/registry.zsh"
print '{}' > "$CONFIG_COMPLETION_ROOT/chezmoi.json"
cat > "$CONFIG_COMPLETION_ROOT/bin/chezmoi" <<'SH'
#!/bin/zsh
n=1; while [[ -e $CONFIG_COMPLETION_ROOT/log/native.$n ]]; do ((n++)); done
printf '%s\0' "$@" > "$CONFIG_COMPLETION_ROOT/log/native.$n"
"$CONFIG_COMPLETION_NATIVE" --config "$CONFIG_COMPLETION_ROOT/chezmoi.json" --source "$CONFIG_COMPLETION_ROOT/source" --destination "$CONFIG_COMPLETION_ROOT/destination" "$@" | tee "$CONFIG_COMPLETION_ROOT/native-output"
SH
chmod +x "$CONFIG_COMPLETION_ROOT/bin/chezmoi"
# Init is generated with positional-safe Zsh quoting; no eval of user input.
{
  print -r -- "export PATH=${(qqq)CONFIG_COMPLETION_ROOT}/bin:\$PATH"
  print -r -- "_config_edit_registry_file=${(qqq)CONFIG_COMPLETION_ROOT}/registry.zsh"
  print -r -- "source ${(qqq)repo_root}/dot_oh-my-zsh/custom/config/config_edit.zsh"
  print -r -- "fpath=(${(qqq)repo_root}/dot_oh-my-zsh/custom/completions \$fpath)"
  cat <<'SH'
PROMPT='TEST> '
RPROMPT=''
autoload -Uz compinit
compinit -d "$CONFIG_COMPLETION_ROOT/zcompdump"
autoload -Uz _config_edit
compdef _config_edit config
compadd() {
  local -a captured
  local index
  for ((index=1; index<=$#; index++)); do
    if [[ $argv[index] == -d ]]; then
      local name=$argv[index+1]
      print -rl -- "${(@P)name}" >> "$CONFIG_COMPLETION_ROOT/descriptions"
    fi
  done
  builtin compadd -A captured "$@"
  (( ${#captured} )) && printf '%s\0' "${captured[@]}" >> "$CONFIG_COMPLETION_ROOT/matches"
  builtin compadd "$@"
}
_config_test_widget() {
  _main_complete
  print -r -- "$BUFFER" > "$CONFIG_COMPLETION_ROOT/buffer"
  print done > "$CONFIG_COMPLETION_ROOT/done"
}
zle -C config-test complete-word _config_test_widget
bindkey '^I' config-test
_config_test_record() { print -r -- "$BUFFER" > "$CONFIG_COMPLETION_ROOT/buffer"; print done > "$CONFIG_COMPLETION_ROOT/done"; }
zle -N config-test-record _config_test_record
bindkey '^Xb' config-test-record
print ready > "$CONFIG_COMPLETION_ROOT/ready"
SH
} > "$CONFIG_COMPLETION_ROOT/init.zsh"
zpty -b shell 'exec zsh -f'
zpty -w shell "source ${(q)CONFIG_COMPLETION_ROOT}/init.zsh"
wait_file() {
  local file=$1 chunk
  for ((i=0; i<600; i++)); do
    while zpty -r shell chunk; do print -rn -- "$chunk" >> "$CONFIG_COMPLETION_ROOT/terminal"; done
    [[ -f $file ]] && return 0
    zselect -t 2
  done
  tail -12 "$CONFIG_COMPLETION_ROOT/terminal" >&2
  fail "PTY timeout: $file"
}
wait_file "$CONFIG_COMPLETION_ROOT/ready"
complete_line() {
  rm -f "$CONFIG_COMPLETION_ROOT"/{done,matches,buffer}
  zpty -w -n shell $'\x15'"$1"$'\t'
  wait_file "$CONFIG_COMPLETION_ROOT/done"
  rm -f "$CONFIG_COMPLETION_ROOT/done"
  zpty -w -n shell $'\x18b'
  wait_file "$CONFIG_COMPLETION_ROOT/done"
}
assert_completion_contains() {
  local value found=0
  [[ -f $CONFIG_COMPLETION_ROOT/matches ]] || fail 'no matches'
  while IFS= read -r -d '' value; do [[ $value == "$1" ]] && found=1; done < "$CONFIG_COMPLETION_ROOT/matches"
  (( found )) || fail "completion missing $1"
}
assert_argv() {
  local index=$1 value; shift
  local -a actual
  while IFS= read -r -d '' value; do actual+=("$value"); done < "$CONFIG_COMPLETION_ROOT/log/native.$index"
  assert_eq $# ${#actual} 'completion argc'
  local i; for ((i=1; i<=$#; i++)); do assert_eq "$argv[i]" "$actual[i]" "completion arg $i"; done
}
clear_log() { rm -f "$CONFIG_COMPLETION_ROOT"/log/*(N); }
test_tools_and_reload() {
  clear_log; complete_line 'config '
  for token in ssh zsh registry reload; do assert_completion_contains "$token"; done
  [[ ! -e $CONFIG_COMPLETION_ROOT/log/native.1 ]] || fail 'tool completion started native backend'
}
test_native_flags() {
  clear_log; complete_line 'config zsh --wa'
  assert_completion_contains --watch
  assert_argv 1 __complete edit --wa
  [[ $(<$CONFIG_COMPLETION_ROOT/descriptions) == *'Apply on save'* ]] || fail 'native description missing'

}
test_native_values() {
  clear_log; complete_line "config zsh --source '/tmp/a b' "
  assert_argv 1 __complete edit --source '/tmp/a b' ''
  clear_log; complete_line 'config zsh --source=/tmp/a'
  assert_argv 1 __complete edit --source=/tmp/a
  clear_log; complete_line "config zsh --source=$CONFIG_COMPLETION_ROOT/sour"
  [[ $(<$CONFIG_COMPLETION_ROOT/buffer) == *"--source=$CONFIG_COMPLETION_ROOT/source/"* ]] || fail 'equals directory value did not expand'
  clear_log; complete_line "config zsh --source $CONFIG_COMPLETION_ROOT/sour"
  [[ $(<$CONFIG_COMPLETION_ROOT/buffer) == *"--source $CONFIG_COMPLETION_ROOT/source/"* ]] || fail 'directory value did not expand'
}
test_quoted_completion() {
  clear_log
  complete_line 'config zsh --source '\'"$CONFIG_COMPLETION_ROOT"'/a $(touch sentinel) '\'' '
  assert_argv 1 __complete edit --source "$CONFIG_COMPLETION_ROOT/a \$(touch sentinel) " ''
  [[ ! -e sentinel ]] || fail 'completion executed literal substitution'
}
test_snapshot_completion() {
  print -r -- 'typeset -ga _config_edit_entries=(git /tmp/git)' > "$CONFIG_COMPLETION_ROOT/registry.zsh"
  complete_line 'config s'; assert_completion_contains ssh
  zpty -w -n shell $'\x15config reload\n'
  zselect -t 5
  complete_line 'config g'; assert_completion_contains git
}
test_reload_completion() {
  clear_log; complete_line 'config reload --'
  assert_completion_contains --help
  [[ ! -e $CONFIG_COMPLETION_ROOT/log/native.1 ]] || fail 'reload used edit backend'
}
for test in test_tools_and_reload test_native_flags test_native_values test_quoted_completion test_snapshot_completion test_reload_completion; do "$test"; print -r -- "ok $test"; done
print 'PASS completion'
