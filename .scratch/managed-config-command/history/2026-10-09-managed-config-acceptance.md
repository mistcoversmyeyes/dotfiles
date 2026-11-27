# config 命令手工验收清单

Record status: Manual acceptance checklist preserved from topic branch

Source: `docs/exec-plans/active/2026-10-09-managed-config-acceptance.md` @ `855807628f913bab32be3e66e48cce973d4aa8fc`

> **历史执行记录：** 以下手工验收清单保留原分支记录；旧路径与新位置的对应关系见 [迁移映射](../../dev-tools-optimize/migration.md)。

目标：确认在你的日常 Zsh + VS Code 中好用。先做 A，约 5–10 分钟；愿意修改一次登记表再做 B，约 5 分钟。复杂边界交给 C 的自动测试，不需要手工重演。

**状态：待你执行。** 下面的勾选框和结果表尚未填，不代表已经验收。

2026-10-09 现场已确认：默认 chezmoi source 为 `~/.local/share/chezmoi`，当前分支是 `feat/config-edit-registry`；registry、函数和补全的 HOME 文件与分支一致，已部署 config.zsh 中也有加载入口。此前 `/tmp` 实现工作区已移除。准备阶段不用再执行全量 apply。

设计依据：[配置入口规格](../spec.md)。实现记录：[实施计划](2026-10-09-managed-config-edit.md)。

## 准备：新开一个 Zsh 终端

新开终端，让真实 `.zshrc` 加载函数和补全。保留另一个原终端，方便比较习惯。

```zsh
chezmoi source-path
git -C "$(chezmoi source-path)" branch --show-current
whence -v config
config
```

预期：源目录为 `/home/yuming/.local/share/chezmoi`，分支为 `feat/config-edit-registry`，`config` 显示为 shell function；裸命令打印用法、18 个登记名称及 `reload`，不打开 fzf 或 VS Code。

如果函数未加载，先记录为启动入口失败，不要仅手动 source 函数后就判定准备通过。若文件尚未部署，参考文末的限定部署命令。

## A. 必测：日常操作

表中的 `Tab` 是键盘操作，不是输入字母。VS Code 使用 `--wait`：关闭本轮打开的文件标签后，终端才应返回；窗口里已有的其它标签不用关闭。

| 勾选 | 编号 | 怎么做 | 通过的表现 |
|---|---|---|---|
| [ ] | A1 帮助 | 执行 `config zsh --help`、`config reload --help` | 前者先列三个 Zsh 登记路径，再显示原生 edit 帮助；后者只说明重载。均不打开选择器或编辑器 |
| [ ] | A2 补全 | 输入 `config ` 后按 Tab；再输入 `config zsh --wa` 按 Tab | 能看到 ssh/zsh/registry/reload 等名称；`--wa` 能展开为 `--watch`。输入 `config zsh --` 后列出候选时有原生参数说明，整个过程不打开编辑器 |
| [ ] | A3 带值补全 | 输入 `config zsh --source /tmp/` 按 Tab；再试 `config zsh --source=/tmp/` | 两种形式均能补全目录，等号和前缀没有丢失。只试补全，不执行这两条命令；最后按 Ctrl+C 清空输入 |
| [ ] | A4 单文件 | 执行 `config bash`，不修改文件，关闭标签 | 直接打开 `.bashrc` 的源文件，没有 fzf；关闭标签后终端返回 |
| [ ] | A5 默认选择 | 执行 `config zsh`，不按 Tab，直接 Enter | fzf 出现三个登记文件；只打开当前高亮的一项，没有额外文件 |
| [ ] | A6 多选窗口 | 再执行 `config zsh`，用 Tab 勾选 `.zshrc` 和 `.p10k.zsh`，然后 Enter | **一个新的 VS Code 窗口内有两个选中文件的标签**，没有未选中的 config.zsh；关闭这两个标签后终端返回。实际窗口和标签数必须亲眼确认 |
| [ ] | A7 取消 | 执行 `config zsh`，在 fzf 中按 Esc；立即执行 `echo $?`。再试一次 Ctrl+C | 两次均返回 130，没有新编辑窗口，也没有进入整个源目录 |
| [ ] | A8 目录范围 | 执行 `config nvim` 查看列表，然后取消 | 能看到 nvim 的五个明确文件和 lua 下的配置；没有 lazy-lock.json。再执行 `config ssh --help`，不含生成的 `.ssh/1Password/config` |
| [ ] | A9 旧习惯 | 执行 `ssh -V`、`zsh --version`；执行 `zshrc` 后不改文件并关闭标签 | SSH/Zsh 正常；`zshrc` 打开 `.zshrc` 的源模板。新终端里不用 `ssh config` / `zsh config`，统一使用 `config ssh` / `config zsh` |
| [ ] | A10 源编辑 | 按下方步骤给 Bash 源文件加一行临时注释 | 修改体现在仓库的 dot_bashrc 中，HOME 的 `.bashrc` 不变；随后删掉测试注释 |

默认 chezmoi 编辑可能打开 `/tmp/chezmoi-edit…/.bashrc` 或 `.zshrc.tmpl` 这样的硬链接。**临时路径本身不算失败**；A10 用实际 source diff 确认编辑来源。模板打开后应看到模板源码，而非已经替换成秘密值的 HOME 内容。

### A10 的复制命令

这项只加一行注释，不使用 `--apply` 或 `--watch`。若 source 已有其它改动，不要恢复整个文件，只删除本次注释。

