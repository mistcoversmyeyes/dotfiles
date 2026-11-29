# GitHub 来源仓库的三个 remote 统一结果

日期：2026-10-24。分支：`feat/github-hot-backup-config`。

## 用户确认的范围

先处理 46 个已验证 CNB 镜像的仓库，剩余 12 个未完成备份的仓库暂不切换。用户进一步要求只纳入原先存在 origin 且来源为 GitHub 的仓库；依据首次迁移前 config 备份核对，不按已改写后的 work: URL 猜测原来源。dotfiles 虽在首次批次的原配置中没有 origin，但由用户截图明确指定为本轮范例，单独纳入。

实际统一 45 个 Git store：44 个原 GitHub-origin 仓库和用户明确指定的 dotfiles；覆盖 57 个有效 worktree。

`mistcoversmyeyes/DragonOS-AgentSupport-MCPRewrite` 的原 origin 为 `git@codeup.aliyun.com:dragonos/mcp.git`，本轮跳过、保持当前配置，没有撤销此前批次对它的改动。其他上游和平台入口不删除。

## 最终结构

```gitconfig
[remote "origin"]
    url = work:mistcoversmyeyes/dotfiles.git
    fetch = +refs/heads/*:refs/remotes/origin/*
[remote "github"]
    url = github:mistcoversmyeyes/dotfiles.git
    fetch = +refs/heads/*:refs/remotes/github/*
[remote "cnb-mirror"]
    url = cnb-mirror:mistcoversmyeyes/dotfiles.git
    fetch = +refs/heads/*:refs/remotes/cnb-mirror/*
```

每个仓库保留自己的 owner/repo，不把 LearningOS 路径改成个人 owner。remote 名称、fetch refspec 及缓存引用使用同名命名空间。当前 origin 和 cnb-mirror 都解析到 CNB，但 origin 以后随全局 work: 切换；github 和 cnb-mirror 始终固定各自平台。

## 本轮差异

| 场景 | 仓库数 | 改动 |
|---|---:|---|
| 原有 cnb remote | 40 | 用原生 git remote rename 改为 cnb-mirror，同步迁移缓存引用、符号 HEAD、fetch refspec 及相关 remote 跟踪设置 |
| dotfiles 手工改名未完成 | 1 | 修正仍指向 refs/remotes/cnb/* 的 refspec，并由原生 Git 完成实际引用命名空间迁移 |
| 新近批准的四个私有备份 | 4 | 原 GitHub origin 改为 github；新增 origin/work 和 cnb-mirror；用已核实 CNB 分支 SHA 建立缓存引用，工作分支继续跟踪 origin |

保留 upstream、publish、codeup 等无关 remote。VirtualBox 的 GitHub CLI `gh-resolved` 元数据随原入口保留在 github remote 上。没有恢复用户已移除的 dotfiles both remote，没有新增 pushurl 或双推行为。

本轮不进行 Git fetch/push，不改全局别名、凭据、.gitmodules、工作文件、索引或本地分支提交。云端只做读取，仓库 ID、可见性、分支和标签与本轮前一致。

## 验证

| 检查 | 结果 |
|---|---|
| 原生 Git 隔离用例 | 普通改名、手工改名修复、新入口建立、已规范配置重复执行，四类全部通过 |
| 真实仓库配置 | 45 项通过，除约定的 remote/跟踪设置变更外，其余配置值及多值顺序保持 |
| 引用迁移 | 保留分支 SHA 和符号 HEAD 指向；cnb 命名空间迁为 cnb-mirror；新增缓存只使用已核实 CNB SHA |
| worktree 验证 | 57 项的文件状态、index SHA256、本地分支 SHA 在配置操作前后相同 |
| 独立新鲜读回 | 再次检查 45 项的配置、引用、本地状态及 CNB 身份/可见性/refs，全部通过 |
| 全局别名 | 受管源与已部署目标逐字节一致；本轮没有更改 |

上述工作区与分支保持检查在本轮文档更新前完成；随后仅在 dotfiles 当前 topic 分支提交本轮规格和结果记录。

首轮只读预审曾因 VirtualBox 的 gh-resolved 元数据停止，尚未改动仓库；补充真实 Git 失败用例后，最小放宽此单项元数据并验证随 github remote 保留，再重新预审和执行。

## 逐仓结果

| 来源 | 处理 | worktree 数 | 结果 |
|---|---|---:|---|
| `mistcoversmyeyes/dotfiles` | 手工改名修复 | 4 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-SoftWareDevelopTrain-Main` | cnb 改名 | 10 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-BigData-Main` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-BigData-Lab2` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-BigData-lab1` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-BigData-Lab3` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-BigData-Lab4` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-BigData-Resource` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-CourseAssigns` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab2` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab8` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab5` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab1` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab7` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-lab3` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-MicroserverAndContainer-Lab4` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-SoftwareTest-CourseAssigns` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-SoftwareTest-lab2` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-SoftwareTest-Resource` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-DataBase-Huadb` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-BlockChain-Project` | 补齐三个入口 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-SoftwareArchitecture-Project` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-DataBase` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SCUT-ML-Lab7` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/ANTLR-Based-Rust-Web-Editor` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/LeetCode-SolutionAndExplain` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/MySkills` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/project_archive` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/Infra-Keycloak-Migration` | 补齐三个入口 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/osc-guide-ym` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SelfStudy-VirtualBox-Src` | 补齐三个入口 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/SelfHost-BaiduNetdisk-Deploy` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `LearningOS/2025s-rcore-mistcoversmyeyes` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `LearningOS/2025s-rustling-mistcoversmyeyes` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/isicp` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/CMU15-445-Homework` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/MIT6.5840` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/CMU15-445-Lab` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/CS229` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/CS149-Assignment2-Solution` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/ProjectOnGoing` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/Personal-OpenClaw-Config` | 补齐三个入口 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/MyResume` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/DADK` | cnb 改名 | 1 | 配置、引用和路径通过 |
| `mistcoversmyeyes/Personal-Miwu-Blog` | cnb 改名 | 1 | 配置、引用和路径通过 |

## 证据与回滚

私有证据目录：`/home/yuming/.local/share/chezmoi/.git/recovery/cnb-remote-standardization-20261024/`，目录 0700、文件 0600。包含范围确认、原始来源筛选、完整预审、本次 config/缓存引用前后备份、逐仓结果和 fresh-verification.json。一次性执行器只存放于私有证据，不安装为日常命令。

如需回滚，先比较当前配置与 config.after、缓存引用与 refs.after.json；只有仍匹配本轮结果时，按 before/after 对照还原本轮 remote 名称、refspec、跟踪设置和缓存命名空间，保留后续用户修改。不删除 CNB 仓库、不推送、不中断用户 worktree。

历史 [42 项命名空间迁移](2026-10-24-cnb-mirror-migration-result.md)和[四项私有备份](2026-10-24-cnb-private-backup-review.md)保持原时点记录；旧一次性备份工具不能替代本轮规范，后续处理剩余仓库时按当前 spec 纳入来源条件与 remote 命名。本轮不处理上传暂停项，不自动合入或推送 dotfiles topic。
