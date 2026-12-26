# Ubuntu 22.04 WSL 批量恢复代码和基础工具

2026-12-26 至 27 日，在[本机增量恢复](2026-12-26-ubuntu-2204.md)后继续。用户选择四个工作区及其可访问的嵌套源码，跳过 LFS 实体、数据集、镜像和大型二进制。保留原课程目录、独立项目和当前 Herdr 会话。没有启动自托管服务。

## 固定版本与恢复方法

先检查原有父仓的来源、工作树、stash 和额外 worktree。活动项目已在远端 main。其余三个空目标通过 GitHub HTTPS、单次 gh 凭据助手和浅克隆恢复，未修改全局 Git URL 映射。按每层 gitlink 检出，子仓处于 detached HEAD。编辑之前从确认的提交建立工作分支。

1. 从固定版本的文件树获取文件大小。GitHub 遇到截断则分树查询。AOSP 和 CNB 按同一 SHA 在 GitHub 查树，实际检出使用声明的远端。南大用 GitLab API 检查文件元数据。
2. 使用 `GIT_LFS_SKIP_SMUDGE=1`、`--depth=1` 和 `--filter=blob:none`。检出前用非锥形 sparse-checkout 排除选定路径。按扩展名、目录和大小筛选，20 MiB 以上保留确认的源码类型。部分课件、课程数据库、模型和二进制测试输入缺失，相关作业或测试可能需要单独取回。保留了依赖的小型测试资源、字体和源码头文件。
3. 用 `git submodule status --recursive` 对照固定 SHA，逐仓核对状态、稀疏索引、工作树、LFS 对象目录，并用 `git --no-lazy-fetch cat-file --batch-check` 检查排除对象是否已缓存。CS229 有一份 120,908 字节的 train.csv 在复查时才加入排除，工作树不再包含它，原 Git 对象仍在本地。
4. 本次恢复目录的 `code/` 下保留本机专用的 restore.py、audit.py、snapshot.py 以及 workspace.tsv、excluded.tsv、branches.tsv。按原基线续跑时先核验父仓和未提交内容，再依次运行三个脚本。父仓变化时重新盘点。排除清单可用于定位特定文件，勿直接全量关闭稀疏检出或执行 git lfs pull。

## 开发工具与测试

- 系统编译器和已有 Miniconda、NVM、rustup 保留。通过独立 Conda 环境 wsl-tools、用户目录中的 LLDB 和 TypeScript 工具及用户 bin 入口补齐缺项。pytest 用 uv tool 安装。未使用 sudo。
- GCC 和 Clang 编译运行 C17、C++20，CMake + Ninja 构建通过，LLDB 能解析 main 断点。Cargo、Clippy、格式检查通过，保留默认 nightly 并补齐 stable rust-analyzer。
- 在临时 uv 环境运行 pytest，另测 Ruff、Pyright、TypeScript 严格编译和 Node 执行。Go 验证 goimports、gopls、cgo 和 Delve 断点。
- 旧的本机 cpp.lua 覆盖 clangd 根目录检测，Neovim 0.11.4 在临时 C 项目中未连接。备份后通过 chezmoi 定向部署修订版，交给 nvim-lspconfig 检测根目录。对照测试验证 clangd 自动初始化，LazyVim 识别 32 个插件。VS Code 验证版本、Remote WSL 安装和扩展列表，未验证 GUI 编辑。
- 真实 PTY 验证 Zsh、config、gg、自动建议和 Git 工作树导航。本仓 Git 工作树 18 项、Herdr 13 项测试通过。活动项目 shell-snippet-trigger 在固定版本运行 `npm --ignore-scripts test` 通过。Docker Desktop 集成与 Windows Herdr 接入未改动，Docker 的系统补全链接仍悬空。

## 最终验收

| 工作区 | 父仓 main | 子仓 SHA 匹配 / 递归引用 | 排除路径数 |
|---|---|---:|---:|
| project_ongoing | 48dcfa3 | 18 / 18 | 63 |
| project_archive | fb38b12 | 9 / 9 | 2 |
| self_study | 93f7dc8 | 25 / 25 | 115 |
| self_host | 0778142 | 2 / 2 | 0 |

四个父仓和全部 54 个子仓工作树干净，32 条直属引用、22 条嵌套引用均与 gitlink 匹配。

归档子仓 `project_archive/Agent-DragonOS/mcp_rewrite` 首次 SSH 签名未完成。按[阿里云公布的指纹](https://help.aliyun.com/zh/yunxiao/user-guide/platform-key-fingerprint-verification)核验临时主机公钥后，用 Windows OpenSSH 定向选择 1Password 身份，由用户批准签名。固定提交 `1bce44ee46cb403ae0514e439c819dcc793b5851` 对应当时的 feat/mineru-mcp 分支。先过滤文件内容核对目录树，再检出 13 个文件，共 69,778 字节。未修改全局 SSH 设置或 known_hosts。后续访问仍需可用的 Codeup SSH 授权。

50 个 GitHub 子仓中，21 个默认分支指针与固定 SHA 不同。DragonOS 固定在 07bb11f5，核对时 master 领先 424 个提交。Linux、VirtualBox 和 kBuild 均已完成浅检出。四个工作区总占用 4,616,359,936 字节（约 4.30 GiB），包括 Git 对象。WSL 已用空间由约 69 GiB 升至 77 GiB，含工具链和缓存等同期变化。Windows C 盘可用空间由约 284 GiB 降至 280 GiB。

稀疏索引与清单一致，共排除 180 条路径，逻辑大小约 375.15 MiB。除上述 train.csv 外，排除项的独有对象均未缓存。各仓 .git/lfs/objects 下实测为零个文件。筛选按路径、扩展名、文件大小执行，未做全量内容分类。执行了临时 Go 模块的 go test 和 stable Rust 的离线 cargo test、Clippy 与格式检查，均通过。
