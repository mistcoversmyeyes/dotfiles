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
      -- Neovim 0.11 does not derive process cwd from root_dir.
      opts.server.cmd = function()
        local analyzer = vim.fn.exepath("rust-analyzer")
        if analyzer == "" then
          return { "rust-analyzer" }
        end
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
      if vim.fn.executable("rust-analyzer") == 0 then
        LazyVim.error(
          "找不到 rust-analyzer；请检查当前 Rust 工具链的组件。",
          { title = "rustaceanvim" }
        )
      end
    end,
  },
}
