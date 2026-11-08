# Herdr 目录级 Win32 窗口启动器实施计划

Record status: Completed with recorded residual limitations

Source: `docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md` @ `0c34a1074464c44bb9951607456a83afa5078a19`

> **历史执行记录：** 以下步骤、技能要求、命令及验证结果记录原工作流，不作为当前执行入口。旧路径与新位置的对应关系见 [迁移映射](../../matt-skills-setup/migration.md)。

旧执行框架说明（封存原文，仅用于追溯）：

```text
> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.
```

**Goal:** 把现有 mux-first `herdr-open` 替换为 Win32 窗口控制器，使一个规范目录确定性对应一个持久 Herdr named session，并且该 session 同一时间最多拥有一个独立 WezTerm GUI 窗口。

**Architecture:** Bash 入口只负责路径规范化、确定性身份、每目录锁、全局 Windows interop 锁和结果呈现；一个由 chezmoi 部署到 WSL 的固定 PowerShell helper 在单次 Windows 调用内完成健康检查、进程/顶层窗口枚举、已有窗口恢复置前、新 GUI 启动和 HWND 注册等待。Herdr named session 是唯一持久状态；WezTerm workspace 仅作为诊断参数，任何 mux pane、GUI socket 或 `wezterm cli` 结果都不参与窗口查重。

**Tech Stack:** Bash 5、PowerShell 5.1、Win32 User32/Shell32 P/Invoke、CIM 只读进程查询、jq、coreutils、util-linux `flock`、shellcheck、chezmoi 2.66.1、Herdr 0.8.2、WezTerm stable `20240203-110809-5046fc22`。

**Spec:** `docs/specs/2026-08-17-herdr-wezterm-cli-launcher-design.md`

## Global Constraints

- 当前仓库只 apply 到 Linux Server / WSL；Windows（包括 Git Bash）继续被 `.chezmoiignore` 全量排除。
- WSL 分发版固定为 `Ubuntu`，用户固定为 `yuming`，Herdr 固定路径为 `/home/yuming/.local/bin/herdr`。
- Windows WezTerm 固定为 stable `20240203-110809-5046fc22`；GUI 可执行文件固定解析为已安装目录中的 `wezterm-gui.exe`。
- `herdr-open` 接受且只接受一个已经存在的目录，始终使用该目录的 `realpath`，不提升到 Git root。
- 第一版不额外统一 `/mnt/c` 路径字母大小写；使用正常 WSL shell 补全产生的路径，符号链接按 `realpath` 指向同一身份。
- 一个规范目录确定性映射到一个 Herdr session ID、`herdr-<12-hex>` Win32 class 和诊断用 WezTerm workspace；不建立持久映射数据库。
- Herdr named session 存在但没有匹配 GUI 进程/窗口时，必须启动新 GUI 并把同一 `--session` 传给 Herdr。
- 匹配 GUI 已活跃或正在注册 HWND 时，禁止启动第二个 GUI；多个匹配对象或查询失败时 fail closed。
- 每个活跃 Herdr 窗口必须使用独立 `wezterm-gui.exe --always-new-process --no-auto-connect` 进程。
- 目录锁与 HWND 注册等待各自最多 10 秒；锁顺序固定为目录锁在前、全局 Windows interop 锁在后。
- 所有 Windows interop 子调用串行；PowerShell helper 的一次事务持有全局 interop 锁直至返回。
- Windows 拒绝 `SetForegroundWindow` 时报告窗口已存在和置前未确认，返回非零，禁止补开窗口。
- Herdr/WSL 非零退出时由 `CloseOnCleanExit` 保留窗口；启动器不自动重启、杀进程或替换窗口。
- Windows `.wezterm.lua` 不进入 Git 或 chezmoi target；修改前必须创建带时间戳备份。
- 不执行 `herdr session stop/delete`，不删除任何 Herdr session、socket、日志或恢复状态。
- 新 launcher 未通过候选目录真实环境验收前，不得覆盖 `~/.local/bin/herdr-open`。
- 不修改 Windows Terminal `settings.json`，不实现跨虚拟桌面切换，不 push、不 merge。

## File Map

- Create: `dot_local/lib/herdr-open/windows-window.ps1` — 固定的 Windows 事务、Win32 P/Invoke、进程命令行解析和结构化 JSON 结果。
- Create: `tests/test-herdr-open-windows.ps1` — PowerShell 纯函数、fixture 分类、argv round-trip 和结果 schema 测试。
- Rewrite: `dot_local/bin/executable_herdr-open` — WSL CLI、确定性身份、两级锁、payload 编码和结果呈现。
- Rewrite: `tests/test-herdr-open.sh` — Bash 路径/身份/锁/JSON 协议测试，删除全部 mux-first mock。
- Preserve: `dot_config/herdr/config.toml`、`tests/verify-herdr-config.sh` — 已通过验证的 Herdr 快捷键配置，不在本轮改写。
- External modify/backup: `C:\Users\26677\.wezterm.lua` — 删除动态 title handler，继续保留宿主尺寸、字体、剪贴板键和 `CloseOnCleanExit`。
- Update during execution: `docs/exec-plans/active/2026-08-17-herdr-wezterm-cli-launcher.md` — 勾选步骤并记录真实证据；最终验收后移动到 `completed/`。

## Stable Controller Contract

Bash 使用 UTF-8 JSON 构造 payload，再以 base64 ASCII 参数传给 PowerShell helper。payload schema 固定为：

```json
{
  "schema_version": 1,
  "action": "open",
  "window_class": "herdr-cf6297e82dd8",
  "workspace": "herdr-chezmoi-cf6297e82dd8",
  "title": "Herdr — chezmoi",
  "wezterm_gui": "C:\\Program Files\\WezTerm\\wezterm-gui.exe",
  "wsl_exe": "C:\\Windows\\System32\\wsl.exe",
  "distro": "Ubuntu",
  "directory": "/mnt/c/Users/26677/.local/share/chezmoi",
  "herdr_bin": "/home/yuming/.local/bin/herdr",
  "session_id": "chezmoi-cf6297e82dd8",
  "registration_timeout_ms": 10000
}
```

PowerShell stdout 必须只有一行 JSON：

```json
{
  "schema_version": 1,
  "outcome": "launched",
  "code": "window_registered",
  "pid": 1234,
  "hwnd": 5678,
  "foreground": true,
  "title_set": true,
  "elapsed_ms": 742,
  "message": ""
}
```

允许的结果和进程退出码：

| Exit | `outcome` | `code` | 含义 |
|---:|---|---|---|
| 0 | `launched` | `window_registered` | 新 GUI 的 PID/HWND 已精确注册 |
| 0 | `existing` | `window_activated` | 已有 HWND 已恢复且成为 foreground |
| 69 | `existing` | `foreground_denied` | 窗口存在，但 Windows 未接受置前请求 |
| 75 | `launching` | `registration_timeout` | 唯一精确进程仍存活但 HWND 未在期限内出现 |
| 70 | `error` | `interop_unhealthy`、`query_failed`、`ambiguous_state`、`launch_failed` 或 `process_exited` | 未创建窗口或无法安全确认状态 |

`pid`、`hwnd`、`foreground` 和 `title_set` 在不适用时为 JSON `null`。Bash 必须同时验证 exit code、schema 和枚举值；未知组合按 `query_failed` 处理，禁止创建额外窗口。

## Superseded Implementation Record

