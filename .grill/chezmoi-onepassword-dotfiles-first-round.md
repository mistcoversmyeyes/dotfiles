# Grill: chezmoi + 1Password dotfiles first round
Date: 2026-05-05

## Intent
Build a conservative first round of dotfile management with chezmoi and 1Password. The target is new-machine reproducibility for CLI/development workflow, not a full mirror of this machine's GUI state or application profiles.

Acceptance target: after signing in to 1Password, `chezmoi init && chezmoi apply` should restore shell, git, Neovim, common CLI configuration, and user systemd unit files. It does not need to reproduce browser profiles, desktop appearance, GUI app state, or window/session state.

## Constraints
- Secrets are managed through 1Password as the source of truth.
- Template placeholders are rendered at `chezmoi apply` time.
- Missing 1Password items or fields should fail fast.
- First round should be conservative; omitting a candidate is preferable to accidentally managing secrets, cache, or local state.
- `.agents` is managed by a separate repository and is out of scope here.
- Neovim plugin installation should happen on first `nvim` launch through the existing LazyVim bootstrap, not during `chezmoi apply`.
- User systemd unit files are managed as files only in this round; enable/start behavior is not automated.

## Key decisions
- Decision: Optimize for new-machine reproducibility rather than full local backup. Reason: stable text configuration is portable and auditable; local app state is noisy and often sensitive. Alternative considered: mirror all local dotfiles and application state.
- Decision: Use 1Password-backed chezmoi templates for secrets. Reason: current repo already uses `onepasswordRead`, and apply-time rendering gives consistent local configuration. Alternative considered: never write secrets to disk and inject them only at command runtime.
- Decision: Fail fast on missing secrets. Reason: empty or partial configs would break later in less obvious ways. Alternative considered: render empty/default values for missing secrets.
- Decision: Include Neovim config but exclude runtime state. Reason: the existing config bootstraps `lazy.nvim` and LazyVim on first launch. Alternative considered: make `chezmoi apply` install plugins headlessly.
- Decision: Include `lazy-lock.json`. Reason: plugin versions become more reproducible. Alternative considered: leave plugins floating to upstream latest.
- Decision: Treat `.agents` as out of scope. Reason: it already has a dedicated repository. Alternative considered: fold `.agents` into this chezmoi repository.
- Decision: Manage systemd user unit files without auto-enabling or auto-starting them. Reason: current units include WSL/GUI-session assumptions such as `DISPLAY`, `WAYLAND_DISPLAY`, and DPI scale. Alternative considered: automate service enablement during apply.
- Decision: Move the OpenRouter API key from local `opencode.json` into `op://Dev/openrouter/api_key`. Reason: the local config contained a detected API key and should be rendered from 1Password. Alternative considered: bypass chezmoi's secret warning and commit the local file directly.
- Decision: Render secret-bearing shell and app configs as private files. Reason: `env.zsh` and `opencode.json` contain rendered secrets after apply. Alternative considered: keep default file modes.
- Decision: Replace `dot_oh-my-zsh/custom/config/env.zsh.tmpl` with `dot_oh-my-zsh/custom/config/private_env.zsh.tmpl`. Reason: both render the same target `~/.oh-my-zsh/custom/config/env.zsh`, but the `private_` source attribute makes the rendered secret-bearing file mode `0600`.
- Decision: Include `~/.ssh/config`, `~/.cargo/config.toml`, and `~/.config/1Password/ssh/agent.toml`. Reason: they are stable CLI/dev workflow configuration and do not include private keys, known hosts, or 1Password databases. Alternative considered: defer all SSH and Cargo configuration to a second round.
- Decision: Do not expand `.codex` in this repository in this round. Reason: `.codex` commonly mixes stable configuration with tool runtime state, plugin caches, and local session data. Future inclusion should be by explicit file whitelist only.
- Decision: Do not broadly include GUI app preferences in the second round. Reason: GUI apps often store profiles, caches, databases, and machine/session state. Only stable, text-based, user-auditable GUI configuration should be included by explicit whitelist.
- Decision: Keep `.setting.wt.json` as a repo-local Windows Terminal configuration snapshot for cross-device reference/sync. Reason: it is intentionally borrowed repository storage and is not part of the chezmoi apply target surface.
- Decision: Keep the vendored `gdb-dashboard` implementation inline in `.gdbinit`. Reason: it is a self-contained text configuration that restores a known comfortable debugger workflow without adding network or bootstrap dependencies.

## Surfaced assumptions
- The first-round target environment is Linux, currently Ubuntu on WSL2, with a GUI/session setup compatible with the existing service files.
- `op` and 1Password sign-in are available before applying templates that require secrets.
- Neovim, git, and network access are available by the time Neovim first starts and bootstraps LazyVim plugins.
- Some rendered secret files may exist locally in plaintext after `chezmoi apply`; this is acceptable for CLI/dev workflow if file permissions are kept private.

## Open questions
- Add an explicit bootstrap script or Make target for plugin/tool installation outside the default `chezmoi apply` path.
- Evaluate whether Conda channels should be switched from the default Anaconda repositories to a mainland-China optimized mirror after common Conda environments are known.
- Template systemd user service units with per-host or WSL/desktop conditions instead of hard-coding display/session assumptions such as `DISPLAY`, `WAYLAND_DISPLAY`, and DPI scale.
- Clean legacy `/home/mistcovers` paths from `dot_bashrc` before treating Bash as part of the first-round acceptance surface.
- Merge `env.zsh`, `paths.zsh`, `tools.zsh`, and `aliases.zsh` into a single private zsh config file in a later pass; non-secret shell config is allowed to share that private file boundary.

## Out of scope
- `.agents`
- GitHub authentication state such as `~/.config/gh/hosts.yml`
- SSH private/public keys and host trust state such as `~/.ssh/id_*` and `~/.ssh/known_hosts*`
- 1Password local databases and app state under `~/.config/1Password`
- Browser profiles under `~/.config/google-chrome` and `~/.config/microsoft-edge`
- Desktop binary state such as `~/.config/dconf/user`
- PulseAudio cookies and similar session credentials
- Shell, database, debugger, Python, and pager history files
- zsh generated completion dumps and compiled dumps
- Swap, backup, log, cache, state, database, lock, WAL, and SHM files
- `node_modules`
- Neovim runtime logs such as `.nvimlog`
- Tool-generated authentication/session/cache files
