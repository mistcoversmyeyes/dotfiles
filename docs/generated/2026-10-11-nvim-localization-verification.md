# Neovim 中文界面增量验证

日期：2026-10-11。分支：`feat/nvim-editing-experience`。

## 授权与实现

用户批准在现有 LazyVim 上提供常用界面与原生操作中文提示，复用社区公开配置，保持原生按键行为并检查性能。属于既有配置的 bounded 增量，没有创建新的子系统或书面实施计划。

- `dot_config/nvim/lua/plugins/chinese.lua`：静态描述翻译表，通过 WhichKey `replace.desc`、`spec`、`triggers`，Snacks 首页条目和 lualine `fmt` 配置接入。未知文字／模式原样保留。`g` 和 `z` 使用上游支持的显式触发配置；200 ms 只控制弹窗，不改 Vim 映射超时。
- 唯一新增依赖 `yianwillis/vimcdoc`，锁定 `53a7a8637808da6952b0ff02fd745de738ae0a1c`。其文档需在首次 `:help` 前进入 runtimepath，采用 `lazy=false`；加载的是文档及很小的帮助语言设置，不引入后台进程或网络翻译。其余锁定提交没有改变。
- `.mo` 核查：当前 Neovim AppImage runtime 的 `lang/*/LC_MESSAGES/*` 为空；`language messages zh_CN.UTF-8` 后 E492 仍为英文。因此原生错误消息保留现状，不修改操作系统 locale 或安装包。

社区依据：[WhichKey 配置和触发规则](https://github.com/folke/which-key.nvim)、[lualine 组件 fmt](https://github.com/nvim-lualine/lualine.nvim#component-options)、[vimcdoc](https://github.com/yianwillis/vimcdoc)。未搬用另一套个人发行版的按键／插件配置。

## 正确性与回归

临时完整 LazyVim 探针 `/tmp/nvim-localization-probe.lua`，运行器 `/tmp/nvim-localization-run.sh`；隔离 XDG，复用已安装插件的只读源目录，禁用下载和更新，假后端替代输入法以避免发送 Windows 按键。

基线真实消费 WhichKey 描述时，断言 `operator hint is not localized` 失败；加入配置后通过：

- 原生复制与文件首行提示显示中文，未知第三方描述保持英文。
- 状态栏普通模式显示中文，未知模式保持原文；首页查找文件条目显示中文。
- `ygg`、`yyp` 没有被映射替换；中文三行的 `ygg` 寄存器内容、`yyp` 插入副本、`gcc` 注释／取消结果全部正确。
- `help usr_02` 选择 `.cnx`；`help lua-guide` 回退 Neovim `.txt`；`help usr_02@en` 强制英文。
- WhichKey 无配置警告，输出 `LOCALIZATION_INTEGRATION_OK`。
- 原有输入法测试 11 状态 + 7 后端 + 12 模式事件，共 30 项通过；Herdr 回归输出 `HERDR_OPEN_TESTS_OK`。
- 已有 stylua 检查和 `git diff --check` 通过。

这是实际配置／文本结果验证，不代表三终端物理键、弹窗显示宽度或主观响应验收。

## 启动开销

[原始样本](2026-10-11-nvim-localization-benchmark.json)。同一 Neovim 0.11.4 AppImage 解包后的二进制、同一已安装 LazyVim 插件，配置分别取本次修改前／后的版本。三个预热轮次后，12 组交替运行；各自创建新进程，强制触发 VeryLazy，统计进程启动到退出的 wall time。XDG 隔离、输入法假后端、下载／更新关闭，操作系统缓存已预热。

| 方案 | 中位数 | 最小值 | 最大值 |
|---|---:|---:|---:|
| 基线 | 225.809 ms | 224.125 ms | 269.296 ms |
| 中文配置＋vimcdoc | 231.069 ms | 222.053 ms | 259.005 ms |

中位数增量 5.260 ms。样本有运行噪声；这个结果不等于真实终端首屏耗时、冷缓存结果或输入法切换延迟，不据此宣称零开销。没有新增后台翻译、轮询或工作区扫描。

## 部署

配置验证与自审后，按当前会话真实 HOME 配置授权精确部署 `lua/plugins/chinese.lua` 与 `lazy-lock.json`；已验证的官方 vimcdoc 克隆安装到 `~/.local/share/nvim/lazy/vimcdoc`。部署前确认 HOME 锁文件仍等于修改前版本，新增配置／插件路径仍不存在；备份路径为 `~/.local/state/nvim-editing-backup/20261011T113415Z-localization`。

chezmoi 两文件 apply exit 0，source/HOME 内容比对 2/2 通过，见 [部署清单](2026-10-11-nvim-localization-deployment.json)。将部署后的 HOME 两文件复制到同一隔离完整 LazyVim 环境，再次输出 `LOCALIZATION_INTEGRATION_OK`。重新启动日常 Neovim 即可试用；现有运行进程没有被重载或关闭。

原有 IME 三文件没有重新 apply；默认 source 仍指向 `~/.local/share/chezmoi` 的另一 feature 分支，未 merge／push。本次配置尚未进入默认来源，普通全量 apply 仍可能恢复旧锁文件。

回滚时先核查本次部署后是否产生用户修改，再恢复备份 `lazy-lock.json`、删除本次新增的 `lua/plugins/chinese.lua`；vimcdoc 插件目录可单独移除。备份 manifest 记录存在性和部署后 hash。
