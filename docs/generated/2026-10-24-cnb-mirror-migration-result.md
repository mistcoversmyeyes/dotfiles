# CNB GitHub 镜像层级迁移结果

日期：2026-10-24。分支：`feat/github-hot-backup-config`。Linux／WSL。

用户批准迁移的 **42 个既有 CNB 仓库全部完成**：40 个个人来源、2 个 LearningOS。保留原仓库 ID、94 个分支及默认分支；迁移前后标签均为 0。41 个 Private、1 个 Public（dotfiles），可见性与 Owner 权限不变。

本次只使用 CNB CLI 转移既有仓库并修改本地 Git 地址，**没有执行 Git push**，没有上传本地领先提交、标签或新的历史。首次备份的扫描与上传结果仍以[原报告](2026-10-24-github-cnb-batch-result.md)为准。

## 已完成清单

各项新路径均为 `mistcoversmyeys/github.com/<原 owner>/<repo>`。分支数取自本次迁移前重新读取的 CNB，而非首次备份时的旧快照。

| GitHub 来源 | CNB 新位置 | 分支数 | 可见性 | 验证 |
|---|---|---:|---|---|
| `mistcoversmyeyes/dotfiles` | [dotfiles](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/dotfiles) | 7 | Public | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-SoftWareDevelopTrain-Main` | [SCUT-SoftWareDevelopTrain-Main](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-SoftWareDevelopTrain-Main) | 9 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-BigData-Main` | [SCUT-BigData-Main](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-BigData-Main) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-BigData-Lab2` | [SCUT-BigData-Lab2](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-BigData-Lab2) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-BigData-lab1` | [SCUT-BigData-lab1](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-BigData-lab1) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-BigData-Lab3` | [SCUT-BigData-Lab3](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-BigData-Lab3) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-BigData-Lab4` | [SCUT-BigData-Lab4](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-BigData-Lab4) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-CourseAssigns` | [SCUT-MicroserverAndContainer-CourseAssigns](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-CourseAssigns) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab2` | [SCUT-MicroserverAndContainer-Lab2](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab2) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab8` | [SCUT-MicroserverAndContainer-lab8](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-lab8) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab5` | [SCUT-MicroserverAndContainer-Lab5](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab5) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab1` | [SCUT-MicroserverAndContainer-Lab1](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab1) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab7` | [SCUT-MicroserverAndContainer-lab7](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-lab7) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab3` | [SCUT-MicroserverAndContainer-lab3](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-lab3) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab4` | [SCUT-MicroserverAndContainer-Lab4](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab4) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-SoftwareTest-CourseAssigns` | [SCUT-SoftwareTest-CourseAssigns](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-SoftwareTest-CourseAssigns) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-SoftwareTest-lab2` | [SCUT-SoftwareTest-lab2](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-SoftwareTest-lab2) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-DataBase-Huadb` | [SCUT-DataBase-Huadb](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-DataBase-Huadb) | 3 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-SoftwareArchitecture-Project` | [SCUT-SoftwareArchitecture-Project](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-SoftwareArchitecture-Project) | 3 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-DataBase` | [SCUT-DataBase](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-DataBase) | 3 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-ML-Lab7` | [SCUT-ML-Lab7](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-ML-Lab7) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/ANTLR-Based-Rust-Web-Editor` | [ANTLR-Based-Rust-Web-Editor](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/ANTLR-Based-Rust-Web-Editor) | 5 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/LeetCode-SolutionAndExplain` | [LeetCode-SolutionAndExplain](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/LeetCode-SolutionAndExplain) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/MySkills` | [MySkills](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/MySkills) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/project_archive` | [project_archive](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/project_archive) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/osc-guide-ym` | [osc-guide-ym](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/osc-guide-ym) | 2 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SelfHost-BaiduNetdisk-Deploy` | [SelfHost-BaiduNetdisk-Deploy](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SelfHost-BaiduNetdisk-Deploy) | 1 | Private | ID／引用／本地状态通过 |
| `LearningOS/2025s-rcore-mistcoversmyeyes` | [2025s-rcore-mistcoversmyeyes](https://cnb.cool/mistcoversmyeys/github.com/LearningOS/2025s-rcore-mistcoversmyeyes) | 10 | Private | ID／引用／本地状态通过 |
| `LearningOS/2025s-rustling-mistcoversmyeyes` | [2025s-rustling-mistcoversmyeyes](https://cnb.cool/mistcoversmyeys/github.com/LearningOS/2025s-rustling-mistcoversmyeyes) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/isicp` | [isicp](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/isicp) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/CMU15-445-Homework` | [CMU15-445-Homework](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/CMU15-445-Homework) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/MIT6.5840` | [MIT6.5840](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/MIT6.5840) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/CMU15-445-Lab` | [CMU15-445-Lab](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/CMU15-445-Lab) | 9 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/CS229` | [CS229](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/CS229) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/CS149-Assignment2-Solution` | [CS149-Assignment2-Solution](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/CS149-Assignment2-Solution) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/ProjectOnGoing` | [ProjectOnGoing](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/ProjectOnGoing) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/DragonOS-AgentSupport-MCPRewrite` | [DragonOS-AgentSupport-MCPRewrite](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/DragonOS-AgentSupport-MCPRewrite) | 2 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/MyResume` | [MyResume](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/MyResume) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/DADK` | [DADK](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/DADK) | 9 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/Personal-Miwu-Blog` | [Personal-Miwu-Blog](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/Personal-Miwu-Blog) | 2 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-BigData-Resource` | [SCUT-BigData-Resource](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-BigData-Resource) | 1 | Private | ID／引用／本地状态通过 |
| `mistcoversmyeyes/SCUT-SoftwareTest-Resource` | [SCUT-SoftwareTest-Resource](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/SCUT-SoftwareTest-Resource) | 1 | Private | ID／引用／本地状态通过 |

## 实际配置变化

| 配置 | 最终状态 |
|---|---|
| 固定 github: | `git@github.com:` |
| 固定 cnb: | `https://cnb.cool/`，供 CNB 原生项目及任意完整路径使用 |
| 固定 cnb-mirror: | `https://cnb.cool/mistcoversmyeys/github.com/` |
| 当前 work: | 同一镜像基址；原 owner 特例规则已删除 |
| 42 项 origin | 保留 `work:<owner>/<repo>.git`；有效 fetch/push 均指向各自 CNB 新地址 |
| 42 项 cnb | `cnb-mirror:<owner>/<repo>.git` |
| 其他已有旧 CNB 地址 | 精确替换为对应镜像别名；GitHub URL 与其他来源不变 |
| 既有推送组合 | pushurl 数量及顺序不变，不启用新的双推；dotfiles 已有 both 的 CNB 地址更新，GitHub 地址保留 |
| 分支跟踪与其他配置 | 前后键值核对一致，只替换对应 remote 的 CNB 地址 |
| 迁移临时规则 | 42 项仓库本地精确 work: 重写全部撤销，最终只由受管全局规则负责平台切换 |

全局源文件 `dot_config/git/url-aliases.gitconfig` 已选择性 apply 至 `~/.config/git/url-aliases.gitconfig`，两者字节一致。`~/.gitconfig` 的 include 沿用首次批次，不全量 apply HOME。中间只添加固定镜像别名，保留旧 owner 规则；逐仓转移验证后使用临时精确规则，使尚未迁移项仍可用。

源更改保留在本 topic worktree，未合入默认 chezmoi source。合入前，不要从仍含旧 Git 配置的默认 source 分支 apply 覆盖这些目标。

## 验证与证据边界

| 检查 | 结果 |
|---|---|
| 每仓库身份、权限、可见性 | 42/42 与迁移前一致，只有 path 改变 |
| heads／tags／默认 HEAD | 42/42 完整引用映射一致，包含 HEAD 的符号目标；94 分支，0 标签 |
| 工作区保护 | 42 个 Git store，共 54 个有效 worktree；迁移前后 status、index SHA256、本地分支 SHA 全部一致 |
| 配置保护 | config.before/config.after 键值逐项比较：只有对应 remote 的 CNB 地址改变，保留注释和其他用户配置 |
| 地址解析 | 24 项离线 Git 检查通过，包含四个前缀、两种 owner、CNB/GitHub 两种工作模式及 raw URL |
| 临时迁移辅助验证 | 11 项临时 Git／文件系统检查通过，覆盖并发修改／锁、中文路径、空值设置、默认分支与目标组织参数 |
| 原工具基线 | 19 项首次备份工具测试通过；本次未调用该工具上传或重新扫描历史 |
| 真实网络操作 | CNB API／CLI 管理操作和显式 CNB URL 的 ls-remote；没有 GitHub 网络推送 |

上述本地状态比较在本次收尾文档与报告提交前完成；本 topic 后续的配置／文档提交是已授权的交付产物，不被描述成未发生。本次不验证跨平台提交历史是否持续同步，也不验证绿色砖块回填。

## 组织保护与试迁发现

首次试迁 `osc-guide-ym` 被 HTTP 412 拦截，原因为根组织 `group_protection=1` 禁止通过 Open API 转移。用户明确授权临时关闭并在迁移后立即恢复；CLI 写入前后核查其他根组织设置保持一致，保护已恢复为 **1**，完整根设置与原快照一致。

CNB 转移接口的 `target` 实际要求目标组织路径，而非新仓库完整路径；完整仓库路径作为 target 会返回 HTTP 400 “Target group does not exist”。按已存在的目标组织修正参数后，试点身份、引用与本地路由全部通过，随后迁移其余 41 项。失败请求没有转移或新建仓库。

chezmoi 对本任务写入的过渡别名触发交互保护；严格比对目标仍与已保存的过渡版本一致后，仅对该文件使用 `--force apply`，未覆盖其他目标。

## DragonOS：用户手动转移

用户另行手动将 DragonOS 调整至 [mistcoversmyeys/github.com/mistcoversmyeyes/DragonOS](https://cnb.cool/mistcoversmyeys/github.com/mistcoversmyeyes/DragonOS)，已读取确认正确 path、原仓库 ID `2000518255525310464`、Public、Owner。它不计入上述自动迁移 42 项。

其本地 origin 仍为 `git@github.com:mistcoversmyeyes/DragonOS.git`，本批没有修改其本地配置。原敏感扫描暂停项未解除，也没有上传本地历史；位置迁移不代表首次备份的待处理历史已完成。其余暂停仓库未转移。

## 回滚与维护

私有证据：Git common directory 下 `recovery/cnb-mirror-migration-20261024/`；目录 0700、文件 0600。只读报告不含凭据。

| 证据／事项 | 位置或处理方式 |
|---|---|
| 本次真实基线 | manifest.json；每仓库 before.json，包含本轮读取的 CNB ID、路径、引用和本地状态 |
| 配置备份 | repos/<common-dir SHA256 前16位>/config.before、config.transition、config.after |
| 全局配置 | global-aliases.before／transition／after；meta.json 保留原模式 |
| CNB 与最终核验 | server.after.json、results.json、final-verification.json、root-settings.before/disabled/restored.json |
| 临时执行材料 | cnb_mirror.py、cnb_migrate_guarded.py、test_cnb_mirror.py、cnb_alias_check.py 只留在私有证据，不安装为日常命令 |
| 主平台切换 | 将唯一 `insteadOf = work:` 从镜像组移到 GitHub 组并选择性 apply；其他三个固定前缀不动 |
| 配置回滚 | 按 before/after 定向恢复本轮键值，保留后续编辑；须与仓库实际位置配套，不可只恢复旧别名而将仓库遗留在新位置 |
| 仓库位置回滚 | 必须重新核查路径冲突、权限和组织保护，再按明确授权执行反向转移；不删仓、不重新推送历史 |

首次备份的 16 个上传暂停项仍待分别处理；其中 DragonOS 的位置已由用户修正，上传／本地配置状态按上文单列。没有自动清理历史、放行疑似秘密、处理 LFS 或恢复缺失快照。
