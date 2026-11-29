# GitGraph：移出焦点后边框延迟

2026-11-12，用户提供前后两张截图：键盘已回到终端，GitGraph 仍短暂显示蓝框。基线 24ab067。

## 根因与修复

此前 `.when(this.handle.is_focused(), ...)` 在 JS render 时采样焦点，得到静态边框色。宿主在图与同一个底层终端间导航时，供 mod 读取的 focused/panes 等数据未必变化，不能依靠该数据触发重新渲染；下一次其他刷新才会纠正边框。

改为 `.focus((e) => e.border_color(t.accent))`。安装版 gpui-kit.d.ts 声明该原生状态样式；materialize.rs 将其直接传给 GPUI StatefulInteractiveElement::focus，Window::focus 触发原生 refresh。因此由原生焦点状态决定边框，不引入轮询、定时器或重复状态。

产品代码仅改 graph.js 一行，不改导航键、选中状态或 Git 行为。

## 复现与验证

- 不模拟键盘鼠标，使用 Herdr 原生 pane.go left / right 往返三次，每次进入和移出后立即 shot，最终 pane.focus 恢复原终端。修复前后使用相同命令和取样区域，没有人为等待定时刷新。
- 在图左边框区域（截图宽度 0.137–0.142、高度 0.06–0.95）计数 #0078D4 像素：修复前每组进入 / 移出为 3696 / 3696；修复后均为 3696 / 0。证明移出后的首张截图不再残留蓝框，不据此声称测得精确的显示延迟毫秒值。
- 结果 JSON、截图、原文件备份和 diff 仅保存在忽略目录 .worktrees/gitgraph-validation/border-*，用户终端内容不进版本库。
- node --test tests/herdr-gitgraph-*.test.mjs：4 项通过；原生 Herdr check 在临时 mod 副本通过。未为这一行样式修复制造镜像实现的单元测试，以真实窗口前后复现为回归证据。
- 审查单行 diff 后只 apply graph.js；verify 通过、diff 为空。其余 42 个生效文件的 SHA-256 与本轮基线一致，36 个 mod 当前指纹与 source / 生效文件相符。
- 无新增 mod 错误；原 laptop-rog-wsl SSH 不可达错误独立保留。未重启 App/Core、未修改 .state；原 G-A03 交互验收状态不因本修复而关闭。
