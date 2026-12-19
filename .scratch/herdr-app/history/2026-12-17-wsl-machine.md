# Windows Herdr 通过 wsl.exe 连接 Ubuntu

2026-12-17 在 Herdr Core 0.1.23 验证。保留 Windows Host 和 Machine 名称。Windows Core 在 `%LOCALAPPDATA%\herdr-core\default\machines.json` 保存机器注册。这个文件含本机运行状态，按仓库约定不随 chezmoi 部署。换机后单独注册。

SSH 入口缺少 WSL 启动环境。单用 `--via` 恢复了 Windows PATH，但 systemd 用户服务启动的终端仍缺代理和互操作变量。在连接前导入指定变量，使用 WSL 公共 socket，避免写入代理值或修改 Zsh。导入影响同一用户后续启动的服务，已运行的进程不会自动更新。若代理已关闭，需检查用户管理器是否仍留有旧值。

`--cd ~` 让 WSL 从 Linux 用户主目录启动。外层单引号保留字面量 `~`，由 WSL 解析。显式指定项目目录或恢复已有 pane 时仍可使用原工作目录。

## 在原生 Ubuntu 的 Zsh 中注册

先确认发行版名、Windows 用户目录、socket 和 hc 路径。切换已有连接前用 `hc server status` 确认 live 和 holder.terminals 都是 0，避免中断其他终端。新机首次注册跳过移除和停止两行。

```zsh
H=/mnt/c/Users/Yuming/AppData/Local/Programs/herdr-core/herdr-core.exe
via='wsl.exe -d Ubuntu --cd ~ -e sh -c "export WSL_INTEROP=/run/WSL/1_interop; systemctl --user import-environment WSL_INTEROP WSL_DISTRO_NAME WSLENV http_proxy https_proxy no_proxy HTTP_PROXY HTTPS_PROXY NO_PROXY >&2 || exit 1; exec sh -c \"$1\"" hc'
m=laptop-mechrevo-wsl
"$H" machine rm "$m"
hc server stop
"$H" machine add --via "$via" --name "$m"
"$H" machine ls
```

检查 connected 和 via=true。在新 pane 中运行以下命令，只检查变量是否存在。此次切换保留原 Machine ID，实测新 Zsh 子进程继承代理与 WSL 变量，Windows 命令返回 OK。未验证 agy 关机问题。

```zsh
test -S "$WSL_INTEROP" && test -n "$http_proxy" && test -n "$https_proxy" && (cd /mnt/c && cmd.exe /d /c echo OK)
```

## 回退到 SSH

确认空闲后使用上面的 H 和 m，保留原 SSH Host 别名。此次导入前这些变量在用户管理器中均不存在，其他机器应按原值恢复。

```zsh
"$H" machine rm "$m"
hc server stop
systemctl --user unset-environment WSL_INTEROP WSL_DISTRO_NAME WSLENV http_proxy https_proxy no_proxy HTTP_PROXY HTTPS_PROXY NO_PROXY
"$H" machine add "$m"
```