```zsh
config_accept_bash_before=$(sha256sum "$HOME/.bashrc")
config bash
```

在编辑器中加上 `# config-acceptance-note`，保存并关闭本轮标签。回到同一个终端：

```zsh
git -C "$(chezmoi source-path)" diff -- dot_bashrc
[[ $(sha256sum "$HOME/.bashrc") == "$config_accept_bash_before" ]] \
  && print 'PASS: HOME 未改变' || print 'FAIL: HOME 有变化'
```

预期 source diff 有刚加的注释，而 HOME 检查为 PASS。再执行 `config bash`，删掉这行注释，保存并关闭；核对 source diff 回到测试前状态。

**A 的结论：** A1–A10 全通过才算日常入口验收通过。A6 是此前未确认的窗口验收项；不能用“命令退出码 0”代替观察。

## B. 可选：修改登记表与刷新

全部在**同一个测试终端**完成，验证当前 Shell 的快照。过程中只部署登记文件，不 apply SSH、Zsh 或全部配置。

1. 执行 `config registry`。在数组的右括号前临时加入一对：

   ```zsh
   acceptance "$HOME/.bashrc"
   ```

   保存并关闭编辑标签。不要使用 `--apply`。

2. 执行 `config acceptance --help`，再立即执行 `echo $?`。预期仍为未知工具、返回 2：仅修改源没有刷新登记。

3. 部署这一个登记文件：

   ```zsh
   chezmoi apply "$HOME/.config/config-edit/registry.zsh"
   config acceptance --help
   echo $?
   ```

   预期仍为未知工具、返回 2：已部署文件尚未替换当前 Shell 快照。

4. 执行：

   ```zsh
   config reload
   config acceptance --help
   ```

   预期能看到 `.bashrc` 登记与原生帮助。输入 `config acc` 按 Tab，应补全为 `acceptance`；补全后按 Ctrl+C 清空输入。

5. 清理临时登记并验证 source 刷新：执行 `config registry`，只删除刚加的 acceptance 这一对，保存并关闭；然后：

   ```zsh
   chezmoi apply "$HOME/.config/config-edit/registry.zsh"
   config acceptance --help
   echo $?
   source ~/.zshrc
   config acceptance --help
   echo $?
   ```

   source 之前仍可识别 acceptance、返回 0；source 之后为未知工具、返回 2。工具名补全也不再出现 acceptance。

- [ ] B1 源修改不会自动刷新
- [ ] B2 apply 登记仍保留旧快照
- [ ] B3 reload 同时刷新命令与补全
- [ ] B4 source `.zshrc` 刷新，临时登记已清理

重载失败保留旧快照已由 C 覆盖，不需要故意破坏日常登记文件。这里也不用对真实 SSH/Zsh 执行 `--apply` 或 `--watch`。

## C. 可选：一键跑已有边界测试

在 WSL/Linux Zsh 中执行。fixture 使用临时目录和无秘密文件，不会 apply 到真实 HOME；integration 的编辑器是记录参数的替身，不启动 VS Code。

```zsh
(
  cd "$(chezmoi source-path)" || exit
  zsh -f tests/test-config-edit.zsh core &&
  zsh -f tests/test-config-edit.zsh interaction &&
  zsh -f tests/test-config-completion.zsh &&
  zsh -f tests/test-config-edit.zsh integration
)
```

预期依次打印 `PASS core`、`PASS interaction`、`PASS completion`、`PASS integration`，整段返回 0。共 27 个命名用例，覆盖快照/失败重载、空格与引号、异常选择、原生参数边界、模板、apply 和 watch。core 的故障测试会打印预期错误；integration 的快速编辑器替身会触发原生 “returned in less than 1s” 提示。以 PASS 标记和最终状态判断，不要求日志没有任何错误字样。

只修改默认源目录所在分支，不能说明现有终端一定已经加载新函数；A 的新终端测试负责验证这一点。

## 结果：复制这段发回来即可

```text
分支/commit：
新终端准备：通过 / 失败
A：全部通过 / 失败编号（例如 A2、A6）
B：通过 / 未测 / 失败步骤
C：通过 / 未测 / 失败测试名
A6 实际窗口数、标签数：
体验：哪些操作顺手，哪些操作费劲：
失败命令/按键、实际表现、退出码：
临时注释和 acceptance 登记：已清理 / 未清理
```

不需要整理完整日志，也不要复制私有配置内容。出现问题先记录编号、命令/按键和实际表现，保留现场即可；不用先自行重装或调整配置把症状掩盖。

## 仅在入口文件缺失时：限定部署

当前现场已部署，正常不用执行此节。先确认默认源目录确实包含新分支的三个新增文件；如果以后换机器尚未部署，在 WSL/Linux 中执行以下限定范围。

```zsh
config_accept_custom=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}
config_accept_targets=(
  "$HOME/.config/config-edit/registry.zsh"
  "$config_accept_custom/config/config_edit.zsh"
  "$config_accept_custom/completions/_config_edit"
  "$config_accept_custom/config/config.zsh"
)
chezmoi --use-builtin-diff diff "${config_accept_targets[@]}"
# 阅读上述 diff 后再部署这一组目标。
chezmoi apply --parent-dirs "${config_accept_targets[@]}"
```

随后新开 Zsh，从准备阶段开始。config.zsh 是现有私有模板，渲染需要正常的 1Password 条件；缺字段时按仓库规则失败。文档中的部署命令交给你决定执行，本次文档编写没有代你 apply。
