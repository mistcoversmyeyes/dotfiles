# GitGraph：接入 pane 方向导航

2026-11-12，用户批准沿用 Alt＋方向键在 GitGraph 与终端之间切换焦点，并确认后续按个人定制版本二开。基线 4d94025，仍在 GitGraph 专用 worktree；未改 App/Core 源码。

## 改动

- mod.json 增加 focusable:true，让宿主 pane.go 将可见图 block 纳入空间方向导航。
- main.js 仅对 Graph 角色等待 nextCommand；收到 focus 后聚焦已有 handle 并 notify。菜单、对话框、设置、更新窗口维持各自焦点处理。
- keys.json 不变：Alt＋上 / 下 / 左 / 右继续映射 pane.go。普通方向键、Escape 及图内 Git 行为不变。无相邻目标时沿用宿主行为。
- 以当前仓库 mod 源码和 Git 历史为二开依据，不要求每次生成新补丁。原有两个补丁留作追溯；保留 MIT / ISC 许可、初始来源和当前文件指纹。上游更新可选择性合入，不覆盖个人改动。本轮不改变上游 release 检查逻辑。

## 验证和边界

- main.js 通过 node --check；安装版 Herdr 的 check 在忽略目录中的 mod 副本执行，通过。生成的类型文件未进入 source。
- 审查仅 main.js / mod.json 的 chezmoi diff 后 apply，verify 通过且目标 diff 为空。原始两个文件备份到忽略验证目录。
- 真实窗口保持 git-campbell，原生命令依次执行 pane.go left、left、up、down、right。截图显示进入图后原终端蓝色焦点边框消失，向右返回后边框恢复。up / down 没有相邻 pane，不跳到隐藏目标。结束后用 pane.focus 恢复初始终端。
- CLI status 的 focused_pane 保留底层终端 pane，不能单靠该字段判断图焦点。命令均成功，无新增 mod 错误；原 laptop-rog-wsl SSH 不可达错误保留。
- 现场截图与命令轨迹仅存于忽略目录 .worktrees/gitgraph-validation/focus-*.png / focus-navigation.json，不收录用户终端内容。未模拟键盘鼠标、未重启 App/Core、未编辑 .state。
- 物理 Alt＋方向键事件和弹窗关闭后的实际键盘体验仍需用户试用；不把原生命令成功说成物理按键全部验收，也不将此次通过等同于原 G-A03 查看能力全部验收。
- 提交前核对 43 项现有管理文件，其中除有意修改的两个 mod 文件外，41 项生效文件的 SHA-256 保持不变；36 个 mod 当前指纹与 source / 生效文件相符。

全量复核发现 settings.json、themes/campbell.json、layouts/terminals-campbell.json 在本轮基线已与 source 存在换行 / JSON 数字格式差异；JSON 值相同，生效文件 SHA-256 自基线不变，未 apply 或 re-add 它们。其余 40 个目标 verify 通过、diff 为空；本轮两个目标包含其中。