- Herdr 快捷键配置已实现、测试并纳入 chezmoi；整理后的提交为 `00f0350`。
- 旧 launcher 及测试整理后的提交为 `660bf79`，但其 headless mux pane、unix domain、GUI socket、`list-clients`、Explorer `.lnk` handoff 和 workspace guard 均被新 spec 明确废弃。
- WezTerm stable 已安装到 `C:\Program Files\WezTerm`；当前 `.wezterm.lua` SHA-256 为 `5df1c4f2ef5a468319e61088681706444e5277b1ecc57e2853184c934121e540`。
- 旧 launcher 已部署到 `~/.local/bin/herdr-open`。它必须保留到候选实现通过真实环境 gate，不能被边写边覆盖。
- 旧路径的关键失败是 GUI socket 无法查询、冷启动注册超过 10 秒，以及“session 存在但 GUI 已关闭”被 mux workspace 错误阻止重连。
- 2026-08-19 探测已证明独立 GUI 的 HWND/PID 可区分；单窗口典型 Working Set 106–109 MiB、Private Memory 193–196 MiB，资源成本已被规格接受。
- Herdr 最低版本为 0.8.2；该版本已修复 WSL/ConPTY 下 OSC palette reply 泄漏。不得用 launcher、zsh 启动时序或输入过滤补丁掩盖同类故障。

---

### Task 1: 以 TDD 建立 Win32 窗口控制器

**Files:**
- Create: `tests/test-herdr-open-windows.ps1`
- Create: `dot_local/lib/herdr-open/windows-window.ps1`

**Interfaces:**
- Consumes: 上述 base64 JSON payload；Windows PowerShell 5.1；`wezterm-gui.exe`；`wsl.exe`。
- Produces: `Split-WindowsCommandLine`、`Join-WindowsCommandLine`、`Resolve-HerdrWindowState`、`Get-HerdrWindowSnapshot`、`Invoke-HerdrWindowTransaction`；stdout/exit code 严格符合 Stable Controller Contract。

- [x] **Step 1: 写失败的 PowerShell fixture 与 argv 测试**

创建 `tests/test-herdr-open-windows.ps1`，使用自带断言而不引入 Pester：

```powershell
param([Parameter(Mandatory = $true)][string]$HelperPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Assert-Equal($Expected, $Actual, [string]$Label) {
  if ($Expected -ne $Actual) {
    throw "$Label expected <$Expected>, got <$Actual>"
  }
}

if (-not (Test-Path -LiteralPath $HelperPath -PathType Leaf)) {
  throw "helper missing: $HelperPath"
}
. $HelperPath -LibraryOnly

$cases = @(
  @{ Name = 'absent'; Processes = @(); Windows = @(); Expected = 'absent' },
  @{ Name = 'launching'; Processes = @(@{ pid = 11 }); Windows = @(); Expected = 'launching' },
  @{ Name = 'active'; Processes = @(@{ pid = 11 }); Windows = @(@{ pid = 11; hwnd = 21 }); Expected = 'active' },
  @{ Name = 'orphan-class'; Processes = @(); Windows = @(@{ pid = 99; hwnd = 29 }); Expected = 'abnormal' },
  @{ Name = 'duplicate-process'; Processes = @(@{ pid = 11 }, @{ pid = 12 }); Windows = @(); Expected = 'abnormal' },
  @{ Name = 'duplicate-window'; Processes = @(@{ pid = 11 }); Windows = @(@{ pid = 11; hwnd = 21 }, @{ pid = 11; hwnd = 22 }); Expected = 'abnormal' }
)
foreach ($case in $cases) {
  $state = Resolve-HerdrWindowState -Processes $case.Processes -Windows $case.Windows
  Assert-Equal $case.Expected $state.kind $case.Name
}

$argv = @(
  'start', '--always-new-process', '--no-auto-connect',
  '--class', 'herdr-a1b2c3d4e5f6', '--workspace', 'herdr-project-a1b2c3d4e5f6', '--',
  'C:\Windows\System32\wsl.exe', '-d', 'Ubuntu', '--cd',
  '/mnt/c/Users/26677/项目 space''quote"tail\end', '--exec',
  '/home/yuming/.local/bin/herdr', '--session', 'project-a1b2c3d4e5f6'
)
$roundTrip = Split-WindowsCommandLine (Join-WindowsCommandLine $argv)
Assert-Equal ($argv -join "`0") ($roundTrip -join "`0") 'CommandLineToArgvW round trip'

$invalidJson = '{"schema_version":2,"action":"open"}'
$invalidPayload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($invalidJson))
$invalidOutput = & "$PSHOME\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass `
  -File $HelperPath -PayloadBase64 $invalidPayload
Assert-Equal 70 $LASTEXITCODE 'invalid payload exit'
$invalidResult = $invalidOutput | ConvertFrom-Json
Assert-Equal 'error' $invalidResult.outcome 'invalid payload outcome'
Assert-Equal 'query_failed' $invalidResult.code 'invalid payload code'

Write-Output 'HERDR_WINDOWS_CONTROLLER_TESTS_OK'
```

- [x] **Step 2: 运行 RED，确认缺少 helper 而失败**

Run:

```bash
test_win=$(wslpath -w "$PWD/tests/test-herdr-open-windows.ps1")
helper_win=$(wslpath -w "$PWD/dot_local/lib/herdr-open/windows-window.ps1")
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
  -File "$test_win" -HelperPath "$helper_win"
