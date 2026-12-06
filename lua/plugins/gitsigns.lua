return {
  "lewis6991/gitsigns.nvim",
  keys = {
    {
      "<leader>grv",
      function()
        vim.ui.input({ prompt = "Git gutter revision (empty = index): ", default = "main" }, function(revision)
          if revision == nil then return end
          revision = vim.trim(revision)
          local gitsigns = require "gitsigns"
          if revision == "" then
            gitsigns.reset_base(true)
          else
            gitsigns.change_base(revision, true)
          end
        end)
      end,
      desc = "Choose Git gutter revision",
    },
  },
}
