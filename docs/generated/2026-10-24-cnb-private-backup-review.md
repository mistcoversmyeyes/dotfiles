# 暂停仓库复核与四项私有快照备份

日期：2026-10-24。分支：`feat/github-hot-backup-config`。

本记录补充[首轮结果](2026-10-24-github-cnb-batch-result.md)与[42 仓库命名空间迁移](2026-10-24-cnb-mirror-migration-result.md)，不修改两轮历史事实。

## 明确批准与实际交付

用户先批准 SelfStudy-VirtualBox-Src、Personal-OpenClaw-Config、SCUT-BlockChain-Project 私有原样备份，随后在阅读 Keycloak 具体复核结果后明确回复“原样备份私有仓库把”。四个仓库均已完成私有原样备份，针对这四个仓库接受历史扫描命中，不将它们统称为误报，也不扩大到其他仓库。

| 仓库 | 私有 CNB 镜像 | 上传的冻结 GitHub 快照 | 验证 |
|---|---|---|---|
| Personal-OpenClaw-Config | [仓库](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/Personal-OpenClaw-Config) | `main` → `e7611d007811` | Private、分支 SHA 一致、零标签、本地状态和配置不变 |
| SCUT-BlockChain-Project | [仓库](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-BlockChain-Project) | `dev/back_end` → `b6c61ab97ca4`<br>`dev/front_end` → `ea2eb7283e77`<br>`main` → `b9eb1959c2a1` | Private、分支 SHA 一致、零标签、本地状态和配置不变 |
| SelfStudy-VirtualBox-Src | [仓库](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SelfStudy-VirtualBox-Src) | `main` → `b49c896022c1` | Private、分支 SHA 一致、零标签、本地状态和配置不变 |
| Infra-Keycloak-Migration | [仓库](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/Infra-Keycloak-Migration) | `main` → `7990419f15b4` | Private、分支 SHA 一致、零标签、本地状态和配置不变 |

四个仓库共上传六个快照分支。上传前及上传后均读取 API 确认准确路径、仓库 ID、Private、Owner 和非冻结状态；再次读取 Git 远端分支进行 SHA 校验。没有向 GitHub 推送，没有上传标签、额外本地分支、强推或改写历史。

本轮只创建 CNB 镜像并上传，四个仓库的本地 remote/跟踪关系保持原样，尚未迁为 `origin=work:...`。逐 worktree 的状态、index SHA256、本地分支 SHA 和 config 原始字节前后相同。

对象完整性与所有可达 blob 的 LFS 指针前缀检查均通过：

| 仓库 | 可达对象 | Blob 数 | Blob 原始总字节 |
|---|---:|---:|---:|
| Personal-OpenClaw-Config | 289 | 142 | 6091128 |
| SCUT-BlockChain-Project | 376 | 206 | 8603400 |
| SelfStudy-VirtualBox-Src | 1328139 | 510011 | 32596991065 |
| Infra-Keycloak-Migration | 34 | 16 | 339938 |

## Blockchain 的 15 条历史命中

| 分类 | 记录数 | 核查结果 |
|---|---:|---|
| 代币合约地址 | 6 | `nativeCurrencyTokenAddress` 等公开地址值，非私钥 |
| Scaffold-ETH Alchemy Key | 2 | 与上游历史版本 `19f0ea1` 的默认 Key 完全相同，非个人新增 Key |
| Yarn 压缩代码 | 2 | `MismatchedTokenException` 赋值被误识别；完整文件与官方 Yarn 3.2.3 发布文件逐字节一致 |
| Web3j 私钥 | 5 | 同一把私钥，重复出现在应用配置、README 和课程指导书；用户随后明确批准私有原样备份 |

上游核对：[Scaffold-ETH 历史配置](https://github.com/scaffold-eth/scaffold-eth-2/blob/19f0ea1/packages/nextjs/scaffold.config.ts)、[Yarn 官方文件](https://repo.yarnpkg.com/3.2.3/packages/yarnpkg-cli/bin/yarn.js)。未用私钥执行签名、交易或服务认证。

## Keycloak：复核后用户批准私有原样备份

仓库：`Infra-Keycloak-Migration`，本地 `/home/yuming/project_archive/Keycloak_migration`。先前只读复核时暂停上传；用户了解以下具体内容后批准原样私有备份，现已创建并验证 CNB 私有镜像。只上传被冻结 GitHub main 的可达历史，未修改本地配置或清洗历史。

| 内容 | 离线核查证据 | 结论 |
|---|---|---|
| 三把 TLS 私钥 | 均可由 OpenSSL 解析，并与同提交证书公钥匹配 | 实际密钥材料，非格式误报 |
| `keycloak.scutosc.cn`、`test-keycloak.scutosc.cn` 证书 | TrustAsia 颁发，有效期至 2026-01-04 | 证书已过期；没有据此认定私钥从未复用 |
| 历史 `certs/tls.key` | 匹配 Cloudflare Origin CA 证书，有效期至 2040-10-02，SAN 为测试站点 | 历史中仍存在长期证书对应私钥；未验证在线部署状态 |
| Rancher 凭据 | `rancher.apikeys` 及 `CLAUDE.md` 包含 API 凭据，文档有 Rancher 登录命令 | 实际部署用途；未尝试登录或验证有效性 |
| Keycloak 数据库备份 | 33 个用户记录、16 个不同 GitHub OAuth Token | 涉及多个用户身份及认证信息 |
| 数据库认证材料 | 15 份密码哈希及盐、10 份 OTP 密钥、8 个非空客户端 Secret；身份提供方配置含 `clientSecret` 项 | 实际认证材料；用户了解后批准私有原样备份 |

数据库统计基于提交 `bb62ae8af564`，与被冻结 GitHub main `7990419f15b4` 中的 SQL 文件逐字节相同。SQL 中还存在一条 WebAuthn 无密码凭据记录，本轮没有将其当成可导出的 passkey 私钥。

上述分析仅使用本地历史和 OpenSSL 离线解析，没有输出秘密原文、联系部署站点或尝试使用凭据。后续只按明确授权将原始历史备份到 CNB 私有镜像。

## 私有证据与后续边界

证据目录：`/home/yuming/.local/share/chezmoi/.git/recovery/cnb-approved-private-20261024-192053/`，目录 0700、文件 0600。包含用户放行范围、冻结源分支、每仓库对象检查、CNB refs 前后值、原配置和本地状态、执行结果与独立的新鲜读回验证。证据及脚本不部署为日常命令。

Keycloak 单独执行证据：`/home/yuming/.local/share/chezmoi/.git/recovery/cnb-approved-keycloak-20261024/`，同样为目录 0700、文件 0600；包含用户明确放行记录及新鲜读回验证。

用户另行要求跳过 vllm-omni、orca、CubeSandbox、DragonOS 的内容审查；这不构成本轮对这些仓库的上传授权，它们没有参与本轮上传。其他 LFS、缺失快照、浅克隆和命名空间冲突仍按首轮结果待处理。

本轮不删除远端资源、不自动回滚已批准的备份，不改 root 组织保护，不合入或推送 dotfiles 的本地 topic 提交。
