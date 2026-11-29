# GitGraph：独立 Dark Modern

2026-11-12，用户先确认整个 GitGraph layout 使用 Dark Modern；实机试用后认为整体太灰，明确改为终端与 GitGraph 使用不同配色。最终：图 / 列表 / 内嵌详情使用 Dark Modern，终端 / 侧栏保持 Campbell。修改前基线 febf4ba，沿用专用 GitGraph worktree。

## 最终配置

- 新增 `themes/vscode-dark-modern.json`，background #1F1F1F、foreground #CCCCCC，16 个 ANSI 色与 Herdr UI token；固定 Microsoft VS Code 来源、MIT 许可、映射与 SHA-256 见 [主题来源](../dark-modern-source.json)。
- `layouts/git-campbell.json` 的 root 保留 light:paper / dark:campbell，给 git-graph block 添加 `content.props.theme: vscode-dark-modern`。其他树结构、tab、比例不变，同步 SVG 的左灰右黑预览。
- Herdr 当前文档明确仅 root 的 look 生效，无法用原生 block theme 隔离终端。因此为 graph.js 添加最小适配：按 props.theme 从 themes() 查找已解析颜色；没有指定或主题不存在则回退 theme()，不改变全局主题。
- 完整本地补丁见 [0002-graph-theme-prop.patch](../patches/0002-graph-theme-prop.patch)，在路径补丁 0001 后应用；更新 upstream.json 的部署指纹与本地差异。未改变 Git 调用 / 图布局 / 键位。
- 图内列表、工具栏、详情和 diff 使用独立调色板；弹出菜单、对话框、设置与更新窗口仍沿用 Campbell。VS Code Git Graph CSS / 标签样式不在此次修改范围。

## 验证

- 所有颜色为合法 #RRGGBB，16 个 ANSI 色顺序正确；从固定 Microsoft 源文件提取 / 映射主题色。
- 指定 Windows source / HOME 后渲染与 source 一致；逐目标审查主题、布局、预览、graph.js 的 diff 后 apply，四项目标 verify 通过，没有对整个 HOME apply。
- graph.js 的 node --check 与安装版 Herdr check 通过；check 使用忽略目录内的 mod 副本，不将生成的类型文件纳入 source。
- 真实截图确认左侧图深灰 #1F1F1F，右侧终端黑底 #0C0C0C；侧栏恢复原样。未切换、关闭用户 space / tab，未重启 App/Core。截图仅保留于 worktree 忽略的验证目录，不将用户终端文本纳入仓库。
- App 继续显示图，无新增 theme / layout / mod 错误；原 laptop-rog-wsl 不可达错误独立保留。配置最终保护哈希、平台 managed 清单、补丁重放和空 diff 在提交前复核。
- 本轮新增主题后 Windows 管理 43 项 Herdr 文件，Linux / WSL 继续排除 App。settings、keys、Campbell、main、terminals-campbell 及除 graph.js 外的 35 个 mod 文件不变。

既有详情 / diff / 筛选 / 分页的交互验收仍待用户验证，H-02 继续 ready-for-human；此次视觉切分通过不代表原查看能力已全部验收。主观舒适度继续以实际使用反馈为准。
