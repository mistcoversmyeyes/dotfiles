return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      -- Keep the Extra's command; disable its additional clang-tidy pass.
      local cmd = opts.servers.clangd.cmd
      for i, arg in ipairs(cmd) do
        if arg == "--clang-tidy" then
          cmd[i] = "--clang-tidy=false"
        end
      end
    end,
  },
}