```

Expected: nonzero with `helper missing`; if WSL interop itself reports `UtilAcceptVsock ... failed 110`, record `interop_unhealthy` and stop without writing implementation code until the same no-op command succeeds.

- [x] **Step 3: 实现命令行 round-trip、Win32 枚举和纯状态分类**

创建 `dot_local/lib/herdr-open/windows-window.ps1`。文件顶部参数和 Win32 声明固定为：

```powershell
param(
  [switch]$LibraryOnly,
  [string]$PayloadBase64
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;

public static class HerdrNativeWindow {
  public delegate bool EnumWindowsProc(IntPtr hwnd, IntPtr lParam);

  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc callback, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr hwnd, int command);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hwnd, StringBuilder value, int length);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool SetWindowText(IntPtr hwnd, string value);
  [DllImport("shell32.dll", SetLastError = true)] public static extern IntPtr CommandLineToArgvW(string commandLine, out int argc);
  [DllImport("kernel32.dll")] public static extern IntPtr LocalFree(IntPtr memory);
}
'@
```

函数接口固定为：`Split-WindowsCommandLine(string) -> string[]`、`Join-WindowsCommandLine(string[]) -> string`、`Test-HerdrPayload(payload) -> void/throw`、`Get-HerdrProcessCandidates(payload) -> object[]`、`Get-HerdrTopLevelWindows(class) -> object[]`、`Get-HerdrWindowSnapshot(payload) -> {processes,windows}`、`Resolve-HerdrWindowState(processes,windows) -> {kind,process,window}`、`Set-HerdrWindowForeground(hwnd) -> bool`、`Start-HerdrWindow(payload) -> Process`、`Invoke-HerdrWindowTransaction(payload)` 和 `Write-HerdrResult(result,exitCode)`。

`Split-WindowsCommandLine` 必须调用 `CommandLineToArgvW` 并在 `finally` 中 `LocalFree`；测试不能用同一个自写 parser 自证正确。`Join-WindowsCommandLine` 对每个参数执行以下规则：无空白且无双引号时原样返回；否则外包双引号，普通反斜杠原样保留，引号前的连续反斜杠数变为 `2n+1`，结尾连续反斜杠数变为 `2n`，再用单个空格连接所有参数。

`Resolve-HerdrWindowState` 使用以下完整分类，不增加第五种正常状态：

```powershell
function Resolve-HerdrWindowState([object[]]$Processes, [object[]]$Windows) {
  if ($Processes.Count -eq 0 -and $Windows.Count -eq 0) {
    return [pscustomobject]@{ kind = 'absent'; process = $null; window = $null }
  }
  if ($Processes.Count -eq 1 -and $Windows.Count -eq 0) {
    return [pscustomobject]@{ kind = 'launching'; process = $Processes[0]; window = $null }
  }
  if ($Processes.Count -eq 1 -and $Windows.Count -eq 1 -and
      [int]$Processes[0].pid -eq [int]$Windows[0].pid) {
    return [pscustomobject]@{ kind = 'active'; process = $Processes[0]; window = $Windows[0] }
  }
  return [pscustomobject]@{ kind = 'abnormal'; process = $null; window = $null }
}
```

payload validation 必须拒绝以下任一情况：schema 不是整数 1、action 不是 `open`、class 不匹配 `^herdr-[0-9a-f]{12}$`、session/workspace 含非 `[A-Za-z0-9._-]` 字符、workspace 不等于 `herdr-<session_id>`、class 或 session hash 后缀不等于 directory UTF-8 SHA-256 前 12 位、distro 不是 `Ubuntu`、Herdr/WSL 路径不是固定值、WezTerm GUI 不在两个批准安装路径之一、directory 不是绝对 Linux 路径、字符串含 NUL、timeout 不是整数 10000。validation 失败返回 exit 70/code `query_failed`，且不得调用 `Start-Process`。

进程候选必须同时满足：镜像路径与 payload `wezterm_gui` 大小写不敏感相等；解析后的 argv 包含独立的 `--always-new-process`、`--class <exact>`、`--workspace <exact>`；`--` 后的子命令 argv 与 payload 中 `wsl_exe`、distro、directory、herdr_bin、session_id 全部精确相等。只读进程命令行可使用 `Get-CimInstance Win32_Process -Filter "Name='wezterm-gui.exe'"`；禁止用 CIM/WMI 创建进程。

顶层窗口候选必须 `IsWindowVisible`，`HerdrNativeWindow.GetClassName` 的 Unicode 结果精确等于 payload class，并保留 HWND 与 PID。任何 class window 无法映射到精确进程候选都会由分类进入 `abnormal`。

- [x] **Step 4: 实现单次 Windows 事务和严格 JSON 结果**

`Invoke-HerdrWindowTransaction` 按固定顺序执行：

```text
验证 payload 字段和 allowlist
-> 在 2 秒内运行 wsl.exe -d Ubuntu --exec /usr/bin/true
-> 枚举精确进程与 HWND
-> absent: Start-Process -PassThru 后轮询该精确 PID/HWND
-> launching: 不 Start-Process，轮询现有精确 PID/HWND
-> active: ShowWindowAsync(SW_RESTORE) + SetWindowText + SetForegroundWindow
-> abnormal/query exception: exit 70，禁止启动
```

Windows -> WSL health gate 使用 `ProcessStartInfo`，不经 shell：

```powershell
$healthInfo = [Diagnostics.ProcessStartInfo]::new()
$healthInfo.FileName = $Payload.wsl_exe
$healthInfo.Arguments = Join-WindowsCommandLine @('-d', 'Ubuntu', '--exec', '/usr/bin/true')
$healthInfo.UseShellExecute = $false
$healthInfo.CreateNoWindow = $true
$health = [Diagnostics.Process]::Start($healthInfo)
if (-not $health.WaitForExit(2000)) {
  $health.Kill()
  throw 'Windows to WSL health check timed out'
}
if ($health.ExitCode -ne 0) {
  throw "Windows to WSL health check exited $($health.ExitCode)"
}
```

该异常在任何 GUI 查询/创建前映射为 exit 70/code `interop_unhealthy`，不能被外层通用 catch 改写成 `query_failed`。

启动 argv 必须精确为：

```powershell
$argv = @(
  'start', '--always-new-process', '--no-auto-connect',
  '--class', $Payload.window_class,
  '--workspace', $Payload.workspace,
  '--', $Payload.wsl_exe,
  '-d', $Payload.distro,
  '--cd', $Payload.directory,
  '--exec', $Payload.herdr_bin,
  '--session', $Payload.session_id
)
$process = Start-Process -FilePath $Payload.wezterm_gui -ArgumentList (Join-WindowsCommandLine $argv) -PassThru
```

轮询间隔 50ms，deadline 使用 `Stopwatch` 与 `registration_timeout_ms`；进程提前退出返回 `process_exited`，进程仍存活但 HWND 超时返回 `registration_timeout`。发现 HWND 后用 `HerdrNativeWindow.SetWindowText` 尽力设置标题；失败只令 `title_set=false`，不改变 launched/existing 主结果。`Write-HerdrResult` 使用 `ConvertTo-Json -Compress -Depth 4` 和 `[Console]::Out.WriteLine()` 输出一行后 `exit $ExitCode`，不得在 stdout 写诊断文本。

主入口必须只接受 base64 JSON，不把动态字段当 PowerShell 源码：

```powershell
if (-not $LibraryOnly) {
  try {
    $json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($PayloadBase64))
    $payload = $json | ConvertFrom-Json
    Invoke-HerdrWindowTransaction $payload
  } catch {
    Write-HerdrResult ([pscustomobject]@{
      schema_version = 1; outcome = 'error'; code = 'query_failed'
      pid = $null; hwnd = $null; foreground = $null; title_set = $null
      elapsed_ms = 0; message = $_.Exception.Message
    }) 70
  }
}
```

- [x] **Step 5: 运行 GREEN、语法检查和禁用项扫描**

Run:

```bash
test_win=$(wslpath -w "$PWD/tests/test-herdr-open-windows.ps1")
helper_win=$(wslpath -w "$PWD/dot_local/lib/herdr-open/windows-window.ps1")
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
  -File "$test_win" -HelperPath "$helper_win"
rg -n 'CreateShortcut|WScript\.Shell|--domain|--attach|wezterm cli|list-clients|gui-sock' \
  dot_local/lib/herdr-open/windows-window.ps1 tests/test-herdr-open-windows.ps1
git diff --check
```

Expected: `HERDR_WINDOWS_CONTROLLER_TESTS_OK`; `rg` exits 1 with no matches; whitespace check exits 0.

- [x] **Step 6: 提交 Win32 控制器原子变更**

```bash
git add dot_local/lib/herdr-open/windows-window.ps1 tests/test-herdr-open-windows.ps1
git commit -m "feat(herdr): add Win32 window controller"
```

Execution record (2026-08-20): RED proved the helper was absent, then exposed Unicode `CommandLineToArgvW` marshaling and the 64-byte session boundary. GREEN printed `HERDR_WINDOWS_CONTROLLER_TESTS_OK`; syntax, Win32 enumeration, forbidden-token and diff checks passed. Initial commit `4938b76`; task review found unreadable CIM process metadata could be skipped and misclassified as `absent`. Fix round 1 added a transaction-level no-start regression and commit `3ee9602`; scoped re-review marked the finding ADDRESSED with no new breakage. Deferred Minor: broaden controller outcome/nullability and health/candidate coverage during final whole-branch review if it becomes merge-blocking.

---

### Task 2: 以 TDD 重写 Bash CLI 编排层

**Files:**
- Rewrite: `tests/test-herdr-open.sh`
- Rewrite: `dot_local/bin/executable_herdr-open`

**Interfaces:**
- Consumes: one directory argument；Task 1 helper；Stable Controller Contract；`realpath`、`sha256sum`、`flock`、`jq`、`timeout`、`setsid`、`wslpath`。
- Produces: globals `PATH_HASH`、`SESSION_ID`、`WORKSPACE_ID`、`WINDOW_CLASS`、`ORIGINAL_BASENAME`；base64 payload；用户可见 stdout/stderr/exit code。

- [x] **Step 1: 用新协议重写 shell RED 测试**

保留现有 `mktemp`、`fail`、`assert_eq` 和 source guard 测试结构，但删除所有 WezTerm CLI、mux、pane、client、shortcut 和 handoff mock。新 `tests/test-herdr-open.sh` 必须覆盖：

```text
现有目录、符号链接、Unicode/空格/单引号路径和不存在目录
SESSION_ID=<slug>-<12hex>、WORKSPACE_ID=herdr-<session>、WINDOW_CLASS=herdr-<12hex>
payload 解码后 12 个字段和值精确匹配，特殊目录仍是一个 JSON 字符串
launched/window_registered -> exit 0，stdout 报告新窗口和绝对目录
existing/window_activated -> exit 0，stdout 报告已有窗口已请求激活
launched 或 existing 且 title_set=false -> 保持主 exit code，stderr 追加“标题设置失败但窗口身份不受影响”警告
existing/foreground_denied + exit 69 -> stdout 报告已有窗口，stderr 报告置前未确认
launching/registration_timeout + exit 75 -> stderr 报告精确进程仍在启动，禁止补开
error 五种 code + exit 70 -> stderr 保留 controller message，禁止重试
无效 JSON、未知 schema、exit/result 不一致 -> fail closed
同目录两个调用串行；不同目录的 controller mock 同时活动数始终 <= 1
目录锁与全局锁各自在 1 秒测试 override 下超时并给出不同错误
生产脚本不包含旧 mux/shortcut token
```

controller mock 接收 `-PayloadBase64`，解码后把调用记录到共享目录，并按 `FAKE_CONTROLLER_RESULT` 输出一行 JSON。并发测试用 `mkdir "$fake_dir/controller-active"` 作为原子占用标志；若第二个 mock 在标志存在时进入，则写入 `controller-overlap`，最终断言该文件不存在。

身份与协议测试至少包含以下实际断言：

```bash
canonical=$(canonicalize_directory "$test_root/repo/nested") || fail 'canonicalize existing directory'
make_identity "$canonical"
expected_hash=$(printf '%s' "$canonical" | sha256sum)
expected_hash=${expected_hash%% *}
assert_eq "nested-${expected_hash:0:12}" "$SESSION_ID" 'session id'
assert_eq "herdr-$SESSION_ID" "$WORKSPACE_ID" 'workspace id'
assert_eq "herdr-${expected_hash:0:12}" "$WINDOW_CLASS" 'window class'

