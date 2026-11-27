---@type LazySpec
return {
  {
    "stevearc/conform.nvim",
    cmd = "ConformInfo",
    opts = {
      format_on_save = function(bufnr)
        if vim.bo[bufnr].filetype == "mojo" then return { timeout_ms = 1000, lsp_format = "fallback" } end
      end,
      formatters_by_ft = {
        mojo = { "mojo" },
      },
      formatters = {
        mojo = {
          command = "mojo",
          args = { "format", "-" },
          stdin = true,
        },
      },
    },
  },
  {
    "Sarctiann/mojo.nvim",
    main = "mojo",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "stevearc/conform.nvim",
    },
    opts = {
      keymaps = {
        -- Keep K as hover even inside trait lists.
        signature_help = false,
      },
      lsp = {
        include_dirs = { "." },
      },
      terminal = {
        enabled = false,
      },
      statusline = {
        enabled = false,
      },
      debug = {
        enabled = false,
      },
    },
  },
}
