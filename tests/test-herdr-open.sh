#!/usr/bin/env bash
set -uo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
script="$repo_root/dot_local/bin/executable_herdr-open"
test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT
TMPDIR="$test_root/tmp"
mkdir -p "$TMPDIR"
export TMPDIR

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

test -f "$script" || {
  printf 'expected implementation to be absent for the red run: %s\n' "$script" >&2
  exit 1
}

# shellcheck source=../dot_local/bin/executable_herdr-open
# shellcheck disable=SC1091
source "$script"
WINDOWS_TEMP_DIR=$TMPDIR
production_preflight=$(declare -f preflight)
production_is_wsl=$(declare -f is_wsl)
production_run_wezterm_with_timeout=$(declare -f run_wezterm_with_timeout 2>/dev/null || true)
production_run_windows_native_wezterm_attach=$(declare -f run_windows_native_wezterm_attach 2>/dev/null || true)
production_cleanup_attach_handoff=$(declare -f cleanup_attach_handoff 2>/dev/null || true)
if [[ -z "$production_run_wezterm_with_timeout" ]]; then
  production_run_wezterm_with_timeout='run_wezterm_with_timeout() { shift; run_wezterm "$@"; }'
fi

mkdir -p "$test_root/repo/nested" "$test_root/项目 空间"
ln -s "$test_root/repo/nested" "$test_root/nested-link"

canonical=$(canonicalize_directory "$test_root/repo/nested") || fail 'canonicalize existing directory'
assert_eq "$(realpath "$test_root/repo/nested")" "$canonical" 'keep passed directory itself'
make_identity "$canonical"
expected_hash=$(printf '%s' "$canonical" | sha256sum)
expected_hash=${expected_hash%% *}
assert_eq "nested-${expected_hash:0:12}" "$SESSION_ID" 'ascii session id'
assert_eq "herdr-$SESSION_ID" "$WORKSPACE_ID" 'workspace id'

linked=$(canonicalize_directory "$test_root/nested-link") || fail 'canonicalize symlink'
assert_eq "$canonical" "$linked" 'symlink identity'

unicode=$(canonicalize_directory "$test_root/项目 空间") || fail 'canonicalize unicode path'
make_identity "$unicode"
unicode_hash=$(printf '%s' "$unicode" | sha256sum)
unicode_hash=${unicode_hash%% *}
assert_eq "workspace-${unicode_hash:0:12}" "$SESSION_ID" 'unicode fallback slug'