payload_base64=$(make_payload "$canonical") || fail 'make payload'
payload=$(printf '%s' "$payload_base64" | base64 --decode)
assert_eq '1' "$(jq -r '.schema_version' <<<"$payload")" 'payload schema'
assert_eq 'open' "$(jq -r '.action' <<<"$payload")" 'payload action'
assert_eq "$canonical" "$(jq -r '.directory' <<<"$payload")" 'directory stays one JSON string'
assert_eq "$SESSION_ID" "$(jq -r '.session_id' <<<"$payload")" 'payload session'
assert_eq "$WINDOW_CLASS" "$(jq -r '.window_class' <<<"$payload")" 'payload class'
```

结果分类使用表驱动测试，不允许模糊接受未知结果：

```bash
assert_result 0  '{"schema_version":1,"outcome":"launched","code":"window_registered","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":80,"message":""}' 0
assert_result 0  '{"schema_version":1,"outcome":"launched","code":"window_registered","pid":41,"hwnd":51,"foreground":false,"title_set":false,"elapsed_ms":80,"message":"title failed"}' 0
assert_result 0  '{"schema_version":1,"outcome":"existing","code":"window_activated","pid":41,"hwnd":51,"foreground":true,"title_set":true,"elapsed_ms":20,"message":""}' 0
assert_result 69 '{"schema_version":1,"outcome":"existing","code":"foreground_denied","pid":41,"hwnd":51,"foreground":false,"title_set":true,"elapsed_ms":20,"message":"denied"}' 69
assert_result 75 '{"schema_version":1,"outcome":"launching","code":"registration_timeout","pid":41,"hwnd":null,"foreground":null,"title_set":null,"elapsed_ms":10000,"message":"registering"}' 75
assert_result 70 '{"schema_version":1,"outcome":"error","code":"ambiguous_state","pid":null,"hwnd":null,"foreground":null,"title_set":null,"elapsed_ms":4,"message":"two candidates"}' 70
assert_result 0  '{"schema_version":2,"outcome":"launched","code":"window_registered"}' 1
```

这里的 `assert_result <controller-exit> <json> <expected-main-exit>` 把 mock 结果送入 `handle_controller_result`，捕获真实返回码；最后一项必须 fail closed。

- [x] **Step 2: 运行 RED，证明旧 launcher 不符合新协议**

Run:

```bash
bash tests/test-herdr-open.sh
```

Expected: nonzero；至少失败于缺少 `WINDOW_CLASS` 或发现 `--prefer-mux`。记录首个真实失败，不在 RED 阶段兼容旧函数。

- [x] **Step 3: 删除旧 mux-first 分支并实现确定性身份与依赖预检**

从生产脚本删除 `run_wezterm*`、handoff/shortcut、pane/client 查询、workspace guard 和 Explorer 逻辑。新的固定常量与身份函数为：

```bash
HERDR_BIN=/home/yuming/.local/bin/herdr
POWERSHELL_BIN=/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe
WSL_EXE='C:\Windows\System32\wsl.exe'
PATH_HASH=
SESSION_ID=
WORKSPACE_ID=
WINDOW_CLASS=
ORIGINAL_BASENAME=

make_identity() {
  local canonical=$1 slug
  ORIGINAL_BASENAME=$(basename -- "$canonical")
  PATH_HASH=$(printf '%s' "$canonical" | sha256sum)
  PATH_HASH=${PATH_HASH%% *}
  slug=$(printf '%s' "$ORIGINAL_BASENAME" | LC_ALL=C \
    sed -E 's/[^A-Za-z0-9._-]+/-/g; s/^-+//; s/-+$//' | LC_ALL=C cut -b 1-51)
  [[ -n "$slug" ]] || slug=workspace
  SESSION_ID="${slug}-${PATH_HASH:0:12}"
  WORKSPACE_ID="herdr-$SESSION_ID"
  WINDOW_CLASS="herdr-${PATH_HASH:0:12}"
}
```

`resolve_wezterm_gui` 只接受 `C:\Program Files\WezTerm\wezterm-gui.exe` 或 `C:\Users\26677\AppData\Local\Programs\WezTerm\wezterm-gui.exe` 对应的 WSL 文件；`resolve_controller` 从 launcher 自身路径解析 `../lib/herdr-open/windows-window.ps1`，再用 `wslpath -w` 转成 PowerShell `-File` 参数。preflight 不调用 Windows 程序，只验证 WSL/distro/user、本地命令、Herdr、PowerShell、helper 和 GUI 文件；interop health 由 controller 在任何 GUI 副作用前完成。

- [x] **Step 4: 实现 payload、两级锁和 controller 结果分类**

payload 使用 `jq -cn` 构造并用 `jq -r '@base64'` 编码。核心调用顺序必须为：

```bash
open_locked() (
  local canonical=$1 path_fd interop_fd payload output status
  exec {path_fd}>"/tmp/herdr-open-$PATH_HASH.lock"
  flock -w "$(lock_timeout_seconds)" "$path_fd" ||
    die "等待目录启动锁超时：$canonical；禁止补开第二个窗口"

  exec {interop_fd}>/tmp/herdr-open-windows-interop.lock
  flock -w "$(interop_lock_timeout_seconds)" "$interop_fd" ||
    die '等待 Windows interop 锁超时；尚未查询或创建窗口'

  payload=$(make_payload "$canonical") || return 1
  output=$(run_controller_with_timeout "$payload")
  status=$?
  handle_controller_result "$canonical" "$status" "$output"
)
```

`run_controller_with_timeout` 使用现有已验证的 `timeout` + `setsid` 进程组终止模式，hard timeout 设为 15 秒，用于覆盖 controller 内 2 秒 health gate、10 秒 HWND 注册和固定开销；被 hard timeout 杀死时返回 124，并报告“Windows controller 超出总期限，状态未知，禁止补开”。不得自动杀 controller 已经创建的 GUI PID。

`handle_controller_result` 先用 jq 验证 Stable Controller Contract 的字段类型，再严格匹配 exit/outcome/code。它不得自行查询 Herdr session；`launched` 只表示 GUI 注册，Herdr 的同一 `--session` 参数负责创建或连接 named session。

用户可见输出固定包含可审计字段：

```text
herdr-open: 已打开 Herdr 窗口：<absolute-path> (pid=<pid>, hwnd=<hwnd>, registration=<elapsed_ms>ms)
herdr-open: 该目录的 Herdr 窗口已经存在，已请求激活：<absolute-path> (pid=<pid>, hwnd=<hwnd>)
```

`foreground_denied` 使用第二行 stdout，再在 stderr 输出“窗口存在，但 Windows 未确认置前”；`registration_timeout` 在 stderr 包含 PID。`title_set=false` 在主结果之外追加 warning，不改变主退出码。

- [x] **Step 5: 运行 GREEN、并发测试和旧逻辑扫描**

Run:

```bash
bash tests/test-herdr-open.sh
shellcheck dot_local/bin/executable_herdr-open tests/test-herdr-open.sh
rg -n -- '--prefer-mux|list-clients|gui-sock|CreateShortcut|WScript\.Shell|--domain unix|--attach|\.lnk|herdr session list' \
  dot_local/bin/executable_herdr-open tests/test-herdr-open.sh
