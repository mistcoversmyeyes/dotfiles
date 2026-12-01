# GitHub 本地快照备份 CNB：执行结果

日期：2026-10-24。分支：`feat/dotfiles-cnb-backup`。仅限 Linux/WSL。

共检查 **58** 个 Git store：**41** 个完成快照备份与配置迁移，**1** 个 dotfiles 仅迁移配置，**8** 个疑似敏感暂停，**8** 个其他原因待处理。没有向 GitHub 推送。

> 后续更新：四项用户批准的私有备份与 Keycloak 复核见[补充记录](2026-10-24-cnb-private-backup-review.md)；三个 LFS 仓库的后续私有备份与独立恢复见[2026-10-25 结果](2026-10-25-cnb-lfs-backup-result.md)。下文保留首轮执行时的状态。

## 本轮实际结果

| 项目 | 结果 |
|---|---|
| 上传来源 | 58 项中冻结的 129 个匹配 GitHub fetch 远端分支快照；完成项上传/核对 87 个快照分支；未用本地分支替代 |
| dotfiles | 已有 CNB 备份保留；本轮只迁移 remote 和跟踪配置，未上传本地新增实现/文档提交 |
| 新建/可见性 | 新建 41 个，均核查为 Private；已存在的 Public 按用户补充批准保持 |
| 独立复核 | 42 项再次读取 CNB，分支 SHA、默认分支、标签映射、路由和本地状态全部通过 |
| 标签 | 没有上传任何标签；CNB 既有标签逐项比对不变 |
| 工作区保护 | 迁移前后逐 worktree 核对 status、index SHA256、本地分支 SHA；未 checkout/reset/改写历史 |
| 秘密扫描 | Gitleaks 8.30.1，官方校验和及固定默认规则；Git 历史 patch、完整 blob/commit，包含二进制文件的全部历史路径 |
| 扫描边界 | 只扫描选中快照的可达历史；不检查未上传本地分支/工作区；零命中仅表示固定规则未命中 |
| 独立审查 | 修复 replace 扫描绕过、二进制路径漏检和重跑旧结果误报；19 项真实 Git 测试通过 |

## 已完成仓库

表中的分支数是本轮选中并验证的 GitHub 快照数；dotfiles 的 7 个 CNB 既有分支独立保留。

