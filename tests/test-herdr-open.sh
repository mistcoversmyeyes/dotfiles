#!/usr/bin/env bash
set -uo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
script="$repo_root/dot_local/bin/executable_herdr-open"
test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT
fake_dir="$test_root/controller"
mkdir -p "$test_root/tmp" "$fake_dir"
export TMPDIR="$test_root/tmp"

failures=0
fail() {
  printf 'FAIL: %s\n' "$1" >&2
  failures=$((failures + 1))
}

assert_eq() {
  local expected=$1 actual=$2 label=$3
  [[ "$actual" == "$expected" ]] || fail "$label: expected <$expected>, got <$actual>"
}

assert_file_contains() {
  local file=$1 needle=$2 label=$3
  grep -Fq -- "$needle" "$file" || fail "$label: missing <$needle>"
}

assert_file_not_contains() {
  local file=$1 needle=$2 label=$3
  grep -Fq -- "$needle" "$file" && fail "$label: unexpectedly found <$needle>"
}

test -f "$script" || {
  printf 'implementation missing: %s\n' "$script" >&2
  exit 1
}

# shellcheck source=../dot_local/bin/executable_herdr-open
# shellcheck disable=SC1091
source "$script"

mkdir -p "$test_root/repo/nested" "$test_root/项目空间" "$test_root/项目 空间's"
ln -s "$test_root/repo/nested" "$test_root/nested-link"

canonical=$(canonicalize_directory "$test_root/repo/nested") || fail 'canonicalize existing directory'
assert_eq "$(realpath "$test_root/repo/nested")" "$canonical" 'keep passed directory itself'
make_identity "$canonical"
expected_hash=$(printf '%s' "$canonical" | sha256sum)
expected_hash=${expected_hash%% *}
assert_eq "nested-${expected_hash:0:12}" "$SESSION_ID" 'session id'
assert_eq "herdr-$SESSION_ID" "$WORKSPACE_ID" 'workspace id'
assert_eq "herdr-${expected_hash:0:12}" "$WINDOW_CLASS" 'window class'

linked=$(canonicalize_directory "$test_root/nested-link") || fail 'canonicalize symlink'
assert_eq "$canonical" "$linked" 'symlink resolves to canonical target'

