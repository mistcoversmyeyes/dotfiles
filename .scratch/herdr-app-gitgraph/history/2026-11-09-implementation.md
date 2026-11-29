# GitGraph 实施与验收记录

2026-11-09，基线 9bd4a07，独立 feat/herdr-gitgraph worktree；用户调用 implement gitgraph。固定来源及实际 36 文件指纹见 [upstream.json](../upstream.json)，部署说明见 [维护文档](../../../docs/references/herdr-gitgraph-maintenance.md)。

## 交付

- 固定基线收录 GitGraph 0.3.2 / commit 2f4fe0fc22e7cc726f3c1a2a654887c96227c37b，共 36 文件，含 MIT 与 Lucide ISC 许可。
- 新增 git-campbell 个人布局 / SVG 预览，左图右当前 tab，3:2、可调整、paper / Campbell。未修改任何既有键位、主题、settings 或布局。
- Windows chezmoi 实际逐文件 cat/diff 审查后，仅 apply 新增 38 文件；所有目标 verify 通过。首次 apply 缺父目录，补用 --parent-dirs 后成功；原 4 项配置和所有既有布局哈希未变。
- 实际 Windows managed 精确为 42 项 Herdr 文件，Linux source managed 排除全部 Herdr App。生成的类型辅助文件不纳管。

## 运行证据

使用当前 Windows Herdr 0.1.14（可执行文件 --version、ProductVersion 与运行窗口 Updates 页三处确认，见 [版本截图](version.png)）、desktop-home-wsl machine，新建独立临时 space；不操作真实仓库的 Git 写动作，不重启 App/Core，不模拟键鼠，不编辑 layouts/.state。

可丢弃 WSL 测试仓库包含中文与空格目录、merge、并行分支、tag、中文提交标题、tracked 修改和 untracked 文件。独立 Git 输出及测试 space 身份见 [fixture.json](fixture.json)。

- [首次图](initial.png)：main 指向 merge；feature/open-branch 两标签，fixture-v1 tag；4 个提交和 Uncommitted changes (2) 与 Git 输出一致。
- [CLI 更新后](refreshed.png)：新 HEAD debbe7ab（完整 hash 见 fixture.json），fixture: CLI refresh；origin/main 停在 merge、feature 与 origin/feature 联合标签，未提交计数仍为 2。未点 Refresh，通过约 15 秒远端轮询自动读到新提交。
- 切到 main 再重开 git-campbell，测试图与 tab 保持可用，见 [重开截图](reopened.png)。
- 新布局加载无新增错误。status 中的 laptop-rog-wsl SSH 超时在部署前即存在，未把它算作 GitGraph 错误，也未宣称整个 App 无错误。
- 已向用户请求单击提交与文件验证详情/diff，尚未收到反馈时保持待人工验收；不以截图中的图正确代替整个 GUI 的验收。

## 自动验证

- 安装版 herdr-app check 原始 mod：passed。该命令会生成 gpui-kit.d.ts / jsconfig.json，检查后已从 source 移除。
- 所有 12 个 JS 模块 node --check 通过。无 TypeScript 项目 / tsc，未宣称类型检查通过；无需添加运行依赖。
- 在临时副本运行固定上游 npm test；图、解析、菜单、命令执行、diff、安全参数与 Manygit / action context 覆盖均通过。
- 原始测试在本机 Node 24.8.0 的 rmSync(directory symlink) 处失败，沙箱外同样失败；最小独立复现确认 unlinkSync 可用。仅在临时 tests/graph.test.mjs 中引入 unlinkSync 并把 rmSync(link) 换成 unlinkSync(link)，完整测试随后通过。该测试环境清理调整不进入产品代码；不把经过环境调整的测试说成原始套件直接通过。
- upstream.json 同时保存固定上游与实际部署文件的规范化 SHA-256（另加同提交根 LICENSE）；有一个最小路径补丁，说明见下文。

## 验收矩阵

| 标准 | 结果 |
|---|---|
| G-A01 来源 / 依赖 / check / 实际加载 | 通过 |
| G-A02 正确 WSL machine / 项目 / 图 | 通过；中文空格目录，真实图与 Git 对照 |
| G-A03 查看能力逐项 UI 核对 | 部分；图、local/remote/tag/HEAD refs、未提交计数通过；详情/文件统计、已提交 diff、tracked diff、筛选及 300+ 分页待交互验收 |
| G-A04 CLI 改动后刷新 | 通过；远端轮询自动出现新提交 |
| G-A05 入口 / Campbell / 原配置保护 | 通过基本入口验证；切 main 再重开 git-campbell 恢复同一测试图；原配置哈希不变。个人布局体验继续试用 |
| G-A06 逐项管理 / Windows verify / 排除状态 | 通过；42 项总计，新增 38 项，Linux/WSL 排除 |
| G-A07 来源、差异、更新/卸载及限制说明 | 维护说明已提供；实际删除卸载未执行，避免拆除用户待试用入口 |

## 已知边界

- 未跟踪文件内容预览的上游标志传递疑点仍未以真实交互确认；不承诺可靠预览，也没有擅自修复。
- Manygit 不列为 Windows 本地适配目标，未执行运行验收；WSL Manygit 亦未在本轮实机核实。
- 图 block 不是原生 tab pane，pane.zoom 不会最大化图 block；可替代 pane 入口有命令说明但未实机验收。
- 宽度、焦点、选中项/滚动恢复与大仓库速度不作额外保证。新快捷键继续等待用户实际布局试用后决定。

尚未完成的 UI 验收不标为已完成，工单保持待人工验证；已实现和部署的文件可本地提交，不推送、不合并。

## 评审修复：中文文件 diff

Spec 评审实际复现：上游 fileArgs 不加 -z，Git 默认 core.quotePath=true 会把中文/制表符/换行文件名编码为显示标签，joinFiles 再把标签误作字面路径，已提交 diff 为空。沿既有规格约定的真实 Git → 文件列表 → diff 边界添加 tests/herdr-gitgraph-paths.test.mjs，原代码失败（5 个特殊文件名均被转义）；补丁改用 NUL 状态/统计记录，并同步 uncommitted 消费者。根提交及普通提交的路径、增删统计和实际 diff 回归通过；不修改用户 Git 配置。

本地差异仅 git.js / graph.js 两个文件，完整补丁见 [0001-preserve-literal-git-paths.patch](../patches/0001-preserve-literal-git-paths.patch)。这不等于详情/diff 的真实点击验收通过，G-A03 保持部分。此前“原样无补丁”和 0.1.13 记录由本次新证据更正。

修复后再次验证：12 个 JS 语法、安装版 check、中文特殊文件名回归及上游完整测试（同一临时 symlink 清理调整）通过；审查 git.js / graph.js / 布局版本三文件 diff 后已 apply，全部新增 38 项 verify 通过。原 4 项 JSON 与 source 语义一致；原 settings 排版存在事先差异，未为追求字节一致而重写原配置。

两轴独立评审及修复后复审见 [code-review](2026-11-09-code-review.md)。仅对新回归文件添加 repository-only ignore，避免将导入 source 路径的测试部署到 HOME；未更改其他既有测试的部署策略。