| 仓库 | GitHub 来源 | CNB 目标 | 快照分支 | 配置/验证 |
|---|---|---|---:|---|
| dotfiles | `mistcoversmyeyes/dotfiles` | [dotfiles](https://cnb.cool/mistcoversmyeys/dotfiles) | 0 | 仅配置迁移，既有备份 SHA 已核对 |
| SCUT-SoftWareDevelopTrain-Main | `mistcoversmyeyes/SCUT-SoftWareDevelopTrain-Main` | [SCUT-SoftWareDevelopTrain-Main](https://cnb.cool/mistcoversmyeys/SCUT-SoftWareDevelopTrain-Main) | 9 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-BigData-Main | `mistcoversmyeyes/SCUT-BigData-Main` | [SCUT-BigData-Main](https://cnb.cool/mistcoversmyeys/SCUT-BigData-Main) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-BigData-Lab2 | `mistcoversmyeyes/SCUT-BigData-Lab2` | [SCUT-BigData-Lab2](https://cnb.cool/mistcoversmyeys/SCUT-BigData-Lab2) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-BigData-lab1 | `mistcoversmyeyes/SCUT-BigData-lab1` | [SCUT-BigData-lab1](https://cnb.cool/mistcoversmyeys/SCUT-BigData-lab1) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-BigData-Lab3 | `mistcoversmyeyes/SCUT-BigData-Lab3` | [SCUT-BigData-Lab3](https://cnb.cool/mistcoversmyeys/SCUT-BigData-Lab3) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-BigData-Lab4 | `mistcoversmyeyes/SCUT-BigData-Lab4` | [SCUT-BigData-Lab4](https://cnb.cool/mistcoversmyeys/SCUT-BigData-Lab4) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-BigData-Resource | `mistcoversmyeyes/SCUT-BigData-Resource` | [SCUT-BigData-Resource](https://cnb.cool/mistcoversmyeys/SCUT-BigData-Resource) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-CourseAssigns | `mistcoversmyeyes/SCUT-MicroserverAndContainer-CourseAssigns` | [SCUT-MicroserverAndContainer-CourseAssigns](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-CourseAssigns) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-Lab2 | `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab2` | [SCUT-MicroserverAndContainer-Lab2](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-Lab2) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-lab8 | `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab8` | [SCUT-MicroserverAndContainer-lab8](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-lab8) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-Lab5 | `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab5` | [SCUT-MicroserverAndContainer-Lab5](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-Lab5) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-Lab1 | `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab1` | [SCUT-MicroserverAndContainer-Lab1](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-Lab1) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-lab7 | `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab7` | [SCUT-MicroserverAndContainer-lab7](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-lab7) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-lab3 | `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab3` | [SCUT-MicroserverAndContainer-lab3](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-lab3) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-MicroserverAndContainer-Lab4 | `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab4` | [SCUT-MicroserverAndContainer-Lab4](https://cnb.cool/mistcoversmyeys/SCUT-MicroserverAndContainer-Lab4) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-SoftwareTest-CourseAssigns | `mistcoversmyeyes/SCUT-SoftwareTest-CourseAssigns` | [SCUT-SoftwareTest-CourseAssigns](https://cnb.cool/mistcoversmyeys/SCUT-SoftwareTest-CourseAssigns) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-SoftwareTest-lab2 | `mistcoversmyeyes/SCUT-SoftwareTest-lab2` | [SCUT-SoftwareTest-lab2](https://cnb.cool/mistcoversmyeys/SCUT-SoftwareTest-lab2) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-SoftwareTest-Resource | `mistcoversmyeyes/SCUT-SoftwareTest-Resource` | [SCUT-SoftwareTest-Resource](https://cnb.cool/mistcoversmyeys/SCUT-SoftwareTest-Resource) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-DataBase-Huadb | `mistcoversmyeyes/SCUT-DataBase-Huadb` | [SCUT-DataBase-Huadb](https://cnb.cool/mistcoversmyeys/SCUT-DataBase-Huadb) | 3 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-SoftwareArchitecture-Project | `mistcoversmyeyes/SCUT-SoftwareArchitecture-Project` | [SCUT-SoftwareArchitecture-Project](https://cnb.cool/mistcoversmyeys/SCUT-SoftwareArchitecture-Project) | 3 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-DataBase | `mistcoversmyeyes/SCUT-DataBase` | [SCUT-DataBase](https://cnb.cool/mistcoversmyeys/SCUT-DataBase) | 3 | origin→CNB；SHA/零标签/本地状态通过 |
| SCUT-ML-Lab7 | `mistcoversmyeyes/SCUT-ML-Lab7` | [SCUT-ML-Lab7](https://cnb.cool/mistcoversmyeys/SCUT-ML-Lab7) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| ANTLR-Based-Rust-Web-Editor | `mistcoversmyeyes/ANTLR-Based-Rust-Web-Editor` | [ANTLR-Based-Rust-Web-Editor](https://cnb.cool/mistcoversmyeys/ANTLR-Based-Rust-Web-Editor) | 5 | origin→CNB；SHA/零标签/本地状态通过 |
| LeetCode-SolutionAndExplain | `mistcoversmyeyes/LeetCode-SolutionAndExplain` | [LeetCode-SolutionAndExplain](https://cnb.cool/mistcoversmyeys/LeetCode-SolutionAndExplain) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| MySkills | `mistcoversmyeyes/MySkills` | [MySkills](https://cnb.cool/mistcoversmyeys/MySkills) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| project_archive | `mistcoversmyeyes/project_archive` | [project_archive](https://cnb.cool/mistcoversmyeys/project_archive) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| osc-guide-ym | `mistcoversmyeyes/osc-guide-ym` | [osc-guide-ym](https://cnb.cool/mistcoversmyeys/osc-guide-ym) | 2 | origin→CNB；SHA/零标签/本地状态通过 |
| SelfHost-BaiduNetdisk-Deploy | `mistcoversmyeyes/SelfHost-BaiduNetdisk-Deploy` | [SelfHost-BaiduNetdisk-Deploy](https://cnb.cool/mistcoversmyeys/SelfHost-BaiduNetdisk-Deploy) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| 2025s-rcore-mistcoversmyeyes | `LearningOS/2025s-rcore-mistcoversmyeyes` | [2025s-rcore-mistcoversmyeyes](https://cnb.cool/mistcoversmyeys/2025s-rcore-mistcoversmyeyes) | 10 | origin→CNB；SHA/零标签/本地状态通过 |
| 2025s-rustling-mistcoversmyeyes | `LearningOS/2025s-rustling-mistcoversmyeyes` | [2025s-rustling-mistcoversmyeyes](https://cnb.cool/mistcoversmyeys/2025s-rustling-mistcoversmyeyes) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| isicp | `mistcoversmyeyes/isicp` | [isicp](https://cnb.cool/mistcoversmyeys/isicp) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| CMU15-445-Homework | `mistcoversmyeyes/CMU15-445-Homework` | [CMU15-445-Homework](https://cnb.cool/mistcoversmyeys/CMU15-445-Homework) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| MIT6.5840 | `mistcoversmyeyes/MIT6.5840` | [MIT6.5840](https://cnb.cool/mistcoversmyeys/MIT6.5840) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| CMU15-445-Lab | `mistcoversmyeyes/CMU15-445-Lab` | [CMU15-445-Lab](https://cnb.cool/mistcoversmyeys/CMU15-445-Lab) | 9 | origin→CNB；SHA/零标签/本地状态通过 |
| CS229 | `mistcoversmyeyes/CS229` | [CS229](https://cnb.cool/mistcoversmyeys/CS229) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| CS149-Assignment2-Solution | `mistcoversmyeyes/CS149-Assignment2-Solution` | [CS149-Assignment2-Solution](https://cnb.cool/mistcoversmyeys/CS149-Assignment2-Solution) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| ProjectOnGoing | `mistcoversmyeyes/ProjectOnGoing` | [ProjectOnGoing](https://cnb.cool/mistcoversmyeys/ProjectOnGoing) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| DragonOS-AgentSupport-MCPRewrite | `mistcoversmyeyes/DragonOS-AgentSupport-MCPRewrite` | [DragonOS-AgentSupport-MCPRewrite](https://cnb.cool/mistcoversmyeys/DragonOS-AgentSupport-MCPRewrite) | 2 | origin→CNB；SHA/零标签/本地状态通过 |
| MyResume | `mistcoversmyeyes/MyResume` | [MyResume](https://cnb.cool/mistcoversmyeys/MyResume) | 1 | origin→CNB；SHA/零标签/本地状态通过 |
| DADK | `mistcoversmyeyes/DADK` | [DADK](https://cnb.cool/mistcoversmyeys/DADK) | 9 | origin→CNB；SHA/零标签/本地状态通过 |
| Personal-Miwu-Blog | `mistcoversmyeyes/Personal-Miwu-Blog` | [Personal-Miwu-Blog](https://cnb.cool/mistcoversmyeys/Personal-Miwu-Blog) | 2 | origin→CNB；SHA/零标签/本地状态通过 |

## 疑似敏感仓库：整仓暂停

这些项未新建备份仓库、未上传本轮快照、未修改 remote。已有的 CNB 同名仓库保持原状。规则可能命中测试样本；未验证有效性，也未自动清洗或放行。命中数为历史扫描记录，可能跨提交重复，不等于独立秘密数量。

| 仓库 | 规则与命中数 | 历史定位示例（最多三处） |
|---|---|---|
| DragonOS | jwt × 1 | `user/apps/mineru-mcp-dragonos/.mineru.env:2` @ `39b0ec35df5b` |
| SCUT-BlockChain-Project | generic-api-key × 15 | `spring-boot-web3j/README.md:110` @ `9810d2d0443b`<br>`spring-boot-web3j/src/main/resources/application.properties:6` @ `9810d2d0443b`<br>`my-first-dapp/packages/nextjs/utils/scaffold-eth/networks.ts:60` @ `b9eb1959c2a1` |
| Infra-Keycloak-Migration | private-key × 3, generic-api-key × 4, github-oauth × 16 | `certs/keycloak.scutosc.cn.key:1` @ `a10e09b8b3b5`<br>`certs/test-keycloak.scutosc.cn.key:1` @ `a64753f5a3b2`<br>`certs/tls.key:1` @ `bb62ae8af564` |
| SelfStudy-VirtualBox-Src | private-key × 16242, generic-api-key × 98024, pkcs12-file × 4, vault-service-token × 96 | `src/libs/openssl-3.4.4/test/testec-sm2.pem:1` @ `13ae72d898d4`<br>`src/libs/openssl-3.4.4/test/pemtest.c:130` @ `8e50cbdb0b98`<br>`src/libs/openssl-3.4.4/test/recipes/30-test_evp_data/evpkdf_krb5.txt:136` @ `8e50cbdb0b98` |
| Personal-OpenClaw-Config | generic-api-key × 40, curl-auth-header × 1, private-key × 1 | `.openclaw/agents/executor/agent/models.json:48` @ `38d366478ba6`<br>`.openclaw/agents/coursework/agent/models.json:46` @ `38d366478ba6`<br>`.openclaw/agents/research2/agent/models.json:48` @ `38d366478ba6` |
| CubeSandbox | generic-api-key × 1 | `Cubelet/pkg/redisconf/redis_test.go:38` @ `37cb5c6f0677` |
| orca | generic-api-key × 24, private-key × 2, jwt × 1, bitbucket-client-id × 1 | `config/patches/@xterm__addon-webgl@0.20.0-beta.286.patch:9` @ `7c0b84f2b630`<br>`tests/e2e/helpers/local-https-test-certificate.ts:3` @ `6e91ca6c0e75`<br>`config/patches/@xterm__xterm@6.1.0-beta.287.patch:6` @ `360b2423ea23` |
| vllm-omni | generic-api-key × 4 | `docs/contributing/model/adding_tts_model.md:93` @ `411fe05bd47d`<br>`vllm_omni/diffusion/models/ltx2/pipeline_ltx2.py:23` @ `83fe7d005b9d`<br>`vllm_omni/diffusion/models/flux2_klein/pipeline_flux2_klein.py:34` @ `a7f99260136d` |

## 其他待处理仓库

| 仓库 | 原因 | 下一步 |
|---|---|---|
| scut-bigdata-assgin1 | 检测到 LFS 指针，内容完整性未验证 | 单独验证 LFS 内容和目标支持后再上传 |
| SCUT-MicroserverAndContainer-Resource | 无匹配 GitHub 远端快照 | 恢复可信快照后再备份；不用本地分支替代 |
| SCUT-ML | 检测到 LFS 指针，内容完整性未验证 | 单独验证 LFS 内容和目标支持后再上传 |
| harness-forge | 浅克隆/partial 历史不完整 | 补齐历史和对象后复检 |
| SICP-Lisp-ZhCN | 无匹配 GitHub 远端快照 | 恢复可信快照后再备份；不用本地分支替代 |
| CS149-Assignment1-Solution | 检测到 LFS 指针，内容完整性未验证 | 单独验证 LFS 内容和目标支持后再上传 |
| CMU15-445Lab | 无匹配 GitHub 远端快照 | 恢复可信快照后再备份；不用本地分支替代 |
| deb-downloader | 检查未通过：`destination_is_not_expected_cnb_repo` | 既有 cnb 位于 dragonos_yuming 命名空间；由用户决定是否改为统一个人组织，不覆盖原配置 |

## 配置差异与维护

| 层级 | 本轮变化 |
|---|---|
| 全局受管配置 | `dot_gitconfig` include `~/.config/git/url-aliases.gitconfig`；新增对应受管文件 |
| 固定平台别名 | `github:` → `git@github.com:`；`cnb:` → `https://cnb.cool/` |
| 当前工作别名 | `work:mistcoversmyeyes/` 和 `work:LearningOS/` → `https://cnb.cool/mistcoversmyeys/` |
| 成功项 remote | `origin=work:<原 owner>/<repo>.git`、`github=github:<原 owner>/<repo>.git`、`cnb=cnb:mistcoversmyeys/<repo>.git` |
| origin 推送 | 单一 url，不设置 pushurl；目前只推 CNB。未来双推需另行配置两个 pushurl，本轮未启用 |
| 分支跟踪 | 原个人 GitHub/CNB 工作分支改为跟踪 origin，保留 merge 分支名；原其他上游来源及跟踪关系按需迁名保留 |
| 仓库级推送 | `push.default=current`；关闭 followTags 和递归 submodule push；清理允许迁移的本地 pushDefault/pushRemote；既有 both 兼容入口保留 |
| 维护脚本 | 一次性 `scripts/` 和本次专用测试加入 .chezmoiignore，不部署为 HOME 命令 |
| submodule | 不改 .gitmodules 和 clone URL；只有自身入选且通过检查的子仓库才独立处理 |

全局配置已选择性部署到 HOME；受管源更改仍在本 feature worktree。合入前，默认 chezmoi source 的其他分支仍是旧 Git 配置；不要用其覆盖本轮 include。未自动合入任何分支。

## 回滚与证据

| 事项 | 位置/操作 |
|---|---|
| 私有证据根 | `/home/yuming/.local/share/chezmoi/.git/recovery/cnb-batch-20261024`；目录 0700、报告/配置备份 0600，不提交秘密或原始配置 |
| 全局原配置 | `global-config-before/manifest.json`、`global-config-before/gitconfig`；manifest 记录原存在性和模式 |
| 每仓库原配置 | `repos/<common-dir SHA256 前16位>/config.before`；`config.after` 为本轮后配置；用两者对比，只恢复本轮改动，保留后续用户修改 |
| 引用和 worktree 证据 | 同目录 `selected-source.json`、`cnb-refs.before/after.json`、`local-state.before/after.json`；批次 `frozen-sources.json`、`results.json`、`live-verification.json` |
| remote 迁移回滚 | 按 before/after 对照，将本轮 github 迁名还原为原 source 名，将 upstream/codeup 还原其原 origin；先为 origin/work 别名恢复真实 URL 或原配置，再撤销全局 alias include。只还原配置/跟踪引用，不改本地分支提交 |
| 平台切换 | 若改回 GitHub，整体移除当前 CNB work: 映射，再加 `work:` → `git@github.com:`；不要只追加短规则，否则被原长前缀覆盖 |
| 不自动回滚的内容 | 不删除已创建 CNB 仓库/分支，不强推，不清理 reflog/unreachable 对象，不改历史，不触碰未完成项 |

## 贡献日历：已观察结果与限制

批次结束后，官方 [用户日历 API](https://api.cnb.cool/users/mistcoversmyeyes/calendar) 显示 2026-10-24 的 `commit_count=186`；[当日活动 API](https://api.cnb.cool/users/mistcoversmyeyes/activities?date=20261024) 显示 `commit_count=186`。这是 CNB 实际返回的数据。

2023/2024 年份日历查询为空；2025 年仍只有已有少量活动日期。本轮没有取得全量备份前的日历基线，不能把现存旧日期归因于这次上传，也不能宣称 GitHub 原有绿色砖块已经恢复。当前观察到的是上传期间当日贡献增加，旧提交按原日期回填未验收。

邮箱绑定查询 `GET /user/emails` 返回 403。没有修改账号权限、邮箱、提交作者或日期；绑定情况需用户在 CNB 设置中确认。未伪造空提交或公开私有仓库刷贡献。官方 API 结构核对来源：[CNB OpenAPI](https://api.cnb.cool/swagger.json)。

## 剩余事项

疑似敏感内容人工分类、缺失快照、浅克隆、LFS 和命名空间冲突均保持待处理；LFS 项还包含活动 pre-push hook，后续需一起审查。未把暂停项算作备份完成。用户另行决定 GitHub 恢复后的平台模式和 feature 合入。
