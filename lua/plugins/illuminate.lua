---@type LazySpec
return {
  {
    "RRethy/vim-illuminate",
    opts = {
      providers = {
        "treesitter",
        "regex",
      },
      filetype_overrides = {
        python = {
          providers = { "regex" },
        },
      },
    },
  },
}
