# GitGraph：提交、文件与 diff 的键盘浏览

2026-11-12，用户指出仅移入焦点没有实际用途，并确认补齐提交 → 文件 → diff → 返回。基线 d731e22，仍在 feat/herdr-gitgraph 专用 worktree；本轮产品代码只改 graph.js。

## 行为

- 提交列表有独立 cursor；↑↓ 只移动选择，不触发 Git 查询 / checkout，Enter 才打开详情。文件列表 ↑↓ 选择文件、Enter 打开 diff。
- diff ↑↓ 逐行滚动；三个区域均支持 PageUp / PageDown（12 项 / 行）及 Home / End。提交 End 只到已加载的末端，在末端继续 ↓ 可加载下一批。
- Esc 先关闭选择器，再从 diff 返回文件、从详情返回提交；返回保留之前的提交 / 文件位置。Manygit 打开仓库后的返回行为沿用原实现。
- 图有焦点边框，提交和文件有选中背景。使用宿主 VirtualListScrollHandle / ScrollHandle 将选择带入视口；文件详情的 metadata/count 归为第一个直接子节点，后续文件行可按索引定位。
- 只处理无修饰的按键，Alt＋方向键等组合继续交给宿主。鼠标双击标签 / 菜单动作不变，Enter 只打开查看路径。
- 不扩展 Manygit 仓库列表或分支选择器的键盘导航，不修改 App/Core、keys.json、布局或配色文件。

## 验证

- 新增 tests/herdr-gitgraph-keyboard.test.mjs：先观察旧源码在三个键盘用例上因缺少行为断言失败，再实现至通过。它运行真实 Graph 和临时 Git 仓库，仅替换无法在 Node 中运行的 Herdr / GPUI 宿主边界；通过真实 Git 文件详情与中文文件 diff 验证 Enter 链路，检查滚动请求、边界、修饰键透传、删除提交后的选择校正、加载中 / 空文件和逐层 Esc 返回。
- 连同已有路径回归执行 node --test tests/herdr-gitgraph-*.test.mjs：4 个测试通过。未运行无关 dotfiles 测试；没有将宿主替身测试当作真实物理按键验收。
- 安装版 Herdr check 对完整 mod 副本通过；另用忽略目录里的临时入口分别渲染 50 文件列表和 100 行 diff，执行文件 End / diff PageDown 的 JS 处理，原生渲染与滚动 API 检查通过。临时入口没有进入 source。
- 审查 graph.js 的 diff 后仅 apply 该文件，verify 通过、diff 为空。源码 / 生效文件当前指纹已更新，42 项其他管理文件的生效 SHA-256 与本轮基线一致。管理范围仍为 43 项；两个仓库回归均不部署到 HOME。
- 真实 App 热加载后图恢复显示，命令移入时显示焦点边框，随后恢复原终端焦点。无新增 mod 错误，原 laptop-rog-wsl SSH 不可达错误保留；未模拟键盘鼠标、未重启 App/Core、未编辑 .state。
- 实际 Windows 按键链路、长列表滚动手感与原 G-A03 的真实 UI 交互仍需用户试用，工单保持 ready-for-human。现场截图、备份和命令状态只存忽略验证目录，不收录用户终端内容。