git diff --check
```

Expected: `HERDR_OPEN_TESTS_OK`; shellcheck exits 0；`rg` exits 1 with no matches；whitespace check exits 0。

- [x] **Step 6: 运行两层完整自动测试并提交**

Run:

```bash
test_win=$(wslpath -w "$PWD/tests/test-herdr-open-windows.ps1")
helper_win=$(wslpath -w "$PWD/dot_local/lib/herdr-open/windows-window.ps1")
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
  -File "$test_win" -HelperPath "$helper_win"
bash tests/test-herdr-open.sh
bash tests/verify-herdr-config.sh
shellcheck dot_local/bin/executable_herdr-open tests/test-herdr-open.sh tests/verify-herdr-config.sh
git diff --check
```

Expected: three success markers、shellcheck 和 whitespace 全部通过。

Commit:

```bash
git add dot_local/bin/executable_herdr-open tests/test-herdr-open.sh
git commit -m "refactor(herdr): use Win32 window lifecycle"
```

Execution record (2026-08-20): RED failed at missing `WINDOW_CLASS` against the untouched mux-first launcher. GREEN printed `HERDR_OPEN_TESTS_OK`; Task 1 controller tests and Herdr config tests also passed, alongside ShellCheck, forbidden-token scan and diff check. The implementation enforces the corrected exact 12-field payload, strict nine-field result schema, directory-then-global lock order and 15-second hard controller bound. Commit `d759240`; task review found no Critical, Important or Minor issues and explicitly kept live GUI acceptance outside this task.

---

### Task 3: 修正并验证 Windows WezTerm 宿主配置

**Files:**
- External backup: `C:\Users\26677\.wezterm.lua.before-herdr-win32-<yyyyMMdd-HHmmss>`
- External modify: `C:\Users\26677\.wezterm.lua`
- Temporary staging: `/tmp/herdr-wezterm-win32/.wezterm.lua`

**Interfaces:**
- Consumes: 已安装 WezTerm stable；当前 config SHA-256 `5df1c4f2ef5a468319e61088681706444e5277b1ecc57e2853184c934121e540`。
- Produces: 无 mux/domain/动态 title handler 的 Herdr 专用宿主配置；Windows target 仍不进入 chezmoi。

- [x] **Step 1: 只读确认当前配置和 WezTerm 版本**

Run:

```bash
sha256sum /mnt/c/Users/26677/.wezterm.lua
'/mnt/c/Program Files/WezTerm/wezterm.exe' --version
rg -n 'unix_domains|default_gui_startup_args|gui-startup|format-window-title|disable_default_key_bindings|exit_behavior' \
  /mnt/c/Users/26677/.wezterm.lua
```

Expected: hash 与已记录值一致；版本为 `20240203-110809-5046fc22`；当前只命中 `format-window-title`、`disable_default_key_bindings` 和 `exit_behavior`。若 hash 漂移，先展示 diff 并保留现场，不能用计划内旧内容覆盖用户新改动。

- [x] **Step 2: 在临时目录生成修订配置**

使用 `apply_patch` 创建 `/tmp/herdr-wezterm-win32/.wezterm.lua`，内容等于当前配置但完整删除：

```lua
wezterm.on('format-window-title', function(tab)
  if tab.window_title and tab.window_title ~= '' then
    return tab.window_title
  end
  return 'Herdr'
end)
```

保留 `default_prog`、160×48、`MesloLGS NF` 14、隐藏 tab bar、禁用默认键、仅复制粘贴键和 `CloseOnCleanExit`。不得新增 `unix_domains`、`default_gui_startup_args` 或 `gui-startup`。

- [x] **Step 3: 验证 staged config**

Run:

```bash
staged_win=$(wslpath -w /tmp/herdr-wezterm-win32/.wezterm.lua)
'/mnt/c/Program Files/WezTerm/wezterm.exe' --config-file "$staged_win" show-keys --lua
'/mnt/c/Program Files/WezTerm/wezterm.exe' --config-file "$staged_win" ls-fonts --text Herdr
rg -n 'unix_domains|default_gui_startup_args|gui-startup|format-window-title' \
  /tmp/herdr-wezterm-win32/.wezterm.lua
```

Expected: config 命令 exit 0；仅有两项显式 clipboard 绑定；字体解析为 `MesloLGS NF`；最终 `rg` exits 1。

- [x] **Step 4: 备份、复制并核验 Windows target**

用固定 PowerShell script block 的 `param($source)` 传递 staged Windows 路径；先复制现有 target 到 `.before-herdr-win32-<timestamp>`，再复制 staged 文件：

```bash
staged_win=$(wslpath -w /tmp/herdr-wezterm-win32/.wezterm.lua)
backup_win=$(powershell.exe -NoProfile -NonInteractive -Command \
  '& { param($source)
     $ErrorActionPreference = "Stop"
     $target = Join-Path $HOME ".wezterm.lua"
     $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
     $backup = "$target.before-herdr-win32-$stamp"
     Copy-Item -LiteralPath $target -Destination $backup
     Copy-Item -LiteralPath $source -Destination $target
     [Console]::Out.Write($backup)
   }' "$staged_win")
printf '%s\n' "$backup_win" | tee /tmp/herdr-wezterm-win32/backup-path.txt
```

完成后运行：

```bash
cmp /tmp/herdr-wezterm-win32/.wezterm.lua /mnt/c/Users/26677/.wezterm.lua
sha256sum /mnt/c/Users/26677/.wezterm.lua
'/mnt/c/Program Files/WezTerm/wezterm.exe' --config-file 'C:\Users\26677\.wezterm.lua' show-keys --lua
```

Expected: byte-for-byte 相同，config loads，记录新 hash 和唯一备份路径。此 task 不创建 Git commit。

Execution record (2026-08-20): Windows WezTerm `20240203-110809-5046fc22` 与预检 hash 匹配。只删除了动态 `format-window-title` handler；新 target SHA-256 为 `e50e6766a2d1240c370cf07c479dce85736c527ce8740e90d4547fb02f0d79b7`。备份 `C:\Users\26677\.wezterm.lua.before-herdr-win32-20260820-172700` 的 SHA-256 为原始值 `5df1c4f2ef5a468319e61088681706444e5277b1ecc57e2853184c934121e540`。staged/target byte-for-byte 相同，配置加载、字体解析和禁用项扫描均通过；独立 task review 为零 findings。本 task 未创建 Git commit、窗口或 Herdr runtime 变更。

---

### Task 4: 在临时候选目录完成真实 Win32 技术验收

**Files:**
- Temporary render: `/tmp/herdr-open-candidate/.local/bin/herdr-open`
- Temporary render: `/tmp/herdr-open-candidate/.local/lib/herdr-open/windows-window.ps1`
- Runtime only: 精确识别的 WezTerm GUI PID/HWND 和现有 Herdr named sessions。

**Interfaces:**
- Consumes: Tasks 1–3；未部署的 chezmoi source；用户指定的 chezmoi 与 CS229 两个目录。
- Produces: 不覆盖正式 launcher 的真实进程/HWND/重连/并发证据；用户人工验收入口。

- [x] **Step 1: 确认 interop 健康且没有任务遗留 probe**

依次执行，不并行：

```bash
powershell.exe -NoProfile -NonInteractive -Command '[Console]::Out.Write("WSL_TO_WINDOWS_OK")'
powershell.exe -NoProfile -NonInteractive -Command \
  '& "$env:WINDIR\System32\wsl.exe" -d Ubuntu --exec /usr/bin/true; exit $LASTEXITCODE'
