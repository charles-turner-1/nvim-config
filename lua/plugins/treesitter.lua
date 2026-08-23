-- Customize Treesitter

---@type LazySpec
return {
  "nvim-treesitter/nvim-treesitter",
  opts = {
    ensure_installed = {
      "lua",
      "vim",
      "javascript",
      "typescript",
      "tsx",
      "vue",
      -- add more arguments for adding more treesitter parsers
    },
  },
}