long_name=abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghij
mkdir -p "$test_root/$long_name"
make_identity "$(realpath "$test_root/$long_name")"
(( ${#SESSION_ID} <= 64 )) || fail 'session id exceeds 64 ASCII bytes'

if canonicalize_directory "$test_root/missing" >/dev/null 2>&1; then
  fail 'missing directory accepted'
fi

fake_dir="$test_root/fake-wezterm"
mkdir -p "$fake_dir"
calls="$fake_dir/calls"
: >"$calls"
FAKE_MODE=existing

preflight() { return 0; }
lock_timeout_seconds() { printf '10\n'; }
registration_timeout_seconds() { printf '10\n'; }
run_wezterm_with_timeout() {
  shift
  run_wezterm "$@"
}

run_wezterm() {
  printf '%s\n' "$*" >>"$calls"
  if [[ "${1:-} ${2:-} ${3:-}" == 'cli --prefer-mux list' ]]; then
    case "$FAKE_MODE" in
      existing|activation-error|cross-client|client-string|client-invalid-structure)
        jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:7,size:{dpi:96}}]'
        ;;
      duplicate)
        jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:7,size:{dpi:96}},{workspace:$ws,pane_id:8,size:{dpi:96}}]'
        ;;
      invalid)
        printf '{not-json\n'
        ;;
      query-error)
        return 9
        ;;
      *)
        if [[ -f "$fake_dir/registered" ]]; then
          if [[ -f "$fake_dir/attached" ]]; then
            jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:9,size:{dpi:96}}]'
          else
            jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:9,size:{dpi:0}}]'
          fi
        else
          printf '[]\n'
        fi
        ;;
    esac
    return 0
  fi
  if [[ "${1:-} ${2:-} ${3:-}" == 'cli --prefer-mux list-clients' ]]; then
    case "$FAKE_MODE" in
      existing|activation-error|duplicate)
        jq -cn '[{username:"26677",hostname:"test",pid:42,workspace:"",focused_pane_id:7}]'
        ;;
      cross-client)
        jq -cn '[{username:"26677",hostname:"test",pid:84,workspace:"",focused_pane_id:88}]'
        ;;
      client-string)
        jq -cn '[{username:"26677",hostname:"test",pid:42,connection_elapsed:{secs:0,nanos:0},idle_time:{secs:0,nanos:0},workspace:"",focused_pane_id:"7"}]'
        ;;
      client-invalid-structure)
        jq -cn '{clients:[{username:"26677",hostname:"test",pid:42,connection_elapsed:{secs:0,nanos:0},idle_time:{secs:0,nanos:0},workspace:"",focused_pane_id:7}]}'
        ;;
      client-transition)
        printf 'query\n' >>"$fake_dir/client-query-events"
        if (( $(wc -l <"$fake_dir/client-query-events") == 1 )); then
          jq -cn '[{username:"26677",hostname:"test",pid:42,connection_elapsed:{secs:0,nanos:0},idle_time:{secs:0,nanos:0},workspace:"",focused_pane_id:null}]'
        else
          jq -cn '[{username:"26677",hostname:"test",pid:42,connection_elapsed:{secs:0,nanos:0},idle_time:{secs:0,nanos:0},workspace:"",focused_pane_id:9}]'
        fi
        ;;
      client-transition-timeout)
        printf 'query\n' >>"$fake_dir/client-query-events"
        jq -cn '[{username:"26677",hostname:"test",pid:42,connection_elapsed:{secs:0,nanos:0},idle_time:{secs:0,nanos:0},workspace:"",focused_pane_id:null}]'
        ;;
      *)
        if [[ -f "$fake_dir/attached" ]]; then
          jq -cn '[{username:"26677",hostname:"test",pid:42,workspace:"",focused_pane_id:9}]'
        else
          printf '[]\n'
        fi
        ;;
    esac
    return 0
  fi
  if [[ "${1:-} ${2:-} ${3:-}" == 'cli --prefer-mux spawn' ]]; then
    printf '%s\n' "$@" >"$fake_dir/spawn-argv"
    printf 'spawn\n' >>"$fake_dir/spawn-events"
    [[ "$FAKE_MODE" == launch-error ]] && return 9
    [[ "$FAKE_MODE" == invalid-pane-id ]] && { printf 'not-a-pane\n'; return 0; }
    : >"$fake_dir/registered"
    printf '9\n'
    return 0
  fi
  if [[ "${1:-} ${2:-} ${3:-}" == 'cli --prefer-mux activate-pane' ]]; then
    [[ "$FAKE_MODE" != activation-error ]]
    return
  fi
  if [[ "${1:-} ${2:-} ${3:-}" == 'cli --prefer-mux set-window-title' ]]; then
    printf '%s\n' "$@" >"$fake_dir/title-argv"
    [[ "$FAKE_MODE" != title-error ]]
    return
  fi
  if [[ "${1:-} ${2:-} ${3:-}" == 'cli --prefer-mux kill-pane' ]]; then
    rm -f -- "$fake_dir/registered" "$fake_dir/attached"
    return 0
  fi
  case "$1 $2" in
    'cli list')
      case "$FAKE_MODE" in
        existing|activation-error)
          jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:7}]'
          ;;
        duplicate)
          jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:7},{workspace:$ws,pane_id:8}]'
          ;;
        invalid)
          printf '{not-json\n'
          ;;
        query-error)
          return 9
          ;;
        create|title-error|long-lived-create|launch-error)
          if [[ -f "$fake_dir/registered" ]]; then
            jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:9}]'
          else
            printf '[]\n'
          fi
          ;;
        timeout|native-boundary)
          printf '[]\n'
          ;;
        uncertain-live-owner)
          if [[ -f "$fake_dir/registered" ]]; then
            jq -cn --arg ws "$WORKSPACE_ID" '[{workspace:$ws,pane_id:9}]'
          else
            printf '[]\n'
          fi
          ;;
      esac
      ;;
    'cli activate-pane')
      [[ "$FAKE_MODE" != activation-error ]]
      ;;
    'cli set-window-title')
      printf '%s\n' "$@" >"$fake_dir/title-argv"
      [[ "$FAKE_MODE" != title-error ]]
      ;;
    'start --workspace')
      printf '%s\n' "$@" >"$fake_dir/start-argv"
      printf 'start\n' >>"$fake_dir/start-events"
      [[ "$FAKE_MODE" == create || "$FAKE_MODE" == title-error || "$FAKE_MODE" == long-lived-create ]] && : >"$fake_dir/registered"
      [[ "$FAKE_MODE" == long-lived-create ]] && sleep 3
      [[ "$FAKE_MODE" == uncertain-live-owner ]] && sleep 4
      [[ "$FAKE_MODE" == launch-error ]] && return 9
      return 0
      ;;
    *)
      fail "unexpected fake wezterm call: $*"
      return 99
      ;;
  esac
}

