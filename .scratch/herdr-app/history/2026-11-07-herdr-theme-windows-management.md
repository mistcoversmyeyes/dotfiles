# Windows Herdr App 配置管理

状态：Historical。本文保留旧分支已验收的 Windows 配置管理记录；现行部署边界见 [Windows apply 规格](../../windows-apply/spec.md)。2026-11-09 用户已全面解除 Windows apply 禁令。

## 已确认范围

2026-11-07，用户先确认保留当前 Campbell 配色并纳入 chezmoi，随后确认收录已应用的设置、快捷键和自定义布局。当前先管理 Windows App，其他平台后续逐步开放。

维护入口为 Windows 的 `C:/Users/26677/.local/share/chezmoi`。此前讨论的 Linux source 维护方式由本决定取代；本轮不修改或同步 Linux 的独立 source checkout。

| Windows HOME 下的目标 | 仓库 source |
|---|---|
| `.config/herdr-app/settings.json` | `dot_config/herdr-app/settings.json` |
| `.config/herdr-app/keys.json` | `dot_config/herdr-app/keys.json` |
| `.config/herdr-app/themes/campbell.json` | `dot_config/herdr-app/themes/campbell.json` |
| `.config/herdr-app/layouts/terminals-campbell.json` | `dot_config/herdr-app/layouts/terminals-campbell.json` |

- 原样收录当前生效内容，本轮不重新设计配色或快捷键。
- `terminals-campbell` 克隆自内置 `terminals`，保留结构和字号，移除固定配色覆盖，使用 Campbell 及主题颜色引用。
- 内置布局与 mods 由 App 管理；`layouts/.state/`、布局选择、窗口状态、终端会话、缓存、备份及认证状态不纳入 chezmoi。
- `main-copy` 已从生效目录删除，不收录其备份或遗留状态。

## 平台边界

使用 Windows 原生 `chezmoi.exe`，显式指定 Windows source 和 Windows HOME。`.chezmoiignore` 在 Windows 忽略所有目标，仅放行上表文件及其父目录；Linux / WSL 继续忽略 `.config/herdr-app`。Windows Git Bash 仍不作为部署目标。

当前 App 的布局选择与点击覆盖仍由 App 自行保存。部署主题文件不会自动将所有内置布局选为 Campbell；自定义 `terminals-campbell` 文件本身明确指定深色 Campbell、浅色 paper。

## 日常维护

在 Windows 修改生效配置、确认效果后，对已管理文件执行：

```powershell
$sourceDir = "$HOME/.local/share/chezmoi"
$herdrHome = "$HOME/.config/herdr-app"
$targets = @(
    "$herdrHome/settings.json",
    "$herdrHome/keys.json",
    "$herdrHome/themes/campbell.json",
    "$herdrHome/layouts/terminals-campbell.json"
)
chezmoi --source $sourceDir --destination $HOME re-add @targets
chezmoi --source $sourceDir --destination $HOME diff @targets
```

新文件首次收录使用 `add`，同时审查 ignore 白名单和本规格清单。避免对整个 Herdr 目录执行递归 add，以免引入 App 状态或内置文件。

审查 Git diff 并按仓库提交规则保存；push 仍需用户明确授权。另一台 Windows 设备拉取后先审查这些目标的 diff，再明确指定目标执行 apply。本轮仅收录，不执行 apply。

## 收录验收

- Windows `chezmoi managed --include files` 精确包含上表四个文件。
- 每个 source、`chezmoi cat` 和当前目标逐字节一致，目标 diff 为空，verify 成功。
- Linux / WSL 的 managed 清单仍不包含 Herdr App 配置。
- 收录前后生效文件、内置布局与 App 布局状态内容保持不变。
