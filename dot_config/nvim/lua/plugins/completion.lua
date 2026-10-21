return {
  {
    "saghen/blink.cmp",
    opts = function(_, opts)
      -- Accept the selected candidate before the existing Tab actions.
      opts.keymap["<Tab>"] = {
        "accept",
        LazyVim.cmp.map({ "snippet_forward", "ai_nes", "ai_accept" }),
        "fallback",
      }
    end,
  },
}
