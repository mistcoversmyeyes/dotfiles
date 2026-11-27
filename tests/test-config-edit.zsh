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
if [[ $1 == core || $1 == integration ]]; then
  test_mode=$1
  export CONFIG_EDIT_TEST_ROOT=$(mktemp -d)
  trap 'if (( ZSH_SUBSHELL == 0 )); then zpty -d suite 2>/dev/null; rm -rf -- "$CONFIG_EDIT_TEST_ROOT"; fi' EXIT
  zpty -b suite "exec zsh -f ${(q)${0:A}} $test_mode-child"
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
if [[ $1 == picker-real-child ]]; then
  stty rows 24 cols 100
  task_root=$CONFIG_EDIT_TEST_ROOT
  _config_edit_registry_file=$task_root/registry.zsh
  source "$module"
  local -a reply
  _config_edit_choose_targets "$task_root/a" "$task_root/b"
  code=$?
  (( ${#reply} )) && printf '%s\0' "${reply[@]}" > "$task_root/selected"
  print -r -- "$code" > "$task_root/done"
  exit $code
fi
if [[ $1 == interaction ]]; then
  export CONFIG_EDIT_TEST_ROOT=$(mktemp -d)
  trap 'if (( ZSH_SUBSHELL == 0 )); then zpty -d picker 2>/dev/null; rm -rf -- "$CONFIG_EDIT_TEST_ROOT"; fi' EXIT
  print -r -- 'typeset -ga _config_edit_entries=()' > "$CONFIG_EDIT_TEST_ROOT/registry.zsh"
  local chunk input value
  local -a targets
  for input in enter multi cancel; do
    rm -f "$CONFIG_EDIT_TEST_ROOT"/{done,selected}
    zpty -b picker "exec zsh -f ${(q)${0:A}} picker-real-child"
    local screen=''
    for ((i=0; i<300; i++)); do
      while zpty -r picker chunk; do screen+=$chunk; done
      [[ $screen == *'config>'* ]] && break
      zselect -t 2
    done
    [[ $screen == *'config>'* ]] || { print -u2 -r -- "screen: $screen"; fail 'real fzf did not display'; }
    case $input in
      enter) zpty -w -n picker $'\r';;
      multi) zpty -w -n picker $'\t\t\r';;
      cancel) zpty -w -n picker $'\x03';;
    esac
    for ((i=0; i<300; i++)); do
      while zpty -r picker chunk; do :; done
      [[ -f $CONFIG_EDIT_TEST_ROOT/done ]] && break
      zselect -t 2
    done
    [[ -f $CONFIG_EDIT_TEST_ROOT/done ]] || fail 'real fzf interaction timed out'
    case $input in
      enter) assert_eq 0 "$(<$CONFIG_EDIT_TEST_ROOT/done)" 'real Enter status'
        targets=()
        while IFS= read -r -d '' value; do targets+=("$value"); done < "$CONFIG_EDIT_TEST_ROOT/selected"
        assert_eq 1 ${#targets} 'Enter selects highlight only';;
      multi) assert_eq 0 "$(<$CONFIG_EDIT_TEST_ROOT/done)" 'real multi status'
        targets=()
        while IFS= read -r -d '' value; do targets+=("$value"); done < "$CONFIG_EDIT_TEST_ROOT/selected"
        assert_eq 2 ${#targets} 'Tab selects two files';;
      cancel) assert_eq 130 "$(<$CONFIG_EDIT_TEST_ROOT/done)" 'real cancellation'
        [[ ! -e $CONFIG_EDIT_TEST_ROOT/selected ]] || fail 'cancel selected targets';;
    esac
    zpty -d picker
    print -r -- "ok real_fzf_$input"
  done
  print 'PASS interaction'
  exit 0
fi
if [[ $1 == integration-child ]]; then
  exec 2> "$CONFIG_EDIT_TEST_ROOT/output"
  trap 'print -r -- $? > "$CONFIG_EDIT_TEST_ROOT/done"' EXIT
  task_root=$CONFIG_EDIT_TEST_ROOT
  export task_root
  export CONFIG_EDIT_TEST_MODULE=$module
  export CONFIG_NATIVE_CHEZMOI=${commands[chezmoi]}
  mkdir -p "$task_root"/{bin,source,destination,log}
  cat > "$task_root/config.json" <<JSON
{"edit":{"command":"$task_root/bin/editor","args":[],"apply":false,"watch":false},"template":{"options":["missingkey=error"]}}
JSON
  cat > "$task_root/bin/chezmoi" <<'SH'
#!/bin/zsh
exec "$CONFIG_NATIVE_CHEZMOI" --config "$task_root/config.json" --source "$task_root/source" --destination "$task_root/destination" "$@"
SH
  cat > "$task_root/bin/editor" <<'SH'
#!/bin/zsh
printf '%s\0' "$@" > "$task_root/editor-argv"
: > "$task_root/editor-meta"
for target in "$@"; do
  print -r -- "${target:t}" >> "$task_root/editor-meta"
  stat -c '%i' -- "$target" >> "$task_root/editor-meta"
  grep -F '{{' "$target" >> "$task_root/editor-meta" || :
