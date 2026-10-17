-- Official prebuilt CLI compatible with the Neovim 0.11 baseline on Ubuntu 22.04.
-- Mason's normal install/refresh path consumes this declaration; no runtime build.
return {
  name = "tree-sitter-cli",
  description = "Tree-sitter CLI pinned for the validated Neovim configuration",
  homepage = "https://github.com/tree-sitter/tree-sitter",
  licenses = { "MIT" },
  languages = {},
  categories = { "Compiler" },
  source = {
    id = "pkg:github/tree-sitter/tree-sitter@v0.25.10",
    asset = {
      { target = "linux_x64", file = "tree-sitter-linux-x64.gz", bin = "tree-sitter-linux-x64" },
      { target = "linux_arm64", file = "tree-sitter-linux-arm64.gz", bin = "tree-sitter-linux-arm64" },
    },
  },
  bin = { ["tree-sitter"] = "{{source.asset.bin}}" },
}