native_attach_calls="$fake_dir/native-attach-calls"
: >"$native_attach_calls"
run_windows_native_wezterm_attach() {
  prepare_attach_handoff 1 || return 1
  printf 'start --domain unix --attach --workspace %s\n' "$WORKSPACE_ID" >>"$native_attach_calls"
  if [[ "$FAKE_MODE" == native-handoff-timeout ]]; then
    [[ -n ${ATTACH_SHORTCUT_PATH:-} && -f ${ATTACH_SHORTCUT_PATH:-} ]] || fail 'shortcut was not retained through Explorer handoff'
    [[ -n ${ATTACH_HANDOFF_MARKER_PATH:-} ]] && : >"$ATTACH_HANDOFF_MARKER_PATH"
    return 124
  fi
  case "$FAKE_MODE" in
    timeout|uncertain-live-owner)
      ;;
    native-attach-error)
      return 9
      ;;
    *)
      : >"$fake_dir/attached"
      ;;
  esac
}

existing_dir="$test_root/existing"
mkdir -p "$existing_dir"
existing_output=$(main "$existing_dir") || fail 'existing workspace activation failed'
assert_eq "herdr-open: 该目录的 Herdr 窗口已经存在，已请求激活：$(realpath "$existing_dir")" "$existing_output" 'existing stdout'
assert_file_contains "$calls" 'cli --prefer-mux activate-pane --pane-id 7' 'activate existing pane'

FAKE_MODE=cross-client
: >"$calls"
if main "$existing_dir" >/dev/null 2>"$fake_dir/cross-client.err"; then
  fail 'unrelated GUI client authorized guarded workspace activation'
fi
assert_file_contains "$fake_dir/cross-client.err" 'GUI 尚不可查询' 'guarded workspace requires exact pane/client association'
if grep -Fq 'cli --prefer-mux activate-pane --pane-id 7' "$calls"; then
  fail 'guarded workspace activated through unrelated GUI client'
fi

transitional_clients='[{"username":"26677","hostname":"test","pid":42,"connection_elapsed":{"secs":0,"nanos":0},"idle_time":{"secs":0,"nanos":0},"workspace":"","focused_pane_id":null}]'
if client_focuses_pane "$transitional_clients" 7; then
  fail 'client without a focused pane authorized exact pane association'
fi

FAKE_MODE=client-string
: >"$calls"
if main "$existing_dir" >/dev/null 2>"$fake_dir/client-string.err"; then
  fail 'string focused_pane_id accepted'
fi
assert_file_contains "$fake_dir/client-string.err" 'list-clients 返回了无效 JSON' 'string focused pane diagnostic'
if grep -Fq 'cli --prefer-mux activate-pane --pane-id 7' "$calls"; then
  fail 'string focused_pane_id authorized activation'
fi

FAKE_MODE=client-invalid-structure
: >"$calls"
if main "$existing_dir" >/dev/null 2>"$fake_dir/client-invalid-structure.err"; then
  fail 'invalid list-clients structure accepted'
fi
assert_file_contains "$fake_dir/client-invalid-structure.err" 'list-clients 返回了无效 JSON' 'invalid client structure diagnostic'
if grep -Fq 'cli --prefer-mux activate-pane --pane-id 7' "$calls"; then
  fail 'invalid list-clients structure authorized activation'
fi

FAKE_MODE=client-transition
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events" "$fake_dir/client-query-events"
: >"$calls"
client_transition_dir="$test_root/client-transition"
mkdir -p "$client_transition_dir"
main "$client_transition_dir" >/dev/null 2>"$fake_dir/client-transition.err" || fail 'null-to-exact client transition did not register'
client_transition_query_count=$(wc -l <"$fake_dir/client-query-events")
client_transition_spawn_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '2' "$client_transition_query_count" 'registration polls after null focused pane'
assert_eq '1' "$client_transition_spawn_count" 'client transition uses one mux spawn'
assert_file_contains "$calls" 'cli --prefer-mux set-window-title --pane-id 9 Herdr — client-transition' 'client transition reaches exact pane acceptance'

FAKE_MODE=client-transition-timeout
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events" "$fake_dir/client-query-events"
: >"$calls"
client_transition_timeout_dir="$test_root/client-transition-timeout"
mkdir -p "$client_transition_timeout_dir"
registration_timeout_seconds() { printf '1\n'; }
client_transition_timeout_status=0
main "$client_transition_timeout_dir" >/dev/null 2>"$fake_dir/client-transition-timeout.err" || client_transition_timeout_status=$?
registration_timeout_seconds() { printf '10\n'; }
client_transition_timeout_query_count=$(wc -l <"$fake_dir/client-query-events")
client_transition_timeout_spawn_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '1' "$client_transition_timeout_status" 'null focused pane deadline status'
(( client_transition_timeout_query_count >= 1 )) || fail 'null focused pane was not polled before deadline'
assert_eq '1' "$client_transition_timeout_spawn_count" 'null focused pane deadline does not respawn'
assert_file_contains "$fake_dir/client-transition-timeout.err" '等待 WezTerm workspace 注册超时' 'null focused pane reaches registration deadline'
if grep -Fq '返回了无效 JSON' "$fake_dir/client-transition-timeout.err"; then
  fail 'null focused pane was classified as malformed before deadline'
