# VS Code 系统开发格式接入（WSL）

本轮接入 Nix、CMake、Kconfig 和 DeviceTree。Nix 沿用既有 Nix IDE + nil；Simple LSP Client 负责 neocmakelsp 0.11.2 与 kconfig-lsp 0.3.4。DeviceTree 使用官方独立客户端 KyleMicallefBonnici.dts-lsp 0.14.2，其后端由发布包提供，不经过 Simple LSP Client。

所有现有扩展保持启用。保留 `*.asm → gas`、`*.txt → wat`、Enter/Tab 习惯与个人 snippets；仅新增 `CMakeLists.txt → cmake` 精确例外。

## 首次配置

前提：WSL x86_64、Node.js >=20、npm、可运行的 cmake，以及已安装的相关 VS Code 扩展。

```sh
chezmoi diff --recursive ~/.config/vscode-system-editing ~/.local/bin/vscode-system-editing-setup
chezmoi apply ~/.config/vscode-system-editing ~/.local/bin/vscode-system-editing-setup
vscode-system-editing-setup install
vscode-system-editing-setup configure
```

若 chezmoi diff 使用 `code --wait --diff`，需要关闭其差异窗口才能继续。部署仅限上面两个目标，不使用全量 apply。

install 显式安装固定版本和摘要校验后的包，不修改编辑器设置。source 中测试产生的 node_modules 由 .chezmoiignore 排除；运行依赖只由 install 准备，不在打开编辑器时下载或编译。安装目录为 `~/.local/share/vscode-language-servers/<服务>/<版本>/`，清单与摘要见 servers.json。

configure 定点更新当前 WSL 的 `~/.vscode-server/data/Machine/settings.json`：四个 CMake 开关、neocmakelsp/kconfig 两个 server 条目，以及 files.associations 中的 CMakeLists.txt。其余关联、Shuck、Nix、设备树、其他条目和注释保留。重复执行无差异不产生备份。Node/后端缺失、失效、摘要变化或 JSONC 歧义均在写设置前失败。

### DeviceTree 独立客户端

先在 WSL 内置默认 Profile 安装发布包 `KyleMicallefBonnici.dts-lsp@0.14.2`，然后运行：

```sh
vscode-system-editing-setup configure-devicetree
```

本轮使用官方 0.14.2 VSIX；SHA256 `8829ea66984c3fd86fc3f0cab7f49d8297f74fc75d8d7833277b3285c98e8f21`。可在 WSL 的扩展面板安装指定版本，或用当前 VS Code Server 的 `bin/code-server --install-extension <VSIX路径>` 安装进默认扩展登记。其他 Profile 独立登记不自动变更。

configure-devicetree 在写设置前检查固定版本安装登记及 package.json，并拒绝与旧 `simpleLspClient.servers.devicetree` 共存。十五个独立路径：七个设备树后缀关联、七个 `[devicetree]` 编辑选项（snippet 排序/可见/Tab、格式化器、关闭保存格式化、四空格缩进）及 `devicetree.defaultShowFormattingErrorAsDiagnostics=false`。原 `[dts]` 与 Andy 扩展保留；新语言由独立客户端负责格式化，格式问题不混入语义诊断。

个人 snippets 若限制为 `scope: "dts"`，将其 scope 扩成 `"dts,devicetree"`；本机五个 DTS snippets 已按此迁移并单独备份。不要改变正文或前缀。该用户 snippets 文件在 Windows VS Code User 层维护，此步骤是 VS Code 用户文件定点迁移，不是 Windows chezmoi apply。

不在全局写入项目 bindings。将 `examples/devicetree.settings.json` 按项目实际路径合入项目的 `.vscode/settings.json`，设置主 DTS、overlay、bindings 与 include 路径；保留原项目设置。没有显式上下文时客户端允许按打开的 DTS 建立临时上下文。

旧 Simple LSP DeviceTree manifest 仍被 configure 拒绝，避免恢复失败的初始化组合。旧设备树 journal 仍可回滚。

配置后重开项目窗口或执行 Simple LSP Client: Restart Servers。Remote Machine 设置对同一 WSL 的其他 Profile 可见，验收使用内置默认 Profile；中文界面名称为“默认”，不能用不存在的英文名称误建空 Profile。

## 备份与回滚

configure 输出备份：`~/.local/state/vscode-system-editing/backups/<时间戳>/`，目录 0700、文件 0600。

```sh
vscode-system-editing-setup rollback '/实际备份目录'
```

只恢复备份登记的受管键，原缺失键删除；之后修改的无关键和关联保留。受管键被用户再次修改时，整次回滚停止。原设备树条目/开关的历史 journal 继续兼容，不能用整份旧 settings 覆盖后续编辑。

## 触发、开销与验收

- 后端只匹配 cmake 或 kconfig 文档；Nix 使用原客户端。恢复相关标签页也会触发。关闭最后一个文件不承诺立即退出，关闭窗口/重启客户端才结束服务。
- 通用客户端使用第一个 workspace folder，不承诺多根窗口逐根独立上下文。
- CMake Tools 保留构建，关闭重复语言服务、自动 configure 和 kit scan。neocmakelsp 仍会调用 cmake/编译器探测、写 `.cache/neocmakelsp/` 或已有 build 的 File API query；不能把它们误称为执行项目 configure。
- CMake 含变量的 include 路径（包括 `${CMAKE_CURRENT_LIST_DIR}`）在该固定版本下依赖已生成的项目 CMake 缓存。未配置项目先使用 CMake Tools: Configure，再验证跨此类 include 的补全/跳转；本地定义及样例的字面量 include 无需该前提。本工具仍不自动 Configure。
- Kconfig 会扫描工作区匹配文件并递归 source；工作区外引用不索引，文件名过滤不是目录排除，不计算 .config 生效状态。
- DeviceTree 专用客户端还会因 C/C++/YAML 激活，同窗口复用一个服务；普通 C/C++ 无 DTS 上下文时已测空闲 CPU 很低，后端 RSS 约 75–81 MiB。关闭文件不保证立即释放，关闭窗口结束。Nix 不迁移环境，不自动归档或求值 flake inputs。

真实客户端能力以验收记录为准，安装成功不代表功能验收通过。版本更新需显式修改清单和摘要并重新验收，不使用 latest。

源目录测试：`npm --prefix dot_config/vscode-system-editing test`（需要 Node/npm 与 chezmoi）。