done
case ${EDITOR_MODE:-record} in
  modify) print -r -- edited >> "$1";;
  watch)
    print ready > "$task_root/editor-ready"
    while [[ ! -f $task_root/editor-save ]]; do sleep .02; done
    print -r -- edited >> "$1"
    print saved > "$task_root/editor-saved"
    while [[ ! -f $task_root/editor-close ]]; do sleep .02; done;;
esac
SH
  chmod +x "$task_root/bin/chezmoi" "$task_root/bin/editor"
  export PATH="$task_root/bin:$PATH"
  local -a reply
  native_registry() {
    print -r -- 'typeset -ga _config_edit_entries=(' > "$task_root/registry.zsh"
    local value
    for value in "$@"; do print -r -- "${(qqq)value}" >> "$task_root/registry.zsh"; done
    print ')' >> "$task_root/registry.zsh"
    _config_edit_registry_file=$task_root/registry.zsh
    source "$module"
  }
  wait_native_file() {
    local file=$1
    for ((i=0; i<400; i++)); do [[ -f $file ]] && return 0; zselect -t 2; done
    fail "native watch timeout: $file"
  }
  test_full_registry() {
    _config_edit_registry_file=$repo_root/dot_config/config-edit/registry.zsh
    ZSH_CUSTOM=$HOME/.oh-my-zsh/custom
    source "$module"
    _config_edit_tools
    assert_eq 18 ${#reply} 'full approved inventory'
    assert_eq 'ssh zsh bash profile git cargo conda gdb vim nvim chezmoi gh nix herdr oh-my-posh opencode systemd registry' "${(j: :)reply}" 'registered tool names'
    _config_edit_registered_paths nvim
    assert_eq 6 ${#reply} 'nvim five files plus lua directory'
    _config_edit_registered_paths ssh
    assert_eq "$HOME/.ssh/config $HOME/.config/1Password/ssh/" "${(j: :)reply}" 'SSH source plus agent settings'
    _config_edit_registered_paths registry
    assert_eq "$HOME/.config/config-edit/registry.zsh" "$reply[1]" 'registry target'
    local value
    for value in "${_config_edit_registry[@]}"; do
      [[ $value != */1Password/config && $value != *.pub && $value != */hosts.yml && $value != *lock.json && $value != *bun.lock ]] || fail 'generated or authentication data registered'
    done
    assert_status 0 config reload
  }
  test_unapplied_template() {
    print -r -- '# template {{ .chezmoi.os }}' > "$task_root/source/dot_zshrc.tmpl"
    native_registry zsh "$task_root/destination/.zshrc"
    assert_status 0 config zsh
    local meta=$(<$task_root/editor-meta)
    [[ $meta == '.zshrc.tmpl'* ]] || fail 'template extension lost'
    [[ $meta == *"$(stat -c '%i' "$task_root/source/dot_zshrc.tmpl")"* ]] || fail 'default editor did not edit source inode'
    [[ $meta == *'{{ .chezmoi.os }}'* ]] || fail 'editor received rendered template'
    [[ ! -e $task_root/destination/.zshrc ]] || fail 'plain edit applied target'
    assert_status 0 config zsh --hardlink=false
    local value
    IFS= read -r -d '' value < "$task_root/editor-argv"
    assert_eq "$task_root/source/dot_zshrc.tmpl" "$value" 'explicit original source path'
  }
  test_registry_source() {
    mkdir -p "$task_root/source/dot_config/config-edit" "$task_root/destination/.config/config-edit"
    print -r -- 'typeset -ga _config_edit_entries=(git /tmp/new-git)' > "$task_root/source/dot_config/config-edit/registry.zsh"
    native_registry registry "$task_root/destination/.config/config-edit/registry.zsh"
    assert_status 0 config registry --apply
    [[ $(<$task_root/editor-meta) == registry.zsh* ]] || fail 'registry source basename'
    [[ -f $task_root/destination/.config/config-edit/registry.zsh ]] || fail 'registry apply missing'
    _config_edit_tools; assert_eq registry "${(j: :)reply}" 'deployment keeps current snapshot'
    _config_edit_registry_file=$task_root/destination/.config/config-edit/registry.zsh
    assert_status 0 config reload
    _config_edit_tools; assert_eq git "${(j: :)reply}" 'reload publishes applied registry'
    source "$module"
    _config_edit_tools; assert_eq git "${(j: :)reply}" 'source refresh uses applied registry'
  }
  test_native_apply() {
    print -r -- original > "$task_root/source/apply-a"
    print -r -- unrelated > "$task_root/source/apply-b"
    native_registry git "$task_root/destination/apply-a"
    export EDITOR_MODE=modify
    assert_status 0 config git --apply
    unset EDITOR_MODE
    assert_eq $'original\nedited' "$(<$task_root/destination/apply-a)" 'selected source applied'
    [[ ! -e $task_root/destination/apply-b ]] || fail 'unselected target applied'
  }
  test_native_watch() {
    print -r -- before > "$task_root/source/watch-a"
    print -r -- second > "$task_root/source/watch-b"
    native_registry zsh "$task_root/destination/watch-a" zsh "$task_root/destination/watch-b"
    export EDITOR_MODE=watch
    # Real fzf picks both; subprocess owns its children and is bounded externally.
    cat > "$task_root/watch.zsh" <<'SH'
stty rows 24 cols 100
_config_edit_registry_file=$task_root/registry.zsh
source "$CONFIG_EDIT_TEST_MODULE"
config zsh --watch
print -r -- $? > "$task_root/watch-done"
SH
    zpty -b watch "exec timeout 15 zsh -f ${(q)task_root}/watch.zsh"
    local screen='' chunk
    for ((i=0; i<300; i++)); do
      while zpty -r watch chunk; do screen+=$chunk; done
      [[ $screen == *'config>'* ]] && break
      zselect -t 2
    done
    [[ $screen == *'config>'* ]] || fail 'watch picker missing'
    zpty -w -n watch $'\t\t\r'
    wait_native_file "$task_root/editor-ready"
    # Let native watch install its watcher before the simulated save.
    zselect -t 10
    print save > "$task_root/editor-save"
    wait_native_file "$task_root/editor-saved"
    wait_native_file "$task_root/destination/watch-a"
    wait_native_file "$task_root/destination/watch-b"
    assert_eq $'before\nedited' "$(<$task_root/destination/watch-a)" 'native watch applied saved source'
    assert_eq second "$(<$task_root/destination/watch-b)" 'native watch applied selected group'
    print close > "$task_root/editor-close"
    wait_native_file "$task_root/watch-done"
    assert_eq 0 "$(<$task_root/watch-done)" 'native watch status'
    zpty -d watch
    unset EDITOR_MODE
  }
  test_native_help_value() {
    native_registry zsh "$task_root/destination/.zshrc"
    # Relative cache side effects remain inside this private fixture.
    (cd "$task_root"; assert_status 0 config zsh --cache --help)
    [[ $(<$task_root/editor-meta) == '.zshrc.tmpl'* ]] || fail 'help-valued option opened working tree'
  }
  test_context_errors() {
    native_registry zsh "$task_root/destination/.zshrc"
    mkdir -p "$task_root/other-source" "$task_root/other-destination"
    assert_status 1 config zsh --source "$task_root/other-source"
    assert_status 1 config zsh --destination "$task_root/other-destination"
    # Native accepts this absolute managed target even with --source-path.
    # The wrapper must forward it unchanged rather than invent a mapping.
    assert_status 0 config zsh --source-path
    [[ $(<$task_root/editor-meta) == '.zshrc.tmpl'* ]] || fail 'native source-path behavior changed'
  }
  for test in test_full_registry test_unapplied_template test_registry_source test_native_apply test_native_watch test_native_help_value test_context_errors; do "$test"; print -r -- "ok $test"; done
  print 'PASS integration'
  exit 0
fi
[[ $1 == core-child ]] || fail 'expected core, interaction or integration mode'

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
test_help_argument_value() {
  reset_logs; load_ssh
  assert_status 0 config ssh --cache --help
  assert_argv chezmoi 1 edit "$task_root/ssh config" --cache --help
  reset_logs
  assert_status 0 config ssh --cache -h
  assert_argv chezmoi 1 edit "$task_root/ssh config" --cache -h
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
test_entry_migration() {
  reset_logs; load_ssh
  mkdir -p "$task_root/custom/config"
  ln -sf "$module" "$task_root/custom/config/config_edit.zsh"
  export ZSH_CUSTOM=$task_root/custom
  awk '/# aliases/{active=1; next} active && /^alias gdb=/{exit} active{print}' "$repo_root/dot_oh-my-zsh/custom/config/private_config.zsh.tmpl" > "$task_root/entry.zsh"
  cat > "$task_root/entry-test.zsh" <<'SH'
alias ssh='print SSH_SENTINEL'
zsh() { print ZSH_SENTINEL; }
_config_edit_registry_file=$task_root/registry.zsh
source "$task_root/entry.zsh"
ssh > "$task_root/ssh-sentinel"
zsh > "$task_root/zsh-sentinel"
zshrc
SH
  # Avoid opening a GUI if the old entry is still installed.
  print '#!/bin/zsh' > "$task_root/bin/code"
  print 'exit 37' >> "$task_root/bin/code"
  chmod +x "$task_root/bin/code"
  assert_status 0 /usr/bin/zsh -f "$task_root/entry-test.zsh"
  assert_eq SSH_SENTINEL "$(<$task_root/ssh-sentinel)" 'preserve ssh alias'
  assert_eq ZSH_SENTINEL "$(<$task_root/zsh-sentinel)" 'preserve zsh function'
  assert_argv chezmoi 1 edit "$HOME/.zshrc"
}
for test in test_snapshot_reload test_failed_reload test_repeated_source test_single_and_multi test_cancel_and_empty test_literal_arguments test_help_and_unknown test_help_argument_value test_native_status test_picker_environment test_entry_migration; do "$test"; print -r -- "ok $test"; done
print 'PASS core'