```

Expected: marker 输出且两个命令 exit 0。随后只读列出 WezTerm HWND、对应 PID/image/command line，并检查 argv 中的 `--class herdr-*`，同时列出 Windows TEMP 中 `herdr-open-*`。旧 mux window 由用户手动关闭；不得停止 Herdr sessions。若出现 `UtilAcceptVsock ... failed 110`，Task 4 停止，禁止启动 GUI。

只读进程清单命令为：

```bash
powershell.exe -NoProfile -NonInteractive -Command '
  $rows = foreach ($p in (Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "wezterm-gui.exe" })) {
    $gui = Get-Process -Id $p.ProcessId -ErrorAction SilentlyContinue
    [pscustomobject]@{
      pid = $p.ProcessId
      hwnd = if ($null -eq $gui) { 0 } else { $gui.MainWindowHandle.ToInt64() }
      image = $p.ExecutablePath
      command_line = $p.CommandLine
    }
  }
  $rows | ConvertTo-Json -Compress
  Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Filter "herdr-open-*" -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty FullName
'
```

- [x] **Step 2: 渲染候选布局并验证 source 一致性**

Run:

```bash
candidate=/tmp/herdr-open-candidate
mkdir -p "$candidate/.local/bin" "$candidate/.local/lib/herdr-open"
chezmoi --source "$PWD" cat ~/.local/bin/herdr-open \
  --output "$candidate/.local/bin/herdr-open"
chezmoi --source "$PWD" cat ~/.local/lib/herdr-open/windows-window.ps1 \
  --output "$candidate/.local/lib/herdr-open/windows-window.ps1"
chmod 755 "$candidate/.local/bin/herdr-open"
cmp dot_local/bin/executable_herdr-open "$candidate/.local/bin/herdr-open"
cmp dot_local/lib/herdr-open/windows-window.ps1 \
  "$candidate/.local/lib/herdr-open/windows-window.ps1"
```

Expected: both `cmp` exit 0；正式 `~/.local/bin/herdr-open` 仍与旧 deployed source 对应，没有被本 task 覆盖。

- [ ] **Step 3: 验证首次启动、Win32 精确注册和性能**

从没有活跃目标 GUI 的 chezmoi 目录运行候选入口五次冷启动；每次在成功后记录 PID、HWND、class、完整 process argv、`elapsed_ms`，然后由用户正常 detach 或手动关闭 GUI，确认 named session 仍存在再进行下一次：

```bash
/tmp/herdr-open-candidate/.local/bin/herdr-open \
  /mnt/c/Users/26677/.local/share/chezmoi
/home/yuming/.local/bin/herdr session list
```

Expected: 每次返回 `window_registered`；GUI PID/HWND 每次更新；class 始终 `herdr-cf6297e82dd8`；Herdr session 始终 `chezmoi-cf6297e82dd8`；单次 PID 到 HWND 注册不超过 10 秒。记录五次典型耗时，不能只记录最快值。

- [ ] **Step 4: 验证同 session 单窗口和已有窗口激活**

保持 chezmoi GUI 打开，再运行同一候选命令。运行前后分别记录匹配 class 的 PID/HWND 数量。

Expected: 始终为一个 PID、一个 HWND；不产生新 GUI；若 `SetForegroundWindow` 被接受则 exit 0/`window_activated`，被 Windows 拒绝则 exit 69/`foreground_denied`，两者都满足“不补开窗口”。不把跨虚拟桌面切换列为通过条件。

- [ ] **Step 5: 验证同目录并发与不同目录隔离**

在目标没有活跃 GUI 时，同时启动两个同目录候选调用；等待两者结束并保留各自输出：

```bash
candidate=/tmp/herdr-open-candidate/.local/bin/herdr-open
probe_dir=$(mktemp -d)
"$candidate" /mnt/c/Users/26677/.local/share/chezmoi \
  >"$probe_dir/first.out" 2>"$probe_dir/first.err" &
first_pid=$!
"$candidate" /mnt/c/Users/26677/.local/share/chezmoi \
  >"$probe_dir/second.out" 2>"$probe_dir/second.err" &
second_pid=$!
wait "$first_pid"; first_status=$?
wait "$second_pid"; second_status=$?
printf 'first=%s second=%s\n' "$first_status" "$second_status"
sed -n '1,20p' "$probe_dir/first.out" "$probe_dir/first.err" \
  "$probe_dir/second.out" "$probe_dir/second.err"
```

确认两个结果分别为 launched 与 existing/activated，且只存在一个精确 PID/HWND。随后启动 CS229：

```bash
/tmp/herdr-open-candidate/.local/bin/herdr-open /home/yuming/self_study/CS229
```

Expected: 同目录并发只触发一次 `Start-Process`；chezmoi 与 CS229 分别拥有不同 PID、HWND、class、workspace 和 named session。检查日志时间戳，任何两个 PowerShell controller 事务都没有重叠。

- [x] **Step 6: 验证 session 存在但 GUI 不存在时重新连接**

在 Herdr TUI 中使用 `prefix+q` 正常 detach，确认对应 GUI PID/HWND 消失且 `herdr session list` 仍保留同一 session。再次运行同一路径候选入口。

Expected: 创建新 GUI PID/HWND，命令行仍传入同一 `--session`，恢复原 Herdr workspace。此步骤是本次架构修正的核心 gate；失败时不得部署。

- [ ] **Step 7: 验证故障窗口、快捷键与 OSC 风险**

用户手工检查：窗口约 160×48、字体 MesloLGS NF 14、tab bar 隐藏；Herdr pane/tab/split 快捷键按 spec 工作；WezTerm 只截获 `Ctrl+Shift+C/V`。另用独立 class 启动失败探针：

```bash
powershell.exe -NoProfile -NonInteractive -Command '
  $exe = "C:\Program Files\WezTerm\wezterm-gui.exe"
  $arguments = "start --always-new-process --no-auto-connect --class herdr-exit-probe --workspace herdr-exit-probe -- C:\Windows\System32\wsl.exe -d Ubuntu --exec /bin/sh -c `"exit 23`""
  $process = Start-Process -FilePath $exe -ArgumentList $arguments -PassThru
  [Console]::Out.Write($process.Id)
'
```

Expected: `CloseOnCleanExit` 保留错误窗口；检查后由用户手动关闭。

观察 Herdr 首屏是否再次出现 OSC `rgb:` 残片。若出现：保留窗口和只读证据，在 `docs/exec-plans/product-debt-tracker.md` 记录 Herdr 0.8.0 兼容性阻塞，本 task 不修改 launcher，也不宣称产品验收通过。

- [ ] **Step 8: 获取用户对候选实现的手工验收**

向用户报告 PID/HWND、重复调用、detach/reconnect、性能、快捷键和 OSC 结果。只有用户明确确认候选行为符合预期，Task 5 才能覆盖正式入口；否则正式 deployed launcher 保持不变。

若用户拒绝候选实现，恢复 Task 3 的宿主配置并验证：

