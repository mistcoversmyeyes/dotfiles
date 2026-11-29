# feat/nvim-editing-experience 文档增量迁移映射

日期：2026-11-29

迁移前基线：`feat/nvim-editing-experience` 的 `88209a511edd0f5757d2b136ab8c131e4fc8104c`（同步 `main` `32007cb` 后、保留本分支旧文档原位的基线；合并前 topic 提交为 `e653863`）。

本文件按 [分支约定](../../docs/constraints/BRANCHING.md) 记录 `feat/nvim-editing-experience` 开发中迁入 Matt skills 体系的独立文档迁移映射。历史命令与旧证据保留原路径；当前导航统一指向 `.scratch/`。迁移前正文可用 `git show 88209a511edd0f5757d2b136ab8c131e4fc8104c:<旧路径>` 获取。

## 规格与执行计划

| 旧路径 | 新位置 | 所属主题 |
|---|---|---|
| `docs/specs/2026-10-10-nvim-editing-experience-design.md` | [.scratch/nvim-editing-experience/spec.md](spec.md) | DEV-02：Neovim 通用编辑与中文输入体验 |
| `docs/specs/2026-10-21-nvim-c-cpp-rust-design.md` | [.scratch/nvim-c-cpp-rust/spec.md](../nvim-c-cpp-rust/spec.md) | DEV-02 / D 组：Neovim C/C++ 与 Rust 编辑环境 |
| `docs/exec-plans/active/2026-10-10-nvim-editing-experience.md` | [.scratch/nvim-editing-experience/history/2026-10-10-nvim-editing-experience.md](history/2026-10-10-nvim-editing-experience.md) | Neovim 通用编辑与中文输入实施计划 |
| `docs/exec-plans/active/2026-10-10-nvim-editing-acceptance.md` | [.scratch/nvim-editing-experience/history/2026-10-10-nvim-editing-acceptance.md](history/2026-10-10-nvim-editing-acceptance.md) | Neovim 编辑体验实际验收记录 |
| `docs/exec-plans/completed/2026-10-21-nvim-c-cpp-rust.md` | [.scratch/nvim-c-cpp-rust/history/2026-10-21-nvim-c-cpp-rust.md](../nvim-c-cpp-rust/history/2026-10-21-nvim-c-cpp-rust.md) | Neovim C/C++ 与 Rust 实施计划 |
| `docs/specs/index.md` 中本分支新增的 2 项规格索引 | [工作索引](../index.md) | 规格总索引 |

## 保全与移除

- 2 份规格与 3 份执行/验收记录正文完整保留；导航链接统一更新为 `.scratch/`、`docs/generated/` 与 `docs/references/` 现行路径。
- 本分支没有独立旧 tracker 文件；总待办主题对应已有工单 [DEV-02](../dev-tools-optimize/issues/02-nvim-system-formats.md)，在 Comments 中补充两份新规格入口，保持原 `needs-triage` 状态。
- `docs/references/` 与 `docs/generated/` 保留原位，仅修正其中指向旧 `docs/exec-plans/` 的两处相对链接。
- 历史提交保留原结构；迁移完成后移除残余 `docs/specs/` 与 `docs/exec-plans/` 目录。
