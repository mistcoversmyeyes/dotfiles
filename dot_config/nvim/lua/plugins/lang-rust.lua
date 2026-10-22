return {
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      -- The Rust Extra installs these even when no debugger is configured.
      opts.ensure_installed = vim.tbl_filter(function(tool)
        return tool ~= "codelldb" and tool ~= "bacon"
      end, opts.ensure_installed or {})
    end,
  },
  {
    "mrcjkb/rustaceanvim",
    version = "v8.0.5", -- Neovim 0.11; version 9 requires 0.12.
    opts = function(_, opts)
      local ra = opts.server.default_settings["rust-analyzer"]
      ra.checkOnSave = false
      ra.diagnostics.enable = true
      ra.cargo.allFeatures = nil -- Superseded by cargo.features.
      ra.cargo.loadOutDirsFromCheck = nil
      ra.cargo.features = {}
      ra.cargo.buildScripts.enable = true
      ra.cargo.buildScripts.rebuildOnSave = false
      ra.procMacro.enable = true
      -- Resolve the binary once; running through `rustup run stable` would
      -- also force the project's Cargo/rustc subprocesses onto stable.
      local rustup = vim.fn.exepath("rustup")
      if rustup == "" then
        error("找不到 rustup；请安装 rustup 和 stable 的 rust-analyzer 组件。")
      end
      local resolved = vim
        .system({ rustup, "which", "--toolchain", "stable", "rust-analyzer" }, { text = true })
        :wait(5000)
      local analyzer = vim.trim(resolved.stdout or "")
      if resolved.code ~= 0 or vim.fn.executable(analyzer) ~= 1 then
        error("找不到 stable rust-analyzer；请执行 rustup component add rust-analyzer --toolchain stable。")
      end
      -- Neovim 0.11 does not derive process cwd from root_dir.
      opts.server.cmd = function()
        return function(dispatchers, config)
          return vim.lsp.rpc.start({ analyzer }, dispatchers, {
            cwd = config.root_dir,
            env = config.cmd_env,
            detached = config.detached,
          })
        end
      end
      -- Keep shared LSP actions, including Rename File on <leader>cR.
      opts.server.on_attach = nil
      opts.dap = { adapter = false, autoload_configurations = false }
    end,
    config = function(_, opts)
      -- Avoid the Extra's unconditional codelldb adapter initialization.
      vim.g.rustaceanvim = vim.tbl_deep_extend("keep", vim.g.rustaceanvim or {}, opts)
    end,
  },
}