fi
if grep -Fq 'cli --prefer-mux set-window-title' "$calls"; then
  fail 'null focused pane authorized title acceptance'
fi

FAKE_MODE=activation-error
: >"$calls"
if main "$existing_dir" >"$fake_dir/activation.out" 2>"$fake_dir/activation.err"; then
  fail 'activation failure accepted'
fi
assert_file_contains "$fake_dir/activation.out" '窗口已经存在，已请求激活' 'activation failure stdout'
assert_file_contains "$fake_dir/activation.err" '窗口存在，但 WezTerm 激活请求失败' 'activation failure diagnostic'
if grep -Fq 'start --workspace' "$calls"; then
  fail 'activation failure spawned another window'
fi

FAKE_MODE=duplicate
: >"$calls"
if main "$existing_dir" >/dev/null 2>"$fake_dir/duplicate.err"; then
  fail 'duplicate workspace accepted'
fi
assert_file_contains "$fake_dir/duplicate.err" '发现多个 WezTerm pane' 'duplicate diagnostic'
if grep -Fq 'start --workspace' "$calls"; then
  fail 'duplicate workspace spawned another window'
fi

FAKE_MODE=invalid
if main "$existing_dir" >/dev/null 2>"$fake_dir/invalid.err"; then
  fail 'invalid JSON accepted'
fi
assert_file_contains "$fake_dir/invalid.err" '返回了无效 JSON' 'invalid JSON diagnostic'

FAKE_MODE=query-error
if main "$existing_dir" >/dev/null 2>"$fake_dir/query.err"; then
  fail 'query failure accepted'
fi
assert_file_contains "$fake_dir/query.err" '无法查询 WezTerm pane' 'query failure diagnostic'

FAKE_MODE=native-boundary
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/start-events" "$fake_dir/spawn-events"
: >"$native_attach_calls"
: >"$calls"
native_dir="$test_root/native-boundary"
mkdir -p "$native_dir"
registration_timeout_seconds() { printf '1\n'; }
native_status=0
main "$native_dir" >/dev/null 2>"$fake_dir/native-boundary.err" || native_status=$?
registration_timeout_seconds() { printf '10\n'; }
native_spawn_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" 2>/dev/null || true)
native_attach_count=$(wc -l <"$native_attach_calls")
legacy_start_count=$(grep -c '^start$' "$fake_dir/start-events" 2>/dev/null || true)
legacy_start_count=${legacy_start_count:-0}
assert_eq '0' "$native_status" 'Windows-native mux launch succeeds'
assert_eq '1' "$native_spawn_count" 'one prefer-mux spawn request'
assert_eq '1' "$native_attach_count" 'one Windows-native GUI attach request'
assert_eq '0' "$legacy_start_count" 'no WSL-owned GUI start request'

FAKE_MODE=launch-error
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
launch_error_dir="$test_root/launch-error"
mkdir -p "$launch_error_dir"
if main "$launch_error_dir" >/dev/null 2>"$fake_dir/launch-error.err"; then
  fail 'nonzero launch request accepted'
fi
assert_file_contains "$fake_dir/launch-error.err" 'WezTerm mux pane 创建请求失败' 'nonzero launch failure diagnostic'
launch_error_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '1' "$launch_error_count" 'nonzero launch request is not retried'

FAKE_MODE=native-attach-error
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
native_attach_error_dir="$test_root/native-attach-error"
mkdir -p "$native_attach_error_dir"
if main "$native_attach_error_dir" >/dev/null 2>"$fake_dir/native-attach-error.err"; then
  fail 'Windows-native attach failure accepted'
fi
assert_file_contains "$fake_dir/native-attach-error.err" 'Windows-native WezTerm GUI 启动请求失败' 'Windows-native attach failure diagnostic'
[[ ! -f "$fake_dir/registered" ]] || fail 'failed Windows-native attach left an invisible mux pane'

FAKE_MODE=native-handoff-timeout
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
native_handoff_timeout_dir="$test_root/native-handoff-timeout"
mkdir -p "$native_handoff_timeout_dir"
registration_timeout_seconds() { printf '1\n'; }
first_handoff_status=0
main "$native_handoff_timeout_dir" >/dev/null 2>"$fake_dir/native-handoff-first.err" || first_handoff_status=$?
retained_shortcuts=$(find "$TMPDIR" -maxdepth 2 -type f -name 'launch.lnk' | wc -l)
retained_markers=$(find "$TMPDIR" -maxdepth 2 -type f -name 'handoff-attempted' | wc -l)
assert_eq '1' "$first_handoff_status" 'attempted native handoff timeout status'
assert_eq '1' "$retained_shortcuts" 'full spawn timeout retains shortcut while mux guard exists'
assert_eq '1' "$retained_markers" 'full spawn timeout retains handoff marker while mux guard exists'

