-- if true then return end -- WARN: REMOVE THIS LINE TO ACTIVATE THIS FILE

-- This will run last in the setup process.
-- This is just pure lua so anything that doesn't
-- fit in the normal config locations above can go here
--
vim.opt.colorcolumn = { 80, 120 }

vim.keymap.del("n", "\\")

vim.keymap.set("t", [[\<Esc>]], [[<C-\><C-n>]], { desc = "Exit terminal mode" })

local function focus_terminal()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "terminal" then
      vim.api.nvim_set_current_win(win)
      vim.cmd.startinsert()
      return
    end
  end

  vim.cmd "botright vsplit"
  vim.cmd "vertical resize 80"
  vim.cmd.terminal()
  vim.cmd.startinsert()
end

local function focus_editor()
  vim.cmd.stopinsert()

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype ~= "terminal" then
      vim.api.nvim_set_current_win(win)
      return
    end
  end
end

vim.keymap.set({ "n", "t" }, "<C-M-t>", focus_terminal, { desc = "Focus terminal" })
vim.keymap.set({ "n", "t" }, "<C-M-e>", focus_editor, { desc = "Focus editor" })
vim.keymap.set({ "n", "t" }, "<Esc><C-t>", focus_terminal, { desc = "Focus terminal" })
vim.keymap.set({ "n", "t" }, "<Esc><C-e>", focus_editor, { desc = "Focus editor" })
vim.keymap.set({ "n", "t" }, "<Esc>[116;7u", focus_terminal, { desc = "Focus terminal" })
vim.keymap.set({ "n", "t" }, "<Esc>[101;7u", focus_editor, { desc = "Focus editor" })

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "python", "rust" },
  callback = function(args)
    local rust = vim.bo[args.buf].filetype == "rust"
    vim.keymap.set("n", "<leader>tr", function()
      if rust then
        vim.cmd.update()
        vim.cmd.RustLsp "run"
      else
        require("run_test").run()
      end
    end, {
      buffer = args.buf,
      desc = rust and "Run Rust test under cursor in terminal" or "Run pytest test under cursor in terminal",
    })
  end,
})

vim.keymap.set("n", "<C-k>", ":resize -5<CR>", { desc = "Resize window up" })
vim.keymap.set("n", "<C-j>", ":resize +5<CR>", { desc = "Resize window down" })
vim.keymap.set("n", "<C-h>", ":vertical resize -5<CR>", { desc = "Resize window left" })
vim.keymap.set("n", "<C-l>", ":vertical resize +5<CR>", { desc = "Resize window right" })

