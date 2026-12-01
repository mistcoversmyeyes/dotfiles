# Force Constraints

## Deployment Boundary

- 支持 Linux Server / WSL / Windows；Windows（包括从 Git Bash 调用 chezmoi）可执行 apply，不设整个平台的禁令或 Herdr 专属 allowlist。
- 平台差异由 chezmoi 模板与 `.chezmoiignore` 表达；Windows 可 apply 不代表全部现有配置已完成 Windows 适配。
- Git Bash 交互配置仍沿用原生体验；其 prompt / 补全的重新适配属于独立功能。

## Secrets

- 非敏感配置由 chezmoi 管理，敏感值以 1Password 为 source of truth。
- 本地 dotfile 含敏感内容时，必须先用 `op` 上传，再改成 apply 时渲染的模板。
- 缺少 1Password item 或 field 时必须失败，不得渲染为空值继续执行。
- 含渲染后秘密的目标文件必须保持 private file mode。
- <!-- TODO(harden): 增加提交前 secret/template 与目标文件权限检查。 -->

## Scope Protection

- `.agents` 由独立仓库管理，不纳入本仓库。
- SSH 私钥、known_hosts、认证状态、缓存、历史、数据库和 GUI 运行时状态不得纳入 chezmoi。
- systemd user units 只管理文件，不自动 enable/start。
- `scripts/` 为仓库一次性维护工具，由 `.chezmoiignore` 排除，不部署为 HOME 命令。
- `git worktree cd` 只导航已注册的 worktree 根目录；不修改系统 Git，不以路径构造 eval 代码，也不覆盖用户已有 git alias/function。补全描述必须与插入路径分离，不覆盖现有菜单样式和键位。

## Documentation Maintenance

- 变更部署边界、秘密管理方式或 source layout 时，同步更新对应 spec、ARCHITECTURE.md 与本文件。

## Workspace Artifact Paths

- 工作入口：[.scratch/index.md](.scratch/index.md)。
- 规格：`.scratch/<feature>/spec.md`；工单：`.scratch/<feature>/issues/<NN>-<slug>.md`。
- 可选执行计划：`.scratch/<feature>/plan.md`；历史计划与证据：`.scratch/<feature>/history/`。
- 所有技能在本仓库使用以上工作文档路径；GLOSSARY 与 ADR 布局见 [domain rules](docs/agents/domain.md)。
- `.scratch/` 为版本化仓库记录；其隐藏目录由 chezmoi 自动忽略，`docs/agents/` 在 `.chezmoiignore` 中显式排除。
- 旧分支合入前先独立提交文档迁移，完成条件见 [分支规则](docs/constraints/BRANCHING.md)。

## Git Constraints

- 分支、合入与 worktree 规范见 [docs/constraints/BRANCHING.md](docs/constraints/BRANCHING.md)。
- 提交格式与原子提交规则见 [docs/constraints/COMMIT.md](docs/constraints/COMMIT.md)。