second_handoff_status=0
main "$native_handoff_timeout_dir" >/dev/null 2>"$fake_dir/native-handoff-second.err" || second_handoff_status=$?
native_handoff_spawn_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" 2>/dev/null || true)
assert_eq '1' "$second_handoff_status" 'native handoff uncertainty retry status'
assert_eq '1' "$native_handoff_spawn_count" 'native handoff timeout retains fail-closed mux guard'
assert_file_contains "$fake_dir/native-handoff-second.err" 'GUI 尚不可查询' 'native handoff retry remains fail-closed'

: >"$fake_dir/attached"
main "$native_handoff_timeout_dir" >"$fake_dir/native-handoff-third.out" 2>"$fake_dir/native-handoff-third.err" || fail 'accepted native handoff guard did not activate'
accepted_shortcuts=$(find "$TMPDIR" -maxdepth 2 -type f -name 'launch.lnk' | wc -l)
accepted_markers=$(find "$TMPDIR" -maxdepth 2 -type f -name 'handoff-attempted' | wc -l)
native_handoff_spawn_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" 2>/dev/null || true)
assert_eq '0' "$accepted_shortcuts" 'exact pane/client acceptance removes retained shortcut'
assert_eq '0' "$accepted_markers" 'exact pane/client acceptance removes retained marker'
assert_eq '1' "$native_handoff_spawn_count" 'accepted handoff guard does not respawn'

rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
main "$native_handoff_timeout_dir" >/dev/null 2>"$fake_dir/native-handoff-guard.err" || true
rm -f -- "$fake_dir/registered"
FAKE_MODE=launch-error
main "$native_handoff_timeout_dir" >/dev/null 2>"$fake_dir/native-handoff-ended.err" || true
ended_shortcuts=$(find "$TMPDIR" -maxdepth 2 -type f -name 'launch.lnk' | wc -l)
ended_markers=$(find "$TMPDIR" -maxdepth 2 -type f -name 'handoff-attempted' | wc -l)
assert_eq '0' "$ended_shortcuts" 'ended mux guard removes retained shortcut before respawn attempt'
assert_eq '0' "$ended_markers" 'ended mux guard removes retained marker before respawn attempt'
registration_timeout_seconds() { printf '10\n'; }

FAKE_MODE=long-lived-create
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
long_lived_dir="$test_root/long-lived-create"
mkdir -p "$long_lived_dir"
before_ns=$(date +%s%N)
main "$long_lived_dir" >/dev/null 2>"$fake_dir/long-lived.err" || fail 'long-lived GUI owner launch failed'
elapsed_ms=$((($(date +%s%N) - before_ns) / 1000000))
(( elapsed_ms < 1500 )) || fail "registration polling waited for GUI owner exit: ${elapsed_ms}ms"
assert_file_contains "$calls" 'cli --prefer-mux set-window-title --pane-id 9 Herdr — long-lived-create' 'long-lived GUI registered before owner exit'
before_ns=$(date +%s%N)
main "$long_lived_dir" >"$fake_dir/long-lived-second.out" 2>"$fake_dir/long-lived-second.err" || fail 'long-lived GUI repeat activation failed'
elapsed_ms=$((($(date +%s%N) - before_ns) / 1000000))
(( elapsed_ms < 1500 )) || fail "GUI owner retained per-directory lock after registration: ${elapsed_ms}ms"
assert_file_contains "$fake_dir/long-lived-second.out" '窗口已经存在，已请求激活' 'long-lived GUI repeat activation stdout'

FAKE_MODE=create
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
isolated_dir_a="$test_root/isolation/a/project"
isolated_dir_b="$test_root/isolation/b/project"
mkdir -p "$isolated_dir_a" "$isolated_dir_b"
main "$isolated_dir_a" >/dev/null 2>"$fake_dir/isolation-a.err" || fail 'first isolated directory launch failed'
mapfile -t isolated_argv_a <"$fake_dir/spawn-argv"
rm -f -- "$fake_dir/registered" "$fake_dir/attached"
main "$isolated_dir_b" >/dev/null 2>"$fake_dir/isolation-b.err" || fail 'second isolated directory launch failed'
mapfile -t isolated_argv_b <"$fake_dir/spawn-argv"
isolation_start_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '2' "$isolation_start_count" 'different directories create distinct windows'
[[ "${isolated_argv_a[5]}" != "${isolated_argv_b[5]}" ]] || fail 'different directories shared a WezTerm workspace'
[[ "${isolated_argv_a[15]}" != "${isolated_argv_b[15]}" ]] || fail 'different directories shared a Herdr session'

