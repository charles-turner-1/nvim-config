return {
  "zbirenbaum/copilot.lua",
  opts = {
    filetypes = {
      ["copilot-chat"] = false,
    },
    suggestion = {
      debounce = 150,
      trigger_on_accept = false,
      auto_trigger = true,
      keymap = {
        accept = "<Tab>",
        accept_word = "<C-l>",
        accept_line = "<C-j>",
        dismiss = "<C-]>",
      },
    },
  },
}
