return {
  {
    "NTBBloodbath/doom-one.nvim",
    lazy = false,
    priority = 1000,
    init = function()
      vim.g.doom_one_terminal_colors = true
      vim.g.doom_one_enable_treesitter = true
      vim.g.doom_one_italic_comments = true
    end,
  },
  {
    "AstroNvim/astroui",
    opts = {
      colorscheme = "doom-one",
    },
  },
}