special=$(canonicalize_directory "$test_root/项目 空间's") || fail 'canonicalize special directory'
make_identity "$special"
special_hash=$(printf '%s' "$special" | sha256sum)
special_hash=${special_hash%% *}
assert_eq "s-${special_hash:0:12}" "$SESSION_ID" 'special path slug keeps remaining ASCII'
(( ${#SESSION_ID} <= 64 )) || fail 'session id exceeds 64 ASCII bytes'

unicode=$(canonicalize_directory "$test_root/项目空间") || fail 'canonicalize unicode directory'
make_identity "$unicode"
unicode_hash=$(printf '%s' "$unicode" | sha256sum)
unicode_hash=${unicode_hash%% *}
assert_eq "workspace-${unicode_hash:0:12}" "$SESSION_ID" 'unicode fallback slug'

if canonicalize_directory "$test_root/missing" >/dev/null 2>&1; then
  fail 'missing directory accepted'
fi

WEZTERM_GUI_WINDOWS='C:\Program Files\WezTerm\wezterm-gui.exe'
make_identity "$canonical"
payload_base64=$(make_payload "$canonical") || fail 'make payload'
payload=$(printf '%s' "$payload_base64" | base64 --decode)
assert_eq '12' "$(jq 'length' <<<"$payload")" 'payload field count'
assert_eq '1' "$(jq -r '.schema_version' <<<"$payload")" 'payload schema'
assert_eq 'open' "$(jq -r '.action' <<<"$payload")" 'payload action'
assert_eq "$WINDOW_CLASS" "$(jq -r '.window_class' <<<"$payload")" 'payload class'
assert_eq "$WORKSPACE_ID" "$(jq -r '.workspace' <<<"$payload")" 'payload workspace'
assert_eq "Herdr — $ORIGINAL_BASENAME" "$(jq -r '.title' <<<"$payload")" 'payload title'
assert_eq "$WEZTERM_GUI_WINDOWS" "$(jq -r '.wezterm_gui' <<<"$payload")" 'payload GUI'
assert_eq 'C:\Windows\System32\wsl.exe' "$(jq -r '.wsl_exe' <<<"$payload")" 'payload WSL executable'
assert_eq 'Ubuntu' "$(jq -r '.distro' <<<"$payload")" 'payload distro'
assert_eq "$canonical" "$(jq -r '.directory' <<<"$payload")" 'directory stays one JSON string'
assert_eq '/home/yuming/.local/bin/herdr' "$(jq -r '.herdr_bin' <<<"$payload")" 'payload Herdr executable'
assert_eq "$SESSION_ID" "$(jq -r '.session_id' <<<"$payload")" 'payload session'
assert_eq '10000' "$(jq -r '.registration_timeout_ms' <<<"$payload")" 'registration timeout'

make_identity "$special"
special_payload=$(make_payload "$special" | base64 --decode) || fail 'make special payload'
assert_eq "$special" "$(jq -r '.directory' <<<"$special_payload")" 'special directory stays one JSON string'

result_dir="$test_root/results"
mkdir -p "$result_dir"
result_counter=0
assert_result() {
  local controller_exit=$1 json=$2 expected_exit=$3 label=${4:-result}
  local actual_exit=0 stdout stderr
  result_counter=$((result_counter + 1))
  stdout="$result_dir/$result_counter.out"
  stderr="$result_dir/$result_counter.err"
  handle_controller_result "$canonical" "$controller_exit" "$json" >"$stdout" 2>"$stderr" || actual_exit=$?
  assert_eq "$expected_exit" "$actual_exit" "$label exit"
}

launched='{"schema_version":1,"outcome":"launched","code":"window_registered","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":80,"message":""}'
launched_title_warning='{"schema_version":1,"outcome":"launched","code":"window_registered","pid":41,"hwnd":51,"foreground":false,"title_set":false,"elapsed_ms":80,"message":"title failed"}'
existing='{"schema_version":1,"outcome":"existing","code":"window_activated","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":20,"message":""}'
existing_title_warning='{"schema_version":1,"outcome":"existing","code":"window_activated","pid":41,"hwnd":51,"foreground":true,"title_set":false,"elapsed_ms":20,"message":"title failed"}'
denied='{"schema_version":1,"outcome":"existing","code":"foreground_denied","pid":41,"hwnd":51,"foreground":false,"title_set":true,"elapsed_ms":20,"message":"denied"}'
launching='{"schema_version":1,"outcome":"launching","code":"registration_timeout","pid":41,"hwnd":null,"foreground":null,"title_set":null,"elapsed_ms":10000,"message":"registering"}'
error_ambiguous='{"schema_version":1,"outcome":"error","code":"ambiguous_state","pid":null,"hwnd":null,"foreground":null,"title_set":null,"elapsed_ms":4,"message":"two candidates"}'

assert_result 0 "$launched" 0 launched
assert_file_contains "$result_dir/1.out" "已打开 Herdr 窗口：$canonical (pid=41, hwnd=51, registration=80ms)" 'launched stdout'
assert_result 0 "$launched_title_warning" 0 'launched title warning'
assert_file_contains "$result_dir/2.err" '标题设置失败但窗口身份不受影响' 'launched title warning stderr'
assert_result 0 "$existing" 0 existing
assert_file_contains "$result_dir/3.out" "该目录的 Herdr 窗口已经存在，已请求激活：$canonical (pid=41, hwnd=51)" 'existing stdout'
assert_result 0 "$existing_title_warning" 0 'existing title warning'
assert_file_contains "$result_dir/4.err" '标题设置失败但窗口身份不受影响' 'existing title warning stderr'
assert_result 69 "$denied" 69 denied
assert_file_contains "$result_dir/5.out" '该目录的 Herdr 窗口已经存在' 'denied still reports existing window'
assert_file_contains "$result_dir/5.err" '窗口存在，但 Windows 未确认置前' 'foreground denial stderr'
assert_result 75 "$launching" 75 launching
assert_file_contains "$result_dir/6.err" 'PID 41' 'registration timeout preserves PID'
assert_file_contains "$result_dir/6.err" '窗口仍在启动' 'registration timeout diagnostic'

error_index=0
for error_code in interop_unhealthy query_failed ambiguous_state launch_failed process_exited; do
  error_index=$((error_index + 1))
  error_json=$(jq -cn --arg code "$error_code" --arg message "controller-$error_code" \
    '{schema_version:1,outcome:"error",code:$code,pid:null,hwnd:null,foreground:null,title_set:null,elapsed_ms:4,message:$message}')
  assert_result 70 "$error_json" 70 "error $error_code"
  assert_file_contains "$result_dir/$result_counter.err" "controller-$error_code" "error message $error_code"
done

assert_result 0 '{not-json' 1 'invalid JSON'
assert_result 0 '{"schema_version":2,"outcome":"launched","code":"window_registered","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":80,"message":""}' 1 'unknown schema'
assert_result 0 '{"schema_version":1,"outcome":"launched","code":"window_registered","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":80,"message":"","extra":1}' 1 'extra result field'
assert_result 0 '{"schema_version":1,"outcome":"launched","code":"window_registered","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":80}' 1 'missing result field'
assert_result 0 '{"schema_version":1,"outcome":"launched","code":"window_registered","pid":"41","hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":80,"message":""}' 1 'malformed result type'
assert_result 0 '{"schema_version":1,"outcome":"launched","code":"unknown_code","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":80,"message":""}' 1 'unknown result combination'
assert_result 70 "$launched" 1 'exit and result mismatch'
assert_result 0 "$error_ambiguous" 1 'error result with success exit'

hard_timeout_status=0
handle_controller_result "$canonical" 124 '' >/dev/null 2>"$result_dir/hard-timeout.err" || hard_timeout_status=$?
assert_eq '124' "$hard_timeout_status" 'controller hard timeout exit'
assert_file_contains "$result_dir/hard-timeout.err" 'Windows controller 超出总期限，状态未知，禁止补开' 'hard timeout diagnostic'

forbidden_tokens=(
  '--prefer''-mux'
  'list-''clients'
  'gui-''sock'
  'Create''Shortcut'
  'WScript'"'.Shell'"
  '--domain ''unix'
  '--att''ach'
  '.l''nk'
  'herdr session ''list'
)
for token in "${forbidden_tokens[@]}"; do
  assert_file_not_contains "$script" "$token" "production removes $token"
done

fake_controller="$fake_dir/fake-controller"
cat >"$fake_controller" <<'FAKE_CONTROLLER'
#!/usr/bin/env bash
set -u
payload=
while (( $# > 0 )); do
  if [[ $1 == -PayloadBase64 && $# -ge 2 ]]; then
    payload=$2
    shift 2
  else
    shift
  fi
done
[[ -n $payload ]] || exit 70
printf '%s' "$payload" | base64 --decode >>"$FAKE_CONTROLLER_RECORDS"
printf '\n' >>"$FAKE_CONTROLLER_RECORDS"
if ! mkdir "$FAKE_CONTROLLER_ACTIVE" 2>/dev/null; then
  : >"$FAKE_CONTROLLER_OVERLAP"
else
  trap 'rmdir "$FAKE_CONTROLLER_ACTIVE"' EXIT
fi
sleep "${FAKE_CONTROLLER_SLEEP:-0.2}"
printf '%s\n' "$FAKE_CONTROLLER_RESULT"
exit "${FAKE_CONTROLLER_EXIT:-0}"
FAKE_CONTROLLER
chmod +x "$fake_controller"

# Read by run_controller_with_timeout from the sourced production script.
# shellcheck disable=SC2034
POWERSHELL_BIN=$fake_controller
# Read by run_controller_with_timeout from the sourced production script.
# shellcheck disable=SC2034
CONTROLLER_WINDOWS_PATH='C:\repo\windows-window.ps1'
# Read by make_payload from the sourced production script.
# shellcheck disable=SC2034
WEZTERM_GUI_WINDOWS='C:\Program Files\WezTerm\wezterm-gui.exe'
export FAKE_CONTROLLER_RECORDS="$fake_dir/records"
export FAKE_CONTROLLER_ACTIVE="$fake_dir/controller-active"
export FAKE_CONTROLLER_OVERLAP="$fake_dir/controller-overlap"
export FAKE_CONTROLLER_RESULT=$launched
export FAKE_CONTROLLER_EXIT=0
export FAKE_CONTROLLER_SLEEP=0.25
preflight() { return 0; }
lock_timeout_seconds() { printf '10\n'; }
interop_lock_timeout_seconds() { printf '10\n'; }

run_pair() {
  local first=$1 second=$2
  : >"$FAKE_CONTROLLER_RECORDS"
  rm -rf -- "$FAKE_CONTROLLER_ACTIVE"
  rm -f -- "$FAKE_CONTROLLER_OVERLAP"
  main "$first" >"$fake_dir/pair-1.out" 2>"$fake_dir/pair-1.err" &
  local first_pid=$!
  main "$second" >"$fake_dir/pair-2.out" 2>"$fake_dir/pair-2.err" &
  local second_pid=$!
  wait "$first_pid" || fail "first concurrent invocation failed: $first"
  wait "$second_pid" || fail "second concurrent invocation failed: $second"
  assert_eq '2' "$(wc -l <"$FAKE_CONTROLLER_RECORDS")" 'concurrent controller call count'
  [[ ! -e "$FAKE_CONTROLLER_OVERLAP" ]] || fail 'controller calls overlapped'
}

same_dir="$test_root/same-directory"
other_dir="$test_root/other-directory"
mkdir -p "$same_dir" "$other_dir"
run_pair "$same_dir" "$same_dir"
run_pair "$same_dir" "$other_dir"

make_identity "$canonical"
timeout_payload=$(make_payload "$canonical") || fail 'make hard-timeout payload'
controller_timeout_seconds() { printf '1\n'; }
export FAKE_CONTROLLER_SLEEP=3
before_ns=$(date +%s%N)
controller_timeout_status=0
run_controller_with_timeout "$timeout_payload" >/dev/null 2>"$fake_dir/controller-timeout.err" || controller_timeout_status=$?
controller_elapsed_ms=$((($(date +%s%N) - before_ns) / 1000000))
assert_eq '124' "$controller_timeout_status" 'controller process-group hard timeout status'
(( controller_elapsed_ms < 2500 )) || fail "controller hard timeout exceeded bound: ${controller_elapsed_ms}ms"
rmdir "$FAKE_CONTROLLER_ACTIVE" 2>/dev/null || true
controller_timeout_seconds() { printf '15\n'; }
export FAKE_CONTROLLER_SLEEP=0.25

make_identity "$(realpath "$same_dir")"
path_lock_file="/tmp/herdr-open-$PATH_HASH.lock"
path_lock_ready="$fake_dir/path-lock-ready"
(
  exec {held_path_fd}>"$path_lock_file"
  flock "$held_path_fd"
  : >"$path_lock_ready"
  sleep 5
) &
path_holder=$!
while [[ ! -f "$path_lock_ready" ]]; do sleep 0.01; done
lock_timeout_seconds() { printf '1\n'; }
path_lock_status=0
main "$same_dir" >/dev/null 2>"$fake_dir/path-lock.err" || path_lock_status=$?
assert_eq '1' "$path_lock_status" 'directory lock timeout exit'
assert_file_contains "$fake_dir/path-lock.err" '等待目录启动锁超时' 'directory lock timeout diagnostic'
kill "$path_holder" 2>/dev/null || true
wait "$path_holder" 2>/dev/null || true

interop_lock_ready="$fake_dir/interop-lock-ready"
(
  exec {held_interop_fd}>/tmp/herdr-open-windows-interop.lock
  flock "$held_interop_fd"
  : >"$interop_lock_ready"
  sleep 5
) &
interop_holder=$!
while [[ ! -f "$interop_lock_ready" ]]; do sleep 0.01; done
lock_timeout_seconds() { printf '10\n'; }
interop_lock_timeout_seconds() { printf '1\n'; }
interop_lock_status=0
main "$same_dir" >/dev/null 2>"$fake_dir/interop-lock.err" || interop_lock_status=$?
assert_eq '1' "$interop_lock_status" 'interop lock timeout exit'
assert_file_contains "$fake_dir/interop-lock.err" '等待 Windows interop 锁超时；尚未查询或创建窗口' 'interop lock timeout diagnostic'
kill "$interop_holder" 2>/dev/null || true
wait "$interop_holder" 2>/dev/null || true

if (( failures > 0 )); then
  printf '%d herdr-open test(s) failed\n' "$failures" >&2
  exit 1
fi

echo HERDR_OPEN_TESTS_OK
