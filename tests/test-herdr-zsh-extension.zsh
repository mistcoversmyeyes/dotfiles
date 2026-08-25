#!/usr/bin/env zsh
set -u

typeset -gi failures=0

fail() {
  print -u2 -r -- "FAIL: $1"
  (( failures += 1 ))
}

assert_eq() {
  local expected=$1 actual=$2 label=$3
  [[ $actual == "$expected" ]] || fail "$label expected <$expected>, got <$actual>"
}

assert_contains() {
  local file_path=$1 needle=$2 label=$3
  grep -F -- "$needle" "$file_path" >/dev/null 2>&1 || fail "$label missing <$needle>"
}

repo_root=${0:A:h:h}
wrapper=$repo_root/dot_oh-my-zsh/custom/config/herdr.zsh
zshrc=$repo_root/dot_zshrc.tmpl

[[ -f $wrapper ]] || {
  print -u2 -r -- "wrapper missing: $wrapper"
  exit 1
}

test_root=$(mktemp -d)
trap 'rm -r -- "$test_root"' EXIT
mkdir -p "$test_root/bin"

cat > "$test_root/bin/herdr" <<'SH'
#!/usr/bin/env sh
printf 'native\n' >> "$HERDR_TEST_LOG"
for arg in "$@"; do printf 'arg=<%s>\n' "$arg" >> "$HERDR_TEST_LOG"; done
printf 'native-out\n'
printf 'native-err\n' >&2
exit "${HERDR_NATIVE_STATUS:-0}"
SH

cat > "$test_root/bin/herdr-open" <<'SH'
#!/usr/bin/env sh
printf 'custom\n' >> "$HERDR_TEST_LOG"
for arg in "$@"; do printf 'arg=<%s>\n' "$arg" >> "$HERDR_TEST_LOG"; done
printf 'custom-out\n'
printf 'custom-err\n' >&2
exit "${HERDR_CUSTOM_STATUS:-0}"
SH

chmod +x "$test_root/bin/herdr" "$test_root/bin/herdr-open"
export PATH="$test_root/bin:$PATH"
export HERDR_TEST_LOG=$test_root/calls.log
rehash
source "$wrapper"

: > "$HERDR_TEST_LOG"
export HERDR_NATIVE_STATUS=17
herdr session 'space path' >$test_root/out 2>$test_root/err
actual_status=$?
assert_eq 17 "$actual_status" 'native exit status'
assert_eq native-out "$(<$test_root/out)" 'native stdout'
assert_eq native-err "$(<$test_root/err)" 'native stderr'
assert_contains "$HERDR_TEST_LOG" native 'native dispatch'
assert_contains "$HERDR_TEST_LOG" 'arg=<session>' 'native subcommand preserved'
assert_contains "$HERDR_TEST_LOG" 'arg=<space path>' 'native spaced arg preserved'

: > "$HERDR_TEST_LOG"
special="项目 space's *"
export HERDR_CUSTOM_STATUS=23
herdr open "$special" >$test_root/out 2>$test_root/err
actual_status=$?
assert_eq 23 "$actual_status" 'custom exit status'
assert_eq custom-out "$(<$test_root/out)" 'custom stdout'
assert_eq custom-err "$(<$test_root/err)" 'custom stderr'
assert_contains "$HERDR_TEST_LOG" custom 'custom dispatch'
assert_contains "$HERDR_TEST_LOG" "arg=<$special>" 'custom argv preserved'
grep -F native "$HERDR_TEST_LOG" >/dev/null 2>&1 && fail 'custom failure fell back to native'

: > "$HERDR_TEST_LOG"
export HERDR_NATIVE_STATUS=19
command herdr open bypass >/dev/null 2>/dev/null
actual_status=$?
assert_eq 19 "$actual_status" 'command herdr bypass status'
assert_contains "$HERDR_TEST_LOG" native 'command herdr bypass target'
assert_contains "$HERDR_TEST_LOG" 'arg=<open>' 'bypass keeps open argv'
grep -F custom "$HERDR_TEST_LOG" >/dev/null 2>&1 && fail 'command herdr reached custom command'

: > "$HERDR_TEST_LOG"
export HERDR_NATIVE_STATUS=29
herdr >/dev/null 2>/dev/null
actual_status=$?
assert_eq 29 "$actual_status" 'zero-argument native status'
assert_contains "$HERDR_TEST_LOG" native 'zero-argument native dispatch'

assert_contains "$zshrc" 'source "$ZSH_CUSTOM/config/herdr.zsh"' 'zshrc wrapper source'

completion=$repo_root/dot_oh-my-zsh/custom/completions/_herdr
[[ -f $completion ]] || {
  print -u2 -r -- "completion missing: $completion"
  exit 1
}

zsh -n "$completion" || fail 'completion zsh syntax'
assert_contains "$completion" '# Generated from herdr 0.8.2' 'completion generator version'
assert_contains "$completion" '# BEGIN GENERATED HERDR COMPLETION' 'generated region marker'
assert_contains "$completion" '# BEGIN LOCAL HERDR COMPLETION OVERLAY' 'overlay marker'
assert_contains "$completion" 'open:Open a project in a dedicated Herdr window' 'open description'

compdef() { :; }
source "$completion"

(( $+functions[_herdr_native] )) || fail '_herdr_native missing'
(( $+functions[_herdr_native_commands] )) || fail '_herdr_native_commands missing'
(( $+functions[_herdr_custom_open] )) || fail '_herdr_custom_open missing'
(( $+functions[_herdr] )) || fail '_herdr router missing'

[[ ${functions[_herdr_native_commands]} != *"'open:"* ]] ||
  fail 'native Herdr now owns open; explicit collision review required'
[[ ${functions[_herdr_commands]} == *'_herdr_native_commands'* ]] ||
  fail 'merged command list does not call native commands'
[[ ${functions[_herdr_commands]} == *'-- custom_commands'* ]] ||
  fail 'merged command list does not pass custom commands through native describe call'
[[ ${functions[_herdr_custom_open]} == *'2:directory:_directories'* ]] ||
  fail 'open completion is not directory-only'

typeset -ga completion_calls=()
_herdr_native() { completion_calls+=(native); }
_herdr_custom_open() { completion_calls+=(open); }

words=(herdr session '')
CURRENT=3
_herdr
assert_eq native "${completion_calls[-1]-}" 'native completion route'

words=(herdr open '')
CURRENT=3
_herdr
assert_eq open "${completion_calls[-1]-}" 'custom completion route'

python3 "$repo_root/tests/test-herdr-zsh-completion-alignment.py" ||
  fail 'completion description alignment'

(( failures == 0 )) || {
  print -u2 -r -- "$failures herdr zsh extension test(s) failed"
  exit 1
}
print -r -- HERDR_ZSH_EXTENSION_TESTS_OK
