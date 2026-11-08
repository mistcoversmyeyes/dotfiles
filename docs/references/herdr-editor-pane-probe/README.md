# Editor 组件隔离验证

2026-11-08，在 Windows Herdr App 0.1.13 上运行官方 `check` 子命令，退出码 0。原始结果见 `result-windows-0.1.13.json`。

验证范围：可加载独立自定义 mod、创建 `readonly: false` 的 EditorState、读取并替换内存缓冲、注册 change 回调，以及生成初始 Editor 原生组件。

未验证：实际 pane 分屏、真人键盘输入、change 事件实际触发、焦点与快捷键、文件读取与保存、Files 集成及 WSL/远端文件保存。此探针是调研证据，不是可安装的文件编辑器。

## Windows PowerShell 复现

在仓库根目录运行，探针复制到临时目录，App HOME 同时隔离；不会打开窗口或连接现有 App：

```powershell
$probeDir = Join-Path ([IO.Path]::GetTempPath()) ("herdr-editor-probe-" + [guid]::NewGuid())
$modDir = Join-Path $probeDir "editor-probe"
$probeHome = Join-Path $probeDir "app-home"
New-Item -ItemType Directory -Path $modDir, $probeHome | Out-Null
Copy-Item "docs/references/herdr-editor-pane-probe/main.js" $modDir
$previousHome = $env:HERDR_APP_HOME
try {
    $env:HERDR_APP_HOME = $probeHome
    $herdrExe = Join-Path $env:LOCALAPPDATA "Programs/herdr-app/herdr-app.exe"
    & $herdrExe --version
    & $herdrExe check $modDir
    if ($LASTEXITCODE -ne 0) { throw "Editor component check failed" }
} finally {
    $env:HERDR_APP_HOME = $previousHome
}
```

临时目录保留用于检查生成文件与日志；确认不再需要后可自行删除。
