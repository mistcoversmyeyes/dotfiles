param([Parameter(Mandatory = $true)][string]$HelperPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Assert-Equal($Expected, $Actual, [string]$Label) {
  if ($Expected -ne $Actual) {
    throw "$Label expected <$Expected>, got <$Actual>"
  }
}

function Assert-Throws([scriptblock]$Action, [string]$Label) {
  try {
    & $Action
  } catch {
    return
  }
  throw "$Label expected an exception"
}

if (-not (Test-Path -LiteralPath $HelperPath -PathType Leaf)) {
  throw "helper missing: $HelperPath"
}
. $HelperPath -LibraryOnly

# Exercise the real native callback path against the Windows shell. The call must
# not fail while writing the process ID returned by GetWindowThreadProcessId.
$shellWindows = @(Get-HerdrTopLevelWindows 'Shell_TrayWnd')
if ($shellWindows.Count -lt 1) {
  throw 'Shell_TrayWnd test prerequisite not met: no matching visible top-level window; native callback path was not exercised'
}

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

$validPayload = [pscustomobject]@{
  schema_version = 1
  action = 'open'
  window_class = 'herdr-cf6297e82dd8'
  workspace = 'herdr-chezmoi-cf6297e82dd8'
  title = 'Herdr — chezmoi'
  wezterm_gui = 'C:\Program Files\WezTerm\wezterm-gui.exe'
  wsl_exe = 'C:\Windows\System32\wsl.exe'
  distro = 'Ubuntu'
  directory = '/mnt/c/Users/26677/.local/share/chezmoi'
  herdr_bin = '/home/yuming/.local/bin/herdr'
  session_id = 'chezmoi-cf6297e82dd8'
  registration_timeout_ms = 10000
}
Test-HerdrPayload $validPayload

$exactProcessRecord = [pscustomobject]@{
  ExecutablePath = 'C:\Program Files\WezTerm\wezterm-gui.exe'
  ProcessId = 32896
  CommandLine = '"C:\Program Files\WezTerm\wezterm-gui.exe" start --always-new-process --no-auto-connect --class herdr-cf6297e82dd8 --workspace herdr-chezmoi-cf6297e82dd8 -- C:\Windows\System32\wsl.exe -d Ubuntu --cd /mnt/c/Users/26677/.local/share/chezmoi --exec /home/yuming/.local/bin/herdr --session chezmoi-cf6297e82dd8'
}
function Get-CimInstance {
  param([string]$ClassName, [string]$Filter)
  if ($ClassName -cne 'Win32_Process' -or $Filter -cne "Name='wezterm-gui.exe'") {
    throw "unexpected CIM query: $ClassName $Filter"
  }
  return $exactProcessRecord
}
try {
  $exactCandidates = @(Get-HerdrProcessCandidates $validPayload)
} finally {
  Remove-Item Function:\Get-CimInstance
}
Assert-Equal 1 $exactCandidates.Count 'exact WezTerm argv candidate count'
Assert-Equal 32896 $exactCandidates[0].pid 'exact WezTerm argv candidate pid'

$probePayload = [Convert]::ToBase64String(
  [Text.Encoding]::UTF8.GetBytes(($validPayload | ConvertTo-Json -Compress))
)
$probeScriptTemplate = @'
. '__HELPER__' -LibraryOnly
$recordJson = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('__RECORD__'))
$record = $recordJson | ConvertFrom-Json
function Get-CimInstance {
  param([string]$ClassName, [string]$Filter)
  return $record
}
function Get-HerdrTopLevelWindows {
  param([string]$Class)
  return @()
}
function Start-Process {
  param($FilePath, $ArgumentList, [switch]$PassThru)
  throw 'START_PROCESS_REACHED'
}
$json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('__PAYLOAD__'))
$payload = $json | ConvertFrom-Json
Invoke-HerdrWindowTransaction $payload
'@
$metadataCases = @(
  @{
    Name = 'missing executable path'
    Record = [pscustomobject]@{
      ProcessId = 4242
      ExecutablePath = $null
      CommandLine = 'wezterm-gui.exe start'
    }
  },
  @{
    Name = 'missing command line'
    Record = [pscustomobject]@{
      ProcessId = 4242
      ExecutablePath = 'C:\Program Files\WezTerm\wezterm-gui.exe'
      CommandLine = $null
    }
  }
)
foreach ($metadataCase in $metadataCases) {
  $recordPayload = [Convert]::ToBase64String(
    [Text.Encoding]::UTF8.GetBytes(($metadataCase.Record | ConvertTo-Json -Compress))
  )
  $probeScript = $probeScriptTemplate.Replace('__HELPER__', $HelperPath.Replace("'", "''"))
  $probeScript = $probeScript.Replace('__PAYLOAD__', $probePayload)
  $probeScript = $probeScript.Replace('__RECORD__', $recordPayload)
  $probeOutput = & "$PSHOME\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass `
    -Command $probeScript
  Assert-Equal 70 $LASTEXITCODE "$($metadataCase.Name) exit"
  $probeResult = $probeOutput | ConvertFrom-Json
  Assert-Equal 'error' $probeResult.outcome "$($metadataCase.Name) outcome"
  Assert-Equal 'query_failed' $probeResult.code "$($metadataCase.Name) code"
}

$validPayload.session_id = ('a' * 52) + '-cf6297e82dd8'
$validPayload.workspace = "herdr-$($validPayload.session_id)"
Assert-Throws { Test-HerdrPayload $validPayload } '65-byte session_id'

Write-Output 'HERDR_WINDOWS_CONTROLLER_TESTS_OK'
