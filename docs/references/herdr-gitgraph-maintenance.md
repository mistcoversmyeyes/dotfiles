# Windows Herdr GitGraph 维护

## 从 WSL Shell 打开

在 Windows Herdr 连接的 WSL 工作区中，`gg` 打开调用 Shell 所在工作树的固定浮窗，`gg --tab` 打开或复用同一工作树的独立标签页。两种视图共用只读浏览器。文件 diff 用返回箭头回提交详情，F7 / Shift+F7 跳转改动块。标签页里 Esc 返回详情，浮窗的 Esc 由 Herdr 关闭浮窗。

浏览视图配色在 mod 的 `browser-colors.js` 中管理。`mode` 支持 `vscode` 和 `herdr`，`overrides` 可覆盖单个颜色或 `lanes` 色序。默认色序取自 Git Graph v1.30.0，分支图标随 MIT Octicons 许可保存。Windows 安装目录的 GitGraph 使用 Herdr 原生渲染，不依赖 Node.js 或启动时下载上游图形代码。 [浏览视图规格](../../.scratch/herdr-gitgraph-tab/spec.md)

## 旧布局使用

从 `Ctrl+Shift+P` 的布局列表选择 `git-campbell`，或在 Windows 终端执行：

```powershell
& "$env:LOCALAPPDATA/Programs/herdr-app/herdr-app.exe" do layout.switch '{"name":"git-campbell"}'
```

左侧 GitGraph、右侧当前 tab（原有 shell / Agent），初始比例 3:2，可拖动边界调整；保留 Spaces、Agents、Files / Changes。GitGraph 图 / 列表 / 详情独立使用 `vscode-dark-modern`；终端、侧栏和其他布局保持 Campbell（浅色外观仍用 paper）。布局标识 `git-campbell` 保持原名以保留现有入口。切回 `main` 或 `terminals-campbell` 使用原视图，tab 和运行中的终端共享，不复制终端。沿用 Alt＋方向键在 GitGraph 与相邻终端之间移动焦点，没有新增快捷键。

图跟随 active space.machine 和当前聚焦终端的 cwd，切换项目会换图。当前支持对象是 Windows App 连接 `desktop-home-wsl` 的 WSL 项目。**不要传 `props.folder` 固定 WSL 路径**：此上游版本会强制本地执行，Windows 不认识它。希望把图作为真正 pane（使用原生 pane zoom）时，可在目标终端聚焦后执行：

```powershell
& "$env:LOCALAPPDATA/Programs/herdr-app/herdr-app.exe" do pane.split '{"direction":"right","mod":"git-graph"}'
```

这条替代入口尚未实机验收。布局内的 GitGraph 是 composition block，`pane.zoom` 作用于 tab 的 pane，并不最大化这个 block。

单击提交查看详情，单击文件查看 unified diff。双击分支标签会切分支；Fetch 按钮会访问仓库 remote。其他写动作保留上游行为，Git 日常操作仍以 CLI / Agent 为主。远端约 15 秒轮询，也可手动 Refresh。本地 watcher 与 Manygit 属于上游能力，不等于 Windows 本地 Manygit 已适配。

## 键盘浏览

先用 Alt＋对应方向移入图；图外框使用原生 focus 样式随焦点切换，不等待 JS 重绘，当前提交 / 文件显示选中背景。

| 按键 | 行为 |
|---|---|
| ↑ / ↓ | 选择上 / 下一个提交；展开详情后选择文件；diff 内逐行滚动 |
| Enter | 打开当前提交的详情；文件列表中打开当前文件的 diff |
| Esc | 关闭下拉选择器，或从 diff 返回文件、从文件返回提交；Manygit 已打开仓库时沿用返回列表 |
| PageUp / PageDown | 在当前区域移动 12 项 / 行 |
| Home / End | 到当前列表或已加载 diff 的首 / 尾；提交列表 End 指当前已加载部分 |
| Alt＋方向键 | 继续由 Herdr 切换 pane，不被图内导航截获 |