FAKE_MODE=create
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
: >"$calls"
create_dir="$test_root/concurrent"
mkdir -p "$create_dir"
main "$create_dir" >"$fake_dir/first.out" 2>"$fake_dir/first.err" &
first_pid=$!
main "$create_dir" >"$fake_dir/second.out" 2>"$fake_dir/second.err" &
second_pid=$!
wait "$first_pid" || fail 'first concurrent invocation failed'
wait "$second_pid" || fail 'second concurrent invocation failed'
start_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '1' "$start_count" 'one spawn for concurrent same-directory calls'
assert_file_contains "$calls" 'cli --prefer-mux set-window-title --pane-id 9 Herdr — concurrent' 'set registered window title'
activation_count=$(grep -c 'cli --prefer-mux activate-pane --pane-id 9' "$calls" || true)
assert_eq '1' "$activation_count" 'second caller activates registered pane'

FAKE_MODE=create
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
main "$unicode" >/dev/null 2>"$fake_dir/unicode.err" || fail 'unicode and space launch failed'
mapfile -t start_argv <"$fake_dir/spawn-argv"
mapfile -t title_argv <"$fake_dir/title-argv"
assert_eq '16' "${#start_argv[@]}" 'exact wezterm mux spawn argv length'
assert_eq 'cli' "${start_argv[0]}" 'exact wezterm spawn argv[0]'
assert_eq '--prefer-mux' "${start_argv[1]}" 'exact wezterm spawn argv[1]'
assert_eq 'spawn' "${start_argv[2]}" 'exact wezterm spawn argv[2]'
assert_eq '--new-window' "${start_argv[3]}" 'exact wezterm spawn argv[3]'
assert_eq '--workspace' "${start_argv[4]}" 'exact wezterm spawn argv[4]'
assert_eq "$WORKSPACE_ID" "${start_argv[5]}" 'exact wezterm spawn argv[5]'
assert_eq '--' "${start_argv[6]}" 'exact wezterm spawn argv[6]'
assert_eq 'C:\Windows\System32\wsl.exe' "${start_argv[7]}" 'exact wezterm spawn argv[7]'
assert_eq '-d' "${start_argv[8]}" 'exact wezterm spawn argv[8]'
assert_eq 'Ubuntu' "${start_argv[9]}" 'exact wezterm spawn argv[9]'
assert_eq '--cd' "${start_argv[10]}" 'exact wezterm spawn argv[10]'
assert_eq "$unicode" "${start_argv[11]}" 'exact wezterm spawn argv[11]'
assert_eq '--exec' "${start_argv[12]}" 'exact wezterm spawn argv[12]'
assert_eq '/home/yuming/.local/bin/herdr' "${start_argv[13]}" 'exact wezterm spawn argv[13]'
assert_eq '--session' "${start_argv[14]}" 'exact wezterm spawn argv[14]'
assert_eq "$SESSION_ID" "${start_argv[15]}" 'exact wezterm spawn argv[15]'
native_attach_argv=$(tail -1 "$native_attach_calls")
assert_eq "start --domain unix --attach --workspace $WORKSPACE_ID" "$native_attach_argv" 'exact Windows-native attach argv'
assert_eq 'Herdr — 项目 空间' "${title_argv[5]}" 'unicode basename remains one title argv'

FAKE_MODE=title-error
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
: >"$calls"
title_error_dir="$test_root/title-error"
mkdir -p "$title_error_dir"
if main "$title_error_dir" >/dev/null 2>"$fake_dir/title.err"; then
  fail 'title failure accepted'
fi
assert_file_contains "$fake_dir/title.err" '窗口已注册，但设置窗口标题失败' 'title failure diagnostic'
FAKE_MODE=existing
main "$title_error_dir" >/dev/null 2>"$fake_dir/title-retry.err" || fail 'title failure retry did not activate existing window'
title_start_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '1' "$title_start_count" 'title failure retry does not spawn another window'

FAKE_MODE=timeout
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
registration_timeout_seconds() { printf '1\n'; }
timeout_dir="$test_root/registration-timeout"
mkdir -p "$timeout_dir"
if main "$timeout_dir" >/dev/null 2>"$fake_dir/timeout.err"; then
  fail 'registration timeout accepted'
fi
assert_file_contains "$fake_dir/timeout.err" '等待 WezTerm workspace 注册超时' 'registration timeout diagnostic'
registration_timeout_seconds() { printf '10\n'; }

