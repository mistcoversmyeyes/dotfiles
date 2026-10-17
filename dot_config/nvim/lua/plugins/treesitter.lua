-- Keep the tested Neovim 0.11 / LazyVim / parser API combination together.
return {
  {
    "LazyVim/LazyVim",
    commit = "83d90f339defdb109a6ede333865a66ffc7ef6aa",
    pin = true,
  },
  {
    "nvim-treesitter/nvim-treesitter",
    commit = "17885756e63df73ed90db62e4630f744ceda6514",
    pin = true,
  },
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.registries = opts.registries or { "github:mason-org/mason-registry" }
      table.insert(opts.registries, 1, "lua:config.mason_registry")
    end,
  },
}