-- -- buffers
-- vim.keymap.set("n", "<leader>x", ":bd<cr>", { desc = "Delete buffer" })
--
-- -- yank to clipboard
vim.keymap.set({ "n", "v" }, "<leader>y", [["+y]], { desc = "Yank to system clipboard" })

local function diagnostic_under_cursor()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local row, col = cursor[1] - 1, cursor[2]
  local fallback

  for _, diagnostic in ipairs(vim.diagnostic.get(0)) do
    local last_row = diagnostic.end_lnum or diagnostic.lnum
    local end_col = diagnostic.end_col or diagnostic.col + 1
    local on_line = row >= diagnostic.lnum and row <= last_row
      and not (last_row > diagnostic.lnum and row == last_row and end_col == 0)
    if on_line then
      fallback = fallback or diagnostic
      if (row > diagnostic.lnum or col >= diagnostic.col) and (row < last_row or col < end_col) then
        return diagnostic
      end
    end
  end

  return fallback
end

vim.keymap.set("n", "]do", function()
  if not vim.diagnostic.open_float { scope = "cursor" } then
    vim.diagnostic.open_float { scope = "line" }
  end
end, { desc = "Show diagnostic under cursor" })

local function yank_diagnostic()
  local diagnostic = diagnostic_under_cursor()
  if not diagnostic then
    vim.notify("No diagnostic on this line", vim.log.levels.INFO)
    return
  end

  vim.fn.setreg('"', diagnostic.message)
  vim.fn.setreg("+", diagnostic.message)
  vim.notify("Diagnostic message yanked", vim.log.levels.INFO)
end

vim.keymap.set("n", "[dy", yank_diagnostic, { desc = "Yank diagnostic under cursor" })
vim.keymap.set("n", "]dy", yank_diagnostic, { desc = "Yank diagnostic under cursor" })

local function yank_diagnostic_context()
  local diagnostic = diagnostic_under_cursor()
  if not diagnostic then
    vim.notify("No diagnostic on this line", vim.log.levels.INFO)
    return
  end

  local file = vim.api.nvim_buf_get_name(0)
  local root = vim.fs.root(file, ".git") or vim.fn.getcwd()
  local path = vim.fs.relpath(root, file) or file
  local first = diagnostic.lnum + 1
  local last = (diagnostic.end_lnum or diagnostic.lnum) + 1
  -- Diagnostic ranges exclude their end position.
  if last > first and diagnostic.end_col == 0 then last = last - 1 end
  last = math.min(last, vim.api.nvim_buf_line_count(0))
  local ref = "@" .. path .. "#L" .. first .. (last > first and "-" .. last or "")
  local details = {}
  if diagnostic.source then table.insert(details, diagnostic.source) end
  if diagnostic.code then table.insert(details, tostring(diagnostic.code)) end
  local label = "Diagnostic" .. (#details > 0 and " (" .. table.concat(details, ", ") .. ")" or "") .. ":"
  local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)
  local context = table.concat({ ref, "", label, diagnostic.message, "", "```" .. vim.bo.filetype,
    table.concat(lines, "\n"), "```" }, "\n")

  vim.fn.setreg('"', context)
  vim.fn.setreg("+", context)
  vim.notify("Diagnostic and source context yanked", vim.log.levels.INFO)
end

vim.keymap.set("n", "[dc", yank_diagnostic_context, { desc = "Yank diagnostic with source context" })
vim.keymap.set("n", "]dc", yank_diagnostic_context, { desc = "Yank diagnostic with source context" })

vim.api.nvim_create_autocmd("LspAttach", {
  desc = "Use gh for LSP hover, including servers configured outside AstroLSP",
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client:supports_method("textDocument/hover", args.buf) then
      vim.keymap.set("n", "gh", vim.lsp.buf.hover, { buffer = args.buf, desc = "Hover symbol details" })
      if vim.bo[args.buf].filetype == "mojo" then
        vim.keymap.set("n", "K", vim.lsp.buf.hover, { buffer = args.buf, desc = "Hover symbol details" })
      end
    end
  end,
})
--
--
-- -- black python formatting
-- vim.keymap.set("n", "<leader>fmp", ":silent !black %<cr>")
--
vim.keymap.set("n", "<leader>cd", ":cd %:p:h<cr>:pwd<cr>")
--
-- -- Increment & Decrement numbers
vim.keymap.set("n", "++", "<c-a>", { desc = "Increment number" })
vim.keymap.set("n", "--", "<c-x>", { desc = "Decrement number" })

local function linewise_visual_block_edit(key)
  if vim.fn.mode() ~= "V" then return key end
  return [=[<Esc>'<0<C-v>'>$]=] .. key
end

vim.keymap.set("x", "I", function() return linewise_visual_block_edit "I" end, {
  expr = true,
  desc = "Insert at start of each selected line",
})
vim.keymap.set("x", "A", function() return linewise_visual_block_edit "A" end, {
  expr = true,
  desc = "Append to end of each selected line",
})
--
-- -- window management
-- vim.keymap.set("n", "<leader>sv", "<C-w>v", { desc = "Split window vertically" }) -- split window vertically
-- vim.keymap.set("n", "<leader>sh", "<C-w>s", { desc = "Split window horizontally" }) -- split window horizontally
-- vim.keymap.set("n", "<leader>se", "<C-w>=", { desc = "Make splits equal size" }) -- make split windows equal width & height
--
-- vim.keymap.set("n", "<leader>to", "<cmd>tabnew<CR>", { desc = "Open new tab" }) -- open new tab
-- vim.keymap.set("n", "<leader>tx", "<cmd>tabclose<CR>", { desc = "Close current tab" }) -- close current tab
-- vim.keymap.set("n", "<leader>tn", "<cmd>tabn<CR>", { desc = "Go to next tab" }) --  go to next tab
-- vim.keymap.set("n", "<leader>tp", "<cmd>tabp<CR>", { desc = "Go to previous tab" }) --  go to previous tab
-- vim.keymap.set("n", "<leader>tf", "<cmd>tabnew %<CR>", { desc = "Open current buffer in new tab" }) --  move current buffer to new tab
-- -- telescope
-- --
-- vim.keymap.set("n", "<leader>ff", ":Telescope find_files<cr>", { desc = "Fuzzy find files" })
-- vim.keymap.set("n", "<leader>fp", ":Telescope git_files<cr>", { desc = "Fuzzy find git files" })
-- vim.keymap.set("n", "<leader>fg", ":Telescope live_grep<cr>", { desc = "Live grep" })
-- vim.keymap.set("n", "<leader>fo", ":Telescope oldfiles<cr>", { desc = "Find old files" })
-- vim.keymap.set("n", "<leader>fh", ":Telescope help_tags<cr>", { desc = "Fuzzy find help" })
-- vim.keymap.set("n", "<leader>fb", ":Telescope buffers<cr>", { desc = "Fuzzy buffer search" })
--
-- -- tree
-- vim.keymap.set("n", "<leader>e", ":NvimTreeFindFileToggle<cr>", { desc = "Toggle explorer" })
--
-- -- format code using LSP
-- vim.keymap.set("n", "<leader>fmd", vim.lsp.buf.format)
--
-- nvim-comment
-- vim.keymap.set({ "n", "v" }, "<C-/>", function() return "gcc" end, { desc = "Comment/ uncomment line" })
--
-- Copilot chat
vim.keymap.set({ "n", "v" }, "<leader>cc", ":CopilotChat<cr>", { desc = "Open Copilot chat" })
