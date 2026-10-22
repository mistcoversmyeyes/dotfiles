-- Keep completion previews from becoming input when leaving a placeholder.
local function jump_snippet(cmp, direction)
  if not vim.snippet.active({ direction = direction }) then
    return
  end
  cmp.abort()
  vim.schedule(function()
    vim.snippet.jump(direction)
  end)
  return true
end

return {
  {
    "hrsh7th/nvim-cmp",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = { "hrsh7th/cmp-cmdline" },
    opts = function(_, opts)
      local cmp = require("cmp")
      opts.matching = {
        disallow_fuzzy_matching = true,
        disallow_fullfuzzy_matching = true,
        disallow_partial_fuzzy_matching = true,
        disallow_partial_matching = true,
        disallow_prefix_unmatching = true,
        disallow_symbol_nonprefix_matching = true,
      }
      opts.mapping["<Tab>"] = cmp.mapping(function(fallback)
        if jump_snippet(cmp, 1) or cmp.confirm({ select = false }) then
          return
        end
        LazyVim.cmp.map({ "ai_nes", "ai_accept" }, fallback)()
      end, { "i", "s" })
      opts.mapping["<S-Tab>"] = cmp.mapping(function(fallback)
        if not jump_snippet(cmp, -1) then
          fallback()
        end
      end, { "i", "s" })
      opts.mapping["<CR>"] = cmp.mapping.confirm({ select = false })
    end,
    config = function(_, opts)
      LazyVim.cmp.setup(opts)
      local cmp = require("cmp")
      local mapping = cmp.mapping.preset.cmdline({ ["<C-Space>"] = cmp.mapping.complete() })
      cmp.setup.cmdline({ "/", "?" }, {
        mapping = mapping,
        sources = { { name = "buffer" } },
      })
      cmp.setup.cmdline(":", {
        mapping = mapping,
        sources = cmp.config.sources({ { name = "path" } }, { { name = "cmdline" } }),
      })
    end,
  },
}
