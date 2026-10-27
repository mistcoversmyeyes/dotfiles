# 系统开发工具体验优化 Backlog

2026-10-09：按用户确认整理主线范围与状态。此表用于登记主题；具体格式覆盖、插件选型与实施步骤在对应主题展开时确定。

## 待推进

| ID | 主题 | 范围 | 状态 |
|----|------|------|------|
| DEV-01 | VS Code 系统开发常用文件格式编辑体验优化 | 合并原“系统开发常用文件格式的编辑支持”和“Makefile 编辑体验”；关注补全、说明、定义跳转、符号搜索及 snippets，并考虑插件开销 | 待推进 |
| DEV-02 | Neovim 系统开发常用文件格式编辑体验优化 | 新建独立主题，关注系统开发常用文件格式的编辑支持；覆盖范围与具体配置待讨论 | 待推进 |
| DEV-03 | Agent runtime 配置与使用体验优化 | 首批考虑 Codex、Claude Code TUI；保留用户当前 CC Switch 管理优先级，后续明确与 chezmoi、独立 Skills 仓库的职责和配置写入边界；考虑配置复现、日常使用与开销优化，敏感值、认证及会话运行状态按仓库约束处理 | Backlog；用户暂不展开 |
| DEV-04 | Git CLI 配置与交互体验优化 | 2026-10-11 用户提出 Git CLI 配置需要调整；首个场景是希望分离 HEAD 时，`git checkout HEAD` 未进入 detached HEAD 的操作痛点。后续核查原生命令语义及现有配置／alias，再确定配置或操作入口的改法，具体范围待讨论 | Backlog |
| DEV-05 | Codex Memory 调优与记忆维护 | 2026-10-19 用户提出：调优 Memory，使 Codex 执行任务时更理解个人偏好、习惯与工作上下文。进阶需求：支持跨机器迁移复用、持续改进，并能识别和丢弃过时记忆；具体方案与验收标准待讨论 | Backlog |
| DEV-06 | Git 主仓别名切换与 CNB 备份 | 以 topic 最终方案为准：通过 `work:` 切换主平台，保留固定 GitHub／CNB 镜像入口，完成本轮快照与 LFS 备份；双推留待逐项目配置 | 用户于 2026-10-27 确认本轮实施完成；待合入；遗留仓库条件见下文 |

### DEV-06 实施结果与合入状态（2026-10-27）

- 用户确认已在 fork session 完成本轮实施，但尚未合入。实现分支为 `feat/github-hot-backup-config`，本次核对 HEAD 为 `37945d7`；该提交尚不在 `dev/systemetic-dev-tools-optimize` 的历史中。本次只同步 backlog，不 merge、不 push。
- 最终设计替代 2026-10-23 的默认双推草案：`origin=work:<owner>/<repo>.git` 为可切换工作入口，`github=github:<owner>/<repo>.git` 与 `cnb-mirror=cnb-mirror:<owner>/<repo>.git` 为固定平台入口。全局别名由 chezmoi 管理，当前设计以 CNB 为主仓；不新增自动双推、后台同步或日常 Git 包装器，双推留待逐项目配置。
- 按实现分支截至 2026-10-26 的结果记录：累计 51 个符合条件的仓库统一 remote；三个 LFS 仓库完成独立空缓存恢复验收。备份按冻结的 GitHub 远端分支快照执行，不等同于全部本地分支／标签均已上传。本次未重新执行云端或运行时验收。
- 遗留项保留：`harness-forge` 缺失浅边界父提交；`SCUT-MicroserverAndContainer-Resource`、`SICP-Lisp-ZhCN` 待恢复可信远端快照；`CMU15-445Lab`、`vllm-omni`、`deb-downloader` 因来源／上游关系不套用本轮个人 origin 统一规则，不能记为全部备份完成。
- Submodule 保持单一克隆来源，失效时手动修改；凭据沿用独立认证机制，不写入 URL 或版本库。
- 规格、完成计划与结果报告当前位于实现分支：`docs/specs/2026-10-24-github-cnb-repository-backup-design.md`、`docs/exec-plans/completed/2026-10-24-git-url-aliases-cnb-backup.md`、`docs/exec-plans/completed/2026-10-25-cnb-lfs-snapshot-backup.md`、`docs/generated/2026-10-26-three-repository-backup-result.md`。合入时以 topic 的详细执行记录为准，保留本条最新状态。

## 已解决

| 主题 | 收尾依据 |
|------|----------|
| Bash／Zsh／POSIX sh 编辑体验 | 用户确认已解决；已知解析限制保留，后续具体问题单独处理 |
| VS Code 插件启动优化 | 用户确认已解决；结束本轮专项优化，保留不维护本地侵入式插件补丁的约束 |
| 统一 `config <tool>` 配置编辑入口 | 用户确认已搞定；实现与验证记录见[规格](../specs/2026-10-07-managed-config-command-design.md)及[实施计划](active/2026-10-09-managed-config-edit.md) |

“已解决”记录用户对体验主题的收尾决定；Git 合入状态以实际分支为准。Herdr／WezTerm 专项问题继续由[技术债清单](tech-debt-tracker.md)追踪。
