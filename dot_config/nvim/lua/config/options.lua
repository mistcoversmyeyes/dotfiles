-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Format explicitly with <leader>cf; saving keeps the current diff intact.
vim.g.autoformat = false

-- Use rust-analyzer diagnostics; Cargo checks are invoked explicitly.
vim.g.lazyvim_rust_diagnostics = "rust-analyzer"

-- Cover plugin-side Cargo probes as well as the language server itself.
vim.env.RUSTUP_AUTO_INSTALL = "0"
