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
  [DllImport("shell32.dll", EntryPoint = "CommandLineToArgvW", CharSet = CharSet.Unicode, SetLastError = true)]
  public static extern IntPtr CommandLineToArgvWUnicode(string commandLine, out int argc);
  [DllImport("kernel32.dll")] public static extern IntPtr LocalFree(IntPtr memory);
}
'@

function Split-WindowsCommandLine([string]$CommandLine) {
  [int]$argumentCount = 0
  $argumentPointer = [HerdrNativeWindow]::CommandLineToArgvWUnicode($CommandLine, [ref]$argumentCount)
  if ($argumentPointer -eq [IntPtr]::Zero) {
    throw 'CommandLineToArgvW failed'
  }

  try {
    [string[]]$arguments = @()
    for ($index = 0; $index -lt $argumentCount; $index++) {
      $valuePointer = [Runtime.InteropServices.Marshal]::ReadIntPtr(
        $argumentPointer,
        $index * [IntPtr]::Size
      )
      $arguments += [Runtime.InteropServices.Marshal]::PtrToStringUni($valuePointer)
    }
    return ,$arguments
  } finally {
    [void][HerdrNativeWindow]::LocalFree($argumentPointer)
  }
}

function Join-WindowsCommandLine([string[]]$Arguments) {
  $encoded = foreach ($argument in $Arguments) {
    if ($null -eq $argument) {
      throw 'command line arguments cannot be null'
    }
    if ($argument.Length -gt 0 -and $argument -notmatch '[\s"]') {
      $argument
      continue
    }

    $builder = [Text.StringBuilder]::new()
    [void]$builder.Append('"')
    [int]$backslashes = 0
    foreach ($character in $argument.ToCharArray()) {
      if ($character -eq '\') {
        $backslashes++
        continue
      }
      if ($character -eq '"') {
        [void]$builder.Append(('\' * (2 * $backslashes + 1)))
        [void]$builder.Append('"')
        $backslashes = 0
        continue
      }
      if ($backslashes -gt 0) {
        [void]$builder.Append(('\' * $backslashes))
        $backslashes = 0
      }
      [void]$builder.Append($character)
    }
    if ($backslashes -gt 0) {
      [void]$builder.Append(('\' * (2 * $backslashes)))
    }
    [void]$builder.Append('"')
    $builder.ToString()
  }
  return ($encoded -join ' ')
}

function Test-HerdrPayload($Payload) {
  $requiredStrings = @(
    'action', 'window_class', 'workspace', 'title', 'wezterm_gui', 'wsl_exe',
    'distro', 'directory', 'herdr_bin', 'session_id'
  )
  foreach ($name in $requiredStrings) {
    $property = $Payload.PSObject.Properties[$name]
    if ($null -eq $property -or $property.Value -isnot [string] -or
        $property.Value.Contains([char]0)) {
      throw "invalid payload field: $name"
    }
  }

  if ($Payload.PSObject.Properties['schema_version'] -eq $null -or
      $Payload.schema_version -isnot [int] -or $Payload.schema_version -ne 1) {
    throw 'invalid schema_version'
  }
  if ($Payload.PSObject.Properties['registration_timeout_ms'] -eq $null -or
      $Payload.registration_timeout_ms -isnot [int] -or
      $Payload.registration_timeout_ms -ne 10000) {
    throw 'invalid registration_timeout_ms'
  }
  if ($Payload.action -cne 'open') {
    throw 'invalid action'
  }
  if ($Payload.window_class -cnotmatch '^herdr-[0-9a-f]{12}$') {
    throw 'invalid window_class'
  }
  if ($Payload.session_id -cnotmatch '^[A-Za-z0-9._-]+$' -or
      $Payload.workspace -cnotmatch '^[A-Za-z0-9._-]+$') {
    throw 'invalid session or workspace characters'
  }
  if ($Payload.session_id.Length -gt 64) {
    throw 'session_id exceeds 64 bytes'
  }
  if ($Payload.workspace -cne "herdr-$($Payload.session_id)") {
    throw 'workspace does not match session_id'
  }
  if ($Payload.directory -cnotmatch '^/') {
    throw 'directory must be an absolute Linux path'
  }
  if ($Payload.distro -cne 'Ubuntu') {
    throw 'invalid distro'
  }
  if ($Payload.herdr_bin -cne '/home/yuming/.local/bin/herdr') {
    throw 'invalid Herdr path'
  }
  if ($Payload.wsl_exe -cne 'C:\Windows\System32\wsl.exe') {
    throw 'invalid WSL path'
  }
  $approvedGuiPaths = @(
    'C:\Program Files\WezTerm\wezterm-gui.exe',
    'C:\Users\26677\AppData\Local\Programs\WezTerm\wezterm-gui.exe'
  )
  if (-not ($approvedGuiPaths -contains $Payload.wezterm_gui)) {
    throw 'invalid WezTerm GUI path'
  }

  $sha256 = [Security.Cryptography.SHA256]::Create()
  try {
    $hashBytes = $sha256.ComputeHash([Text.Encoding]::UTF8.GetBytes($Payload.directory))
  } finally {
    $sha256.Dispose()
  }
  $hash = ([BitConverter]::ToString($hashBytes) -replace '-', '').ToLowerInvariant().Substring(0, 12)
  if ($Payload.window_class -cne "herdr-$hash" -or
      -not $Payload.session_id.EndsWith("-$hash", [StringComparison]::Ordinal)) {
    throw 'payload identity does not match directory hash'
  }
}

function Test-ArgumentSequence([object[]]$Actual, [string[]]$Expected) {
  if ($Actual.Count -ne $Expected.Count) {
    return $false
  }
  for ($index = 0; $index -lt $Expected.Count; $index++) {
    if ([string]$Actual[$index] -cne $Expected[$index]) {
      return $false
    }
  }
  return $true
}

function Get-HerdrProcessCandidates($Payload) {
  $candidates = @()
  $processes = @(Get-CimInstance Win32_Process -Filter "Name='wezterm-gui.exe'")
  foreach ($process in $processes) {
    if ([string]::IsNullOrEmpty([string]$process.ExecutablePath) -or
        [string]::IsNullOrEmpty([string]$process.CommandLine)) {
      throw "wezterm-gui.exe process metadata is unavailable for PID $($process.ProcessId)"
    }
    if (-not [string]::Equals(
          [string]$process.ExecutablePath,
          [string]$Payload.wezterm_gui,
          [StringComparison]::OrdinalIgnoreCase
        )) {
      continue
    }

    $argv = @(Split-WindowsCommandLine ([string]$process.CommandLine))
    $separatorIndex = [Array]::IndexOf($argv, '--')
    if ($separatorIndex -lt 0) {
      continue
    }
    $prefix = @($argv[1..($separatorIndex - 1)])
    $classIndexes = @(for ($index = 0; $index -lt $prefix.Count - 1; $index++) {
      if ($prefix[$index] -ceq '--class' -and $prefix[$index + 1] -ceq $Payload.window_class) { $index }
    })
    $workspaceIndexes = @(for ($index = 0; $index -lt $prefix.Count - 1; $index++) {
      if ($prefix[$index] -ceq '--workspace' -and $prefix[$index + 1] -ceq $Payload.workspace) { $index }
    })
    if (-not ($prefix -ccontains '--always-new-process') -or
        $classIndexes.Count -ne 1 -or $workspaceIndexes.Count -ne 1) {
      continue
    }

    $subcommand = @($argv[($separatorIndex + 1)..($argv.Count - 1)])
    $expectedSubcommand = @(
      $Payload.wsl_exe, '-d', $Payload.distro, '--cd', $Payload.directory,
      '--exec', $Payload.herdr_bin, '--session', $Payload.session_id
    )
    if (-not (Test-ArgumentSequence $subcommand $expectedSubcommand)) {
      continue
    }
    $candidates += [pscustomobject]@{ pid = [int]$process.ProcessId; process = $process }
  }
  return @($candidates)
}

function Get-HerdrTopLevelWindows([string]$Class) {
  $windows = [Collections.Generic.List[object]]::new()
  $callback = [HerdrNativeWindow+EnumWindowsProc]{
    param([IntPtr]$hwnd, [IntPtr]$lParam)
    if (-not [HerdrNativeWindow]::IsWindowVisible($hwnd)) {
      return $true
    }
    $className = [Text.StringBuilder]::new(256)
    if ([HerdrNativeWindow]::GetClassName($hwnd, $className, $className.Capacity) -le 0 -or
        $className.ToString() -cne $Class) {
      return $true
    }
    [uint32]$windowProcessId = 0
    [void][HerdrNativeWindow]::GetWindowThreadProcessId($hwnd, [ref]$windowProcessId)
    $windows.Add([pscustomobject]@{ pid = [int]$windowProcessId; hwnd = $hwnd.ToInt64() })
    return $true
  }
  if (-not [HerdrNativeWindow]::EnumWindows($callback, [IntPtr]::Zero)) {
    throw 'EnumWindows failed'
  }
  return @($windows)
}

function Get-HerdrWindowSnapshot($Payload) {
  return [pscustomobject]@{
    processes = @(Get-HerdrProcessCandidates $Payload)
    windows = @(Get-HerdrTopLevelWindows $Payload.window_class)
  }
}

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

function Set-HerdrWindowForeground([long]$Hwnd) {
  $handle = [IntPtr]::new($Hwnd)
  if ([HerdrNativeWindow]::IsIconic($handle)) {
    [void][HerdrNativeWindow]::ShowWindowAsync($handle, 9)
  }
  [void][HerdrNativeWindow]::SetForegroundWindow($handle)
  return [HerdrNativeWindow]::GetForegroundWindow() -eq $handle
}

function Start-HerdrWindow($Payload) {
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
  return Start-Process -FilePath $Payload.wezterm_gui `
    -ArgumentList (Join-WindowsCommandLine $argv) -PassThru
}

function Write-HerdrResult($Result, [int]$ExitCode) {
  [Console]::Out.WriteLine(($Result | ConvertTo-Json -Compress -Depth 4))
  exit $ExitCode
}

function New-HerdrResult(
  [string]$Outcome,
  [string]$Code,
  $PidValue,
  $Hwnd,
  $Foreground,
  $TitleSet,
  [Diagnostics.Stopwatch]$Stopwatch,
  [string]$Message
) {
  return [pscustomobject]@{
    schema_version = 1
    outcome = $Outcome
    code = $Code
    pid = $PidValue
    hwnd = $Hwnd
    foreground = $Foreground
    title_set = $TitleSet
    elapsed_ms = [long]$Stopwatch.ElapsedMilliseconds
    message = $Message
  }
}

function Set-HerdrWindowTitle([long]$Hwnd, [string]$Title) {
  try {
    return [bool][HerdrNativeWindow]::SetWindowText([IntPtr]::new($Hwnd), $Title)
  } catch {
    return $false
  }
}

function Complete-HerdrActiveWindow($State, $Payload, [Diagnostics.Stopwatch]$Stopwatch) {
  $handle = [IntPtr]::new([long]$State.window.hwnd)
  if ([HerdrNativeWindow]::IsIconic($handle)) {
    [void][HerdrNativeWindow]::ShowWindowAsync($handle, 9)
  }
  $titleSet = Set-HerdrWindowTitle $State.window.hwnd $Payload.title
  $foreground = Set-HerdrWindowForeground $State.window.hwnd
  if ($foreground) {
    Write-HerdrResult (New-HerdrResult 'existing' 'window_activated' $State.process.pid `
      $State.window.hwnd $true $titleSet $Stopwatch 'Existing Herdr window activated') 0
  }
  Write-HerdrResult (New-HerdrResult 'existing' 'foreground_denied' $State.process.pid `
    $State.window.hwnd $false $titleSet $Stopwatch 'Existing Herdr window could not be confirmed foreground') 69
}

function Invoke-HerdrWindowTransaction($Payload) {
  Test-HerdrPayload $Payload
  $stopwatch = [Diagnostics.Stopwatch]::StartNew()

  try {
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
  } catch {
    Write-HerdrResult (New-HerdrResult 'error' 'interop_unhealthy' $null $null $null $null `
      $stopwatch $_.Exception.Message) 70
  }

  try {
    $snapshot = Get-HerdrWindowSnapshot $Payload
    $state = Resolve-HerdrWindowState $snapshot.processes $snapshot.windows
  } catch {
    Write-HerdrResult (New-HerdrResult 'error' 'query_failed' $null $null $null $null `
      $stopwatch $_.Exception.Message) 70
  }

  if ($state.kind -eq 'abnormal') {
    Write-HerdrResult (New-HerdrResult 'error' 'ambiguous_state' $null $null $null $null `
      $stopwatch 'Herdr window state is ambiguous') 70
  }
  if ($state.kind -eq 'active') {
    Complete-HerdrActiveWindow $state $Payload $stopwatch
  }

  $launched = $state.kind -eq 'absent'
  if ($launched) {
    try {
      $guardProcess = Start-HerdrWindow $Payload
      $guardPid = [int]$guardProcess.Id
    } catch {
      Write-HerdrResult (New-HerdrResult 'error' 'launch_failed' $null $null $null $null `
        $stopwatch $_.Exception.Message) 70
    }
  } else {
    $guardPid = [int]$state.process.pid
    $guardProcess = $null
  }

  $registrationStopwatch = [Diagnostics.Stopwatch]::StartNew()
  while ($registrationStopwatch.ElapsedMilliseconds -lt [int]$Payload.registration_timeout_ms) {
    if ($launched -and $guardProcess.HasExited) {
      Write-HerdrResult (New-HerdrResult 'error' 'process_exited' $guardPid $null $null $null `
        $stopwatch 'WezTerm GUI exited before registering a window') 70
    }
    Start-Sleep -Milliseconds 50
    try {
      $snapshot = Get-HerdrWindowSnapshot $Payload
      $polledState = Resolve-HerdrWindowState $snapshot.processes $snapshot.windows
    } catch {
      Write-HerdrResult (New-HerdrResult 'error' 'query_failed' $guardPid $null $null $null `
        $stopwatch $_.Exception.Message) 70
    }

    if ($polledState.kind -eq 'absent') {
      if (-not $launched) {
        Write-HerdrResult (New-HerdrResult 'error' 'process_exited' $guardPid $null $null $null `
          $stopwatch 'Existing WezTerm GUI exited before registering a window') 70
      }
      continue
    }
    if ($polledState.kind -eq 'abnormal' -or
        [int]$polledState.process.pid -ne $guardPid) {
      Write-HerdrResult (New-HerdrResult 'error' 'ambiguous_state' $null $null $null $null `
        $stopwatch 'Herdr window state changed ambiguously') 70
    }
    if ($polledState.kind -eq 'active') {
      $titleSet = Set-HerdrWindowTitle $polledState.window.hwnd $Payload.title
      if ($launched) {
        Write-HerdrResult (New-HerdrResult 'launched' 'window_registered' $guardPid `
          $polledState.window.hwnd $null $titleSet $stopwatch 'Herdr window registered') 0
      }
      Complete-HerdrActiveWindow $polledState $Payload $stopwatch
    }
  }

  if ($launched -and $guardProcess.HasExited) {
    Write-HerdrResult (New-HerdrResult 'error' 'process_exited' $guardPid $null $null $null `
      $stopwatch 'WezTerm GUI exited before registering a window') 70
  }
  Write-HerdrResult (New-HerdrResult 'launching' 'registration_timeout' $guardPid $null $null $null `
    $stopwatch 'WezTerm GUI is still launching') 75
}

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
