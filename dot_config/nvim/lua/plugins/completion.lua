-- Cancel completion previews before moving between snippet placeholders.
local function jump_snippet(cmp, direction)
  if not cmp.snippet_active({ direction = direction }) then
    return
  end
  local jump = direction == 1 and cmp.snippet_forward or cmp.snippet_backward
  if not cmp.cancel({ callback = jump }) then
    jump()
  end
  return true
end

return {
  {
    "saghen/blink.cmp",
    opts = function(_, opts)
      -- While filling a snippet, Tab advances even when completion is visible.
      opts.keymap["<Tab>"] = {
        function(cmp)
          return jump_snippet(cmp, 1)
        end,
        "accept",
        LazyVim.cmp.map({ "ai_nes", "ai_accept" }),
        "fallback",
      }
      opts.keymap["<S-Tab>"] = {
        function(cmp)
          return jump_snippet(cmp, -1)
        end,
        "fallback",
      }
    end,
  },
}
