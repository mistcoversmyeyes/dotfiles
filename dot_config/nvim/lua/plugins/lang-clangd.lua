return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      -- Keep the Extra's command; disable its additional clang-tidy pass.
      local server = opts.servers.clangd
      local cmd = server.cmd
      for i, arg in ipairs(cmd) do
        if arg == "--clang-tidy" then
          cmd[i] = "--clang-tidy=false"
        elseif arg == "--function-arg-placeholders" then
          cmd[i] = "--function-arg-placeholders=true"
        end
      end
      -- Use the standard LSP encoding negotiation instead of the legacy extension.
      server.capabilities.offsetEncoding = nil
      server.capabilities.general = vim.tbl_deep_extend("force", server.capabilities.general or {}, {
        positionEncodings = { "utf-16" },
      })
    end,
  },
}
