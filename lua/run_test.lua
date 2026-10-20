local M = {}

local function definition(node)
  if node:type() == "decorated_definition" then
    return (node:field "definition")[1]
  end
  return node
end

local function name_of(node, bufnr)
  local name = (node:field "name")[1]
  return name and vim.treesitter.get_node_text(name, bufnr) or nil
end

local function test_at_cursor(bufnr)
  local cursor = vim.api.nvim_win_get_cursor(0)
  local ok, parser = pcall(vim.treesitter.get_parser, bufnr, "python")
  if not ok then return nil end
  local tree = parser:parse()[1]
  local row, col = cursor[1] - 1, cursor[2]
  local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ""
  local first = line:find "%S"
  if first then col = math.max(col, first - 1) end
  local node = tree:root():named_descendant_for_range(row, col, row, col)
  if not node then return nil end

  local test_name
  local classes = {}
  while node do
    local current = definition(node)
    if current and current:type() == "function_definition" then
      local name = name_of(current, bufnr)
      if name and name:match "^test_" then test_name = name end
    elseif current and current:type() == "class_definition" then
      local name = name_of(current, bufnr)
      if name then table.insert(classes, 1, name) end
    end
    node = node:parent()
  end

  if test_name then
    table.insert(classes, test_name)
    return table.concat(classes, "::")
  end
  if #classes > 0 and classes[#classes]:match "^Test" then return table.concat(classes, "::") end
end

local function terminal()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "terminal" then
      vim.api.nvim_set_current_win(win)
      return buf
    end
  end

  vim.cmd "botright vsplit"
  vim.cmd "vertical resize 80"
  vim.cmd.terminal()
  return vim.api.nvim_get_current_buf()
end

function M.run()
  local bufnr = vim.api.nvim_get_current_buf()
  local file = vim.api.nvim_buf_get_name(bufnr)
  if file == "" then
    vim.notify("Save this test file first", vim.log.levels.WARN)
    return
  end

  local test = test_at_cursor(bufnr)
  if not test then
    vim.notify("No pytest test under the cursor", vim.log.levels.WARN)
    return
  end

  local saved = pcall(vim.cmd.update)
  if not saved then return end

  local dir = vim.fs.dirname(file)
  local manifest = vim.fs.find("pixi.toml", { path = dir, upward = true })[1]
  local root = manifest and vim.fs.dirname(manifest)
    or vim.fs.root(file, { "pyproject.toml", "pytest.ini", "setup.cfg", ".git" })
    or dir
  local target = vim.fn.shellescape(file .. "::" .. test)
  local pytest = "pytest -s --pdb " .. target
  local command
  if manifest then
    local configured_env = vim.g.pixi_test_environment
    local env = configured_env or vim.env.PIXI_ENVIRONMENT_NAME
    local pixi = "pixi run -x " .. (env and "-e " .. vim.fn.shellescape(env) .. " " or "") .. pytest
    -- An activated Pixi shell already has the selected environment on PATH.
    command = configured_env and pixi
      or ('if [ -n "$PIXI_ENVIRONMENT_NAME" ]; then ' .. pytest .. "; else " .. pixi .. "; fi")
  else
    command = pytest
  end

  local buf = terminal()
  local job = vim.b[buf].terminal_job_id
  if not job then
    vim.notify("Terminal is unavailable", vim.log.levels.ERROR)
    return
  end
  vim.fn.chansend(job, "cd " .. vim.fn.shellescape(root) .. " && " .. command .. "\n")
  vim.cmd.startinsert()
end

return M