在最后一个已加载提交继续按 ↓ 可请求下一批。提交 / 文件为空或仍在加载时，Enter 不会打开无效对象。方向键与 Enter 只浏览，不触发双击标签的 checkout。鼠标操作保留。当前键盘增量覆盖单仓库图、详情与 diff；Manygit 仓库列表和分支选择器暂仍使用鼠标，不宣称全 mod 键盘化。

## 管理目标与来源

- `dot_config/herdr-app/mods/git-graph/`：包含原布局 mod、独立浏览器、MIT 许可及图标许可。逐文件列表与规范化 SHA-256 见 [upstream.json](../../.scratch/herdr-app-gitgraph/upstream.json)。
- `dot_config/herdr-app/layouts/git-campbell.json` 与 `git-campbell.svg`：个人布局及预览，克隆安装版 `main` 0.1.14 的结构，加入图区域、3:2 默认比例root 仍指定 paper / Campbell，`git-graph` block 的 `content.props.theme` 独立指定 `vscode-dark-modern`。
- `dot_config/herdr-app/themes/vscode-dark-modern.json`：将 Microsoft VS Code Dark Modern 的界面色与默认终端 ANSI 色映射到 Herdr；固定来源、MIT 许可和适配说明见 [主题来源](../../.scratch/herdr-app-gitgraph/dark-modern-source.json)。通过 `content.props.theme` 与终端配色隔离，不移植 VS Code Git Graph 的 CSS / 分支标签样式。
- 上游：[rabeeh-ta/herdr-git-graph](https://github.com/rabeeh-ta/herdr-git-graph)，commit `2f4fe0fc22e7cc726f3c1a2a654887c96227c37b`，源码版本 0.3.2。
- 本 mod 按个人定制版本维护，以仓库源码与 Git 提交为准，不再把修改限制为上游最小适配。历史两个补丁保留作来源追溯：①以 NUL 分隔文件状态 / 统计，保留中文等特殊文件名；②graph.js 根据 `props.theme` 选择独立调色板，缺省 / 未找到时沿用 layout 主题。历史补丁和验证见 upstream.json。另在 mod.json 声明 focusable，并在 main.js 接收 focus 命令；只有图视图领取焦点，菜单、对话框等角色不启动该命令循环。图内详情 / diff 跟随此独立调色板；弹出菜单、对话框仍沿用 layout 的主题。保留上游主题 token、图标、读写动作及每日一次 GitHub release 检查。它不会自动安装更新；不发送仓库信息，不需要 npm 或 Node 运行时。Node 仅用于开发测试。
- Windows 管理 App 模块、配置、主题和布局。WSL 管理 `herdr-gitgraph` 和 Oh My Zsh 的 `gg` alias。
- 不收录 App 自带 mods、`installed.json`、`shared.json`、`data/`、layouts/.state、认证、缓存或数据库。Herdr check 生成的 gpui-kit.d.ts / jsconfig.json 不属于固定源码。回归 `tests/herdr-gitgraph-paths.test.mjs` 与 `tests/herdr-gitgraph-keyboard.test.mjs` 只从仓库执行，ignore 精确排除其 HOME 部署。

## 部署

在包含本功能的 source checkout 中逐项检查和部署，**不要 apply 整个 HOME**：

```powershell
$herdrHome = "$env:USERPROFILE/.config/herdr-app"
$targets = @("$herdrHome/mods/git-graph", "$herdrHome/mods/git-graph-shell", "$herdrHome/layouts/git-campbell.json", "$herdrHome/layouts/git-campbell.svg", "$herdrHome/themes/vscode-dark-modern.json")
chezmoi diff @targets
chezmoi apply --parent-dirs @targets
chezmoi verify @targets
```

若使用独立 worktree，以上每次 chezmoi 调用加 `--source <该 worktree>`；默认 source 不会自动变成 worktree。只对指定 mod 目录递归，不对整个 herdr-app 递归 add/apply。首次安装必须有 `--parent-dirs`。App 热加载，无需重启 Core / App。

WSL 侧对 `~/.local/bin/herdr-gitgraph`、`~/.oh-my-zsh/custom/git-graph.zsh` 和 `~/.oh-my-zsh/custom/completions/_herdr-gitgraph` 执行相同的 diff、apply 和 verify。打开新的 Zsh 后，`gg --<Tab>` 可列出长选项。

## 定制与可选升级

后续直接编辑仓库内 mod，审查 diff 后定向 apply；Git 提交保存二开演进，不要求每次另存补丁。保留原始来源与许可证，更新 upstream.json 的当前文件指纹。上游版本仅作参考，不要求跟随；内置 release 提示仍保留，不代表可以覆盖本地定制源码。

确需引入上游改动时：

1. 将上游 clone 到临时目录，checkout 明确的新 commit；核对相对锁定版本的代码、依赖、行为和许可证变化，不直接跟踪浮动 latest。
2. 对比并更新 `mods/git-graph` 的固定文件和 upstream.json（文本 CRLF 先归一为 LF 再计算 SHA-256）；以当前 Git 源码为准选择性合入，保留独立主题、路径处理和焦点导航等本地行为；历史补丁不代表完整当前差异。若新上游已修复路径处理，验证回归后再决定采用。明确审查并处理上游删除的旧文件，source 删除不会自动删除现有目标。
3. 在临时副本运行上游 `npm test`、安装版 `herdr-app check <临时 mod 路径>`；不要将 check 生成的类型文件收进 source。另在 WSL 中从本仓库运行 `node --test tests/herdr-gitgraph-*.test.mjs`。当前 Node 24.8.0 对目录 symlink 的 rmSync 报错，测试副本可仅将该清理改为 unlinkSync，记录此测试环境差异。
4. 审查目标 diff，按上述指定目标部署，在可丢弃 WSL 仓库验证图、refs、详情、diff、状态和 CLI 刷新，再提交版本及验证记录。
5. `git-campbell` 引用内置 tabs / pane 等 mod，随 App 更新；布局结构是个人快照，不自动继承新 main 的结构变化。App 升级后比较新 main，需要时重新生成并验证个人布局。

## 卸载与回退

先切回 `main`；若曾手工打开 GitGraph pane，先关闭那个 pane。确认并备份个人修改后，从 source 删除上述 mod 目录和两个 git-campbell 文件，再从 Windows 目标删除相同三处路径，避免重新部署回来。新加的 `themes/vscode-dark-modern.json` 在没有其他布局引用时也可一并从 source 和目标删除。仅删除这些个人文件，不删除整个 App home 或 layouts/.state。

只回退视觉入口可切回 `main`，无需卸载 mod。升级回退用 Git 恢复这批文件与对应 upstream.json，再逐项 diff/apply；旧版本没有的新增文件同样需要根据 inventory 明确删除。

## 已验证范围

见 [2026-11-09 实机记录](../../.scratch/herdr-app-gitgraph/history/2026-11-09-implementation.md)。实际图显示和 CLI 刷新已验证，详情 / diff 等交互仍以该记录的验收状态为准。

主题切换及保护范围的实机记录见 [2026-11-12 Dark Modern](../../.scratch/herdr-app-gitgraph/history/2026-11-12-dark-modern.md)。终端、侧栏和其他布局继续使用 Campbell；不需要改 settings.json 或 keys.json。

焦点导航的实现与实机证据见 [2026-11-12 pane 导航](../../.scratch/herdr-app-gitgraph/history/2026-11-12-pane-navigation.md)。

键盘浏览的测试与部署边界见 [2026-11-12 keyboard browsing](../../.scratch/herdr-app-gitgraph/history/2026-11-12-keyboard-browsing.md)。