```bash
backup_win=$(</tmp/herdr-wezterm-win32/backup-path.txt)
powershell.exe -NoProfile -NonInteractive -Command \
  '& { param($backup)
     $ErrorActionPreference = "Stop"
     $target = Join-Path $HOME ".wezterm.lua"
     Copy-Item -LiteralPath $backup -Destination $target -Force
   }' "$backup_win"
'/mnt/c/Program Files/WezTerm/wezterm.exe' --config-file 'C:\Users\26677\.wezterm.lua' show-keys --lua
```

不得删除 named session；候选目录留到证据记录完成后再按精确路径清理。

Execution record (2026-08-20): interop、候选渲染与 source byte identity 均通过，正式 launcher 未被覆盖。现场验证先后发现并以 TDD 修复 PowerShell `$PID` 变量冲突（`00db985`）和 argv parser 嵌套数组（`aefee61`），两轮独立 review 均归零。修复后首次有效冷启动为 PID `36148` / HWND `2233920`，controller `1256ms`、wall `1702ms`；用户使用 `prefix+q` 后 GUI 消失而 session 保持 running。再次启动为 PID `47320` / HWND `2430752`，controller `1251ms`、wall `1766ms`，精确恢复同一 `chezmoi-cf6297e82dd8` session 和原 Herdr workspace；再次 detach 后 GUI 为 0、session 仍 running。与此同时，用户截图复现大量 palette index/`rgb:` OSC reply 残片，因此 Step 7 和候选产品验收被 `PD-2026-08-20-01` 阻塞；为避免重复产生损坏窗口，五轮冷启动、activation、并发、CS229 与 failure-probe 未继续。随后用户显式授权仅为继续人工检验而执行 Task 5 pilot apply；该授权不解除 OSC 产品阻塞，也不构成候选验收。

---

### Task 5: 精确 apply 新的 WSL launcher targets 作为人工测试 pilot

**Files:**
- Deploy: `~/.local/bin/herdr-open`
- Deploy: `~/.local/lib/herdr-open/windows-window.ps1`
- Preserve deployed: `~/.config/herdr/config.toml`

**Interfaces:**
- Consumes: 用户显式授权在 Task 4 产品验收仍被 OSC 阻塞时部署核心 launcher 供人工测试；当前 checkout 作为权威 chezmoi source。
- Produces: 可直接调用的 `herdr-open` pilot 与其 Win32 helper；不产生 Windows chezmoi target，不代表产品验收通过。

- [x] **Step 1: 重新运行自动验证和精确渲染检查**

Run:

```bash
test_win=$(wslpath -w "$PWD/tests/test-herdr-open-windows.ps1")
helper_win=$(wslpath -w "$PWD/dot_local/lib/herdr-open/windows-window.ps1")
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
  -File "$test_win" -HelperPath "$helper_win"
bash tests/test-herdr-open.sh
bash tests/verify-herdr-config.sh
shellcheck dot_local/bin/executable_herdr-open tests/test-herdr-open.sh tests/verify-herdr-config.sh
chezmoi --source "$PWD" cat ~/.local/bin/herdr-open
chezmoi --source "$PWD" cat ~/.local/lib/herdr-open/windows-window.ps1
git diff --check
```

Expected: three success markers；shellcheck 和 whitespace 通过；两个 target 均能从当前 checkout 渲染。

- [x] **Step 2: 审查并 apply 精确两个 target**

用户已明确要求不备份旧入口。不得创建回滚副本；直接审查和 apply：

```bash
chezmoi --source "$PWD" diff --no-pager --use-builtin-diff \
  ~/.local/bin/herdr-open ~/.local/lib/herdr-open/windows-window.ps1
chezmoi --source "$PWD" apply --verbose --force --no-tty --use-builtin-diff \
  ~/.local/bin/herdr-open ~/.local/lib/herdr-open/windows-window.ps1
```

Expected: diff/apply 只涉及上述两个 WSL target；没有 Windows path，没有 Herdr session/runtime path。

- [x] **Step 3: 验证 deployed bytes、权限与入口行为**

Run:

```bash
test -x ~/.local/bin/herdr-open
test "$(command -v herdr-open)" = /home/yuming/.local/bin/herdr-open
cmp dot_local/bin/executable_herdr-open ~/.local/bin/herdr-open
cmp dot_local/lib/herdr-open/windows-window.ps1 \
  ~/.local/lib/herdr-open/windows-window.ps1
chezmoi --source "$PWD" diff --no-pager --use-builtin-diff \
  ~/.local/bin/herdr-open ~/.local/lib/herdr-open/windows-window.ps1
```

Expected: both `cmp` exit 0；post-apply diff empty。此 task 不自动调用正式入口，窗口行为由用户随后手工检验。

若 post-apply 验证失败，立即停止并保留失败证据；未经用户新的明确授权，不恢复 Windows 配置、不覆盖 WSL target，也不执行 `herdr session stop/delete`。

此 task 不创建 Git commit；source 已由 Tasks 1–2 的原子提交保存。

Execution record (2026-08-20): fresh controller、launcher、config tests 与 render/diff gate 全部通过。首次 exact two-target apply 在 launcher 已写入后因 helper 父目录不存在而 fail-stop；未调用入口、未回滚、未触碰 session/config。随后只创建精确目录 `/home/yuming/.local/lib/herdr-open`（755）并只 apply 缺失 helper。最终 launcher SHA-256 `beb76b57d381215785df2efa2ceaeee6e1618d9d8ff1cb7094a1ab76be55f3e8`、mode 755、PATH 正确；helper SHA-256 `cfacefebd66f52456771d7d64242ff91141bf65d126e75e15e5ac83e07e04665`、mode 644；双 target post-diff 为空，Herdr config hash 保持 `a2380a826f1bf2d6528a90e48388cdf689d6e32d2c569697b0db910a13623046`。用户要求的不备份边界得到遵守，独立 review 零 findings。该结果在执行当时仅表示 pilot ready，OSC blocker 尚未解除；后续解决记录见下一段。

OSC resolution record (2026-08-20): 用户授权中断开发期 server 后，官方 stable updater 将 Herdr 0.8.0 升级到 0.8.2；所有 named session 仅停止、未删除。0.8.2 server 以 protocol 20 恢复原 `chezmoi-cf6297e82dd8` session，两次真实 pane read 均无 palette index、`rgb:` 或截断 OSC 残片，用户独立测试后确认显示没有问题。`PD-2026-08-20-01` 因此解除产品验收阻塞。

---

### Task 6: 最终人工验收与计划归档

**Files:**
- Move after acceptance: `docs/exec-plans/active/2026-08-17-herdr-wezterm-cli-launcher.md` -> `docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md`
- Update for accepted residual keyboard limitation: `docs/exec-plans/tech-debt-tracker.md`
- Clarify intended versus verified Tab bindings: `docs/specs/2026-08-17-herdr-wezterm-cli-launcher-design.md`

**Interfaces:**
- Consumes: deployed Task 5；Task 4/5 自动证据；用户的手工验收结论。
- Produces: 完整 verification record 和已归档计划；不 push、不 merge。

- [x] **Step 1: 让用户用正式入口重复核心工作流**

用户从至少两个目录运行正式 `herdr-open`，手工完成：已有窗口激活、pane/tab/split 快捷键、正常 detach、同 session 新 GUI 重连、错误窗口保留。记录用户原话、日期和任何不符合项。自动检查不能替代此步骤。

Execution record (2026-08-20): 用户对正式入口的总体现场结论为“可以了，只是目前这个tab快捷键没有办法切换标签页”，随后明确要求把问题记录到技术债并结束当前 spec。该裁决接受核心工作流与 OSC 修复，同时把 direct `Ctrl+Tab` / `Ctrl+Shift+Tab` 缺陷作为 `TD-2026-08-20-01` 延后；不表示两个 direct chord 已通过，也不补造未采集的逐项 PID/HWND、foreground、并发、五轮 registration 或错误窗口 probe 证据。

- [x] **Step 2: 记录最终 Verification Record**

在本计划末尾追加 `## Verification Record`，记录：

