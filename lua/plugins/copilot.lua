return {
  "zbirenbaum/copilot.lua",
  opts = {
    filetypes = {
      ["copilot-chat"] = false,
    },
    suggestion = {
      debounce = 150,
      keymap = {
        accept = "<Tab>",
        accept_word = "<C-l>",
        accept_line = "<C-j>",
        dismiss = "<C-]>",
      },
    },
  },
}