FAKE_MODE=uncertain-live-owner
rm -f -- "$fake_dir/registered" "$fake_dir/attached" "$fake_dir/spawn-events"
registration_timeout_seconds() { printf '1\n'; }
lock_timeout_seconds() { printf '1\n'; }
uncertain_dir="$test_root/uncertain-live-owner"
mkdir -p "$uncertain_dir"
first_status=0
main "$uncertain_dir" >/dev/null 2>"$fake_dir/uncertain-first.err" || first_status=$?
second_status=0
main "$uncertain_dir" >/dev/null 2>"$fake_dir/uncertain-second.err" || second_status=$?
uncertain_start_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '1' "$first_status" 'unregistered live owner first timeout status'
assert_eq '1' "$second_status" 'unregistered live owner retry status'
assert_eq '1' "$uncertain_start_count" 'unregistered live owner retry does not start a duplicate'
assert_file_contains "$fake_dir/uncertain-second.err" 'GUI 尚不可查询' 'unregistered live owner retry stays fail-closed'
: >"$fake_dir/registered"
: >"$fake_dir/attached"
lock_timeout_seconds() { printf '2\n'; }
main "$uncertain_dir" >"$fake_dir/uncertain-third.out" 2>"$fake_dir/uncertain-third.err" || fail 'queryable guarded workspace did not activate'
uncertain_start_count=$(grep -c '^spawn$' "$fake_dir/spawn-events" || true)
assert_eq '1' "$uncertain_start_count" 'queryable guarded workspace does not start a duplicate'
assert_file_contains "$fake_dir/uncertain-third.out" '窗口已经存在，已请求激活' 'queryable guard releases for activation'
registration_timeout_seconds() { printf '10\n'; }
lock_timeout_seconds() { printf '10\n'; }

if [[ -n "$production_run_wezterm_with_timeout" ]]; then
  eval "$production_run_wezterm_with_timeout"
  run_wezterm() {
    "$WEZTERM_BIN" "$@"
  }
  hanging_wezterm="$fake_dir/hanging-wezterm"
  # shellcheck disable=SC2016
  printf '%s\n' \
    '#!/usr/bin/env bash' \
    "trap '' TERM" \
    'printf '\''%s\n'\'' "$*" >>"$HANG_WEZTERM_CALLS"' \
    'case $HANG_WEZTERM_MODE in' \
    '  query)' \
    '    [[ $1 == start ]] && exit 0' \
    '    sleep 4' \
    '    ;;' \
    '  self-kill-query)' \
    '    [[ $1 == start ]] && exit 0' \
    '    kill -KILL $$' \
    '    ;;' \
    'esac' >"$hanging_wezterm"
  chmod +x "$hanging_wezterm"
  # shellcheck disable=SC2034
  WEZTERM_BIN=$hanging_wezterm
  HANG_WEZTERM_CALLS="$fake_dir/hanging-calls"
  export HANG_WEZTERM_CALLS HANG_WEZTERM_MODE
  : >"$HANG_WEZTERM_CALLS"
  HANG_WEZTERM_MODE=query
  before=$SECONDS
  run_wezterm_with_timeout 1 cli --prefer-mux list --format json >/dev/null 2>&1
  timeout_status=$?
  elapsed=$((SECONDS - before))
  assert_eq '124' "$timeout_status" 'TERM-ignoring query timeout status'
  (( elapsed <= 3 )) || fail "TERM-ignoring query exceeded hard timeout: ${elapsed}s"
  timeout_query_count=$(grep -c '^cli --prefer-mux list --format json$' "$HANG_WEZTERM_CALLS" || true)
  assert_eq '1' "$timeout_query_count" 'timed out query is not retried'

  : >"$HANG_WEZTERM_CALLS"
  HANG_WEZTERM_MODE=self-kill-query
  run_wezterm_with_timeout 1 cli --prefer-mux list --format json >/dev/null 2>&1
  self_kill_status=$?
  assert_eq '137' "$self_kill_status" 'pre-deadline signal failure status'
  self_kill_query_count=$(grep -c '^cli --prefer-mux list --format json$' "$HANG_WEZTERM_CALLS" || true)
  assert_eq '1' "$self_kill_query_count" 'pre-deadline failed query is not retried'
fi

if [[ -n "$production_run_windows_native_wezterm_attach" ]]; then
  eval "$production_run_windows_native_wezterm_attach"
  [[ -n "$production_cleanup_attach_handoff" ]] && eval "$production_cleanup_attach_handoff"
  fake_powershell="$fake_dir/fake-powershell"
  cat >"$fake_powershell" <<'FAKE_POWERSHELL'