```text
Win32 helper 与 Bash tests 的 success markers
WezTerm version、config hash 和 backup path
两个目录的规范路径/session/workspace/class/PID/HWND
五次 PID->HWND registration elapsed_ms
同目录并发 Start-Process 次数
detach 前后 session ID 与新旧 PID/HWND
foreground accepted/denied 的真实结果
interop health 与 OSC palette leak 结果
精确 chezmoi diff/apply/post-diff
用户手工验收原话和日期
```

- [x] **Step 3: 运行交付前完整验证**

Run:

```bash
test_win=$(wslpath -w "$PWD/tests/test-herdr-open-windows.ps1")
helper_win=$(wslpath -w "$PWD/dot_local/lib/herdr-open/windows-window.ps1")
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
  -File "$test_win" -HelperPath "$helper_win"
bash tests/test-herdr-open.sh
bash tests/verify-herdr-config.sh
shellcheck dot_local/bin/executable_herdr-open tests/test-herdr-open.sh tests/verify-herdr-config.sh
/home/yuming/.local/bin/herdr config check
git diff --check main...HEAD
git diff --check
git status --short --branch
```

Expected: all automated checks pass；除本计划的 progress/verification、accepted technical-debt tracker 与 design limitation edits 外没有未提交 implementation/config 变更。

- [x] **Step 4: 归档计划并提交证据**

```bash
git mv \
  docs/exec-plans/active/2026-08-17-herdr-wezterm-cli-launcher.md \
  docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md
git add docs/exec-plans/completed/2026-08-17-herdr-wezterm-cli-launcher.md \
  docs/exec-plans/tech-debt-tracker.md \
  docs/specs/2026-08-17-herdr-wezterm-cli-launcher-design.md
git commit -m "docs(plan): complete herdr Win32 launcher rollout"
git status --short --branch
```

Expected: plan 位于 `completed/`；提交包含 completed plan、technical-debt tracker 与 design spec 三个实际文档路径；工作树 clean。停止在 topic branch，等待用户单独授权 push 或 merge。

## Verification Record

### 结论与用户验收

- 日期：2026-08-20（Asia/Shanghai）。
- 用户对 OSC 修复的原话：“我这边显示没有问题了，应该是修复了”。Herdr 0.8.2 的两次真实 pane read 均未出现 palette index、`rgb:` 或截断 OSC 残片；OSC blocker 已解除。
- 用户对正式入口的原话：“可以了，只是目前这个tab快捷键没有办法切换标签页”。这接受除 direct Tab 快捷键外的现场核心工作流；该缺陷已记录为 `TD-2026-08-20-01`，可靠退路是 `prefix+n` / `prefix+p`。
- 用户随后明确接受以该残余技术债结束当前 spec。此接受不把 direct `Ctrl+Tab` / `Ctrl+Shift+Tab` 标为通过，也不把未执行的计划探针改写为已执行。
- 用户最终裁决（2026-08-21）：“算了，能用就别改了，将其记为技术债然后结束当前轮次迭代。”因此 lifecycle review 的两个实现风险分别以 `TD-2026-08-21-01` 和 `TD-2026-08-21-02` 接受并延后，本轮不修改实现。

### 已通过的自动与静态证据

- Win32 helper tests：`HERDR_WINDOWS_CONTROLLER_TESTS_OK`。
- Bash launcher tests：`HERDR_OPEN_TESTS_OK`。
- Herdr config verification：`config: ok`、`HERDR_CONFIG_OK`；deployed `herdr config check` 也通过。
- `shellcheck`、`git diff --check main...HEAD` 和 `git diff --check` 均通过。
- WezTerm：`20240203-110809-5046fc22`；Windows config SHA-256 `e50e6766a2d1240c370cf07c479dce85736c527ce8740e90d4547fb02f0d79b7`。
- Windows config backup：`C:\Users\26677\.wezterm.lua.before-herdr-win32-20260820-172700`，SHA-256 `5df1c4f2ef5a468319e61088681706444e5277b1ecc57e2853184c934121e540`。
- Deployed Herdr config SHA-256 `a2380a826f1bf2d6528a90e48388cdf689d6e32d2c569697b0db910a13623046`；launcher SHA-256 `beb76b57d381215785df2efa2ceaeee6e1618d9d8ff1cb7094a1ab76be55f3e8`；helper SHA-256 `cfacefebd66f52456771d7d64242ff91141bf65d126e75e15e5ac83e07e04665`。
- Launcher/helper source 与 deployed bytes 的 `cmp` 均 exit 0；精确两个 target 的 chezmoi post-diff 为空。

### 已取得的真实窗口与 session 证据

- `/mnt/c/Users/26677/.local/share/chezmoi` → session `chezmoi-cf6297e82dd8`、workspace `herdr-chezmoi-cf6297e82dd8`、class `herdr-cf6297e82dd8`。
- 有效 cold start：PID `36148` / HWND `2233920`，controller `1256ms`、wall `1702ms`。
- 用户以 `prefix+q` detach 后该 GUI 消失，`chezmoi-cf6297e82dd8` session 仍为 running。
- 同目录 reconnect：新 PID `47320` / HWND `2430752`，controller `1251ms`、wall `1766ms`，连接同一 session/workspace；再次 detach 后 GUI 为 0、session 仍为 running。
- `/home/yuming/self_study/CS229` 的确定性身份为 session `CS229-fb344ed69a1c`、workspace `herdr-CS229-fb344ed69a1c`、class `herdr-fb344ed69a1c`；最终 Task 6 未采集该目录的 PID/HWND。

### 明确未执行或未采集的计划证据

- 因早期 OSC blocker，原计划的五次 PID→HWND registration、同目录并发 Start-Process 计数、CS229 现场窗口、foreground accepted/denied 与独立错误窗口 probe 未继续执行。
- 最终用户验收没有附带上述逐项 PID/HWND/elapsed 数据；这些历史缺口在用户明确接受残余技术债并结束 spec 的裁决下作为 verification limitation 保留，不予伪造。
- direct Tab 故障的只读诊断确认：正式 WSL 启动路径未传递 WezTerm host-detection 环境，外部配置未启用 Kitty keyboard protocol；legacy `Ctrl+Shift+Tab` 编码 `CSI 1;5Z` 不被 Herdr 0.8.2 parser 接受。用户原话未区分两个 direct chord，故二者均不标为已通过。
- Lifecycle read-only implementation review 在 `68560cd` 快照上的原 verdict 为 `REJECT`：正常 Herdr named-session/pane persistence 属于有明确 stop/delete 边界的设计行为；但精确匹配 WezTerm PID 在 registration deadline 后仍无可见 HWND 时，代码可持续返回 `launching` 并永久 veto replacement（`TD-2026-08-21-01`）。最终 Windows snapshot 没有匹配 `wezterm-gui.exe`，因此这是 code-reachable risk，不是 active leaked GUI 的现场复现；用户已明确接受将其延后，而非推翻 review 结论。
- 同一 review 未发现 lock-order cycle、永久 waiter 或已证明的 lock leak；10 秒 acquisition wait 短于合法最长 15 秒 controller critical section，只构成有界 false-timeout/starvation 风险（`TD-2026-08-21-02`）。正常已观察 registration 约 1–2 秒，未观察到用户可见 occurrence。
- 未修改 launcher、zsh、Herdr/WezTerm/Windows Terminal 配置；未发送 synthetic keystrokes，未创建或关闭 GUI，未 stop/delete named session。

### 归档裁决

Step 1 按用户总体接受与明确 close-spec 裁决完成，保留 `TD-2026-08-20-01`、`TD-2026-08-21-01` 与 `TD-2026-08-21-02`；Step 2 如实记录；Step 3 在文档编辑后完整重跑；Step 4 将本计划移入 `completed/` 并以原子文档提交归档。规格索引继续使用 `Current`：仓库的 `Current` 表示当前有效设计，并非 active execution plan 状态，因此无需改为不存在的 completed spec 状态。