#!/usr/bin/env bash
case ${FAKE_POWERSHELL_MODE:-} in
  hang-after-handoff)
    [[ -n ${HERDR_OPEN_HANDOFF_MARKER_PATH:-} ]] && : >"$HERDR_OPEN_HANDOFF_MARKER_PATH"
    sleep 2
    ;;
  native-nonzero)
    [[ -n ${HERDR_OPEN_HANDOFF_MARKER_PATH:-} ]] && : >"$HERDR_OPEN_HANDOFF_MARKER_PATH"
    printf '{"handoff_attempted":true,"native_exit":9}\n'
    ;;
esac
FAKE_POWERSHELL
  chmod +x "$fake_powershell"
  fake_wezterm_exe="$fake_dir/fake-wezterm.exe"
  : >"$fake_wezterm_exe"
  # Referenced by the production function restored through eval above.
  # shellcheck disable=SC2034
  POWERSHELL_BIN=$fake_powershell
  WEZTERM_BIN=$fake_wezterm_exe
  WORKSPACE_ID=herdr-focused-native-boundary
  PATH_HASH=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
  TMPDIR="$fake_dir/native-tmp"
  mkdir -p "$TMPDIR"
  # Referenced by prepare_attach_handoff through the restored production function.
  # shellcheck disable=SC2034
  WINDOWS_TEMP_DIR=$TMPDIR
  export FAKE_POWERSHELL_MODE

  FAKE_POWERSHELL_MODE=hang-after-handoff
  before_ns=$(date +%s%N)
  attach_timeout_status=0
  run_windows_native_wezterm_attach 1 >/dev/null 2>&1 || attach_timeout_status=$?
  elapsed_ms=$((($(date +%s%N) - before_ns) / 1000000))
  assert_eq '124' "$attach_timeout_status" 'Windows-native attach hard deadline status'
  (( elapsed_ms < 1500 )) || fail "Windows-native attach exceeded global deadline: ${elapsed_ms}ms"
  retained_shortcut_count=$(find "$TMPDIR" -maxdepth 2 -type f -name '*.lnk' | wc -l)
  assert_eq '1' "$retained_shortcut_count" 'uncertain attach retains shortcut until guard end'
  if [[ -n "$production_cleanup_attach_handoff" ]]; then
    cleanup_attach_handoff
  fi
  leftover_shortcut_count=$(find "$TMPDIR" -maxdepth 2 -type f -name '*.lnk' | wc -l)
  assert_eq '0' "$leftover_shortcut_count" 'guard-end cleanup removes uncertain shortcut'

  FAKE_POWERSHELL_MODE=native-nonzero
  native_nonzero_status=0
  run_windows_native_wezterm_attach 1 >/dev/null 2>&1 || native_nonzero_status=$?
  assert_eq '1' "$native_nonzero_status" 'PowerShell native nonzero is not reported as accepted'
  [[ -n "$production_cleanup_attach_handoff" ]] && cleanup_attach_handoff

  prepare_attach_handoff 1 || fail 'prepare interrupted attempted handoff fixture'
  : >"$ATTACH_HANDOFF_MARKER_PATH"
  # Read by cleanup_attach_handoff_on_exit through the sourced production function.
  # shellcheck disable=SC2034
  ATTACH_HANDOFF_RETAIN=0
  cleanup_attach_handoff_on_exit
  interrupted_shortcut_count=$(find "$TMPDIR" -maxdepth 2 -type f -name 'launch.lnk' | wc -l)
  interrupted_marker_count=$(find "$TMPDIR" -maxdepth 2 -type f -name 'handoff-attempted' | wc -l)
  assert_eq '1' "$interrupted_shortcut_count" 'generic exit retains shortcut after attempted handoff marker'
  assert_eq '1' "$interrupted_marker_count" 'generic exit retains attempted handoff marker'
  [[ -n "$production_cleanup_attach_handoff" ]] && cleanup_attach_handoff
fi

lock_dir="$test_root/lock-timeout"
mkdir -p "$lock_dir"
make_identity "$(realpath "$lock_dir")"
exec {held_lock}>"/tmp/herdr-open-$PATH_HASH.lock"
flock "$held_lock"
lock_timeout_seconds() { printf '1\n'; }
if main "$lock_dir" >/dev/null 2>"$fake_dir/lock.err"; then
  fail 'lock timeout accepted'
fi
assert_file_contains "$fake_dir/lock.err" '等待目录启动锁超时' 'lock timeout diagnostic'
flock -u "$held_lock"
exec {held_lock}>&-

eval "$production_preflight"
is_wsl() { return 1; }
if preflight >/dev/null 2>"$fake_dir/non-wsl.err"; then
  fail 'non-WSL preflight accepted'
fi
assert_file_contains "$fake_dir/non-wsl.err" '只支持从 WSL 运行' 'non-WSL diagnostic'
eval "$production_is_wsl"

if (( failures > 0 )); then
  printf '%d herdr-open test(s) failed\n' "$failures" >&2
  exit 1
fi

echo HERDR_OPEN_TESTS_OK
