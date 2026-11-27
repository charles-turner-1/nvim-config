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

local function terminal(command, root)
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "terminal" then
      local job = vim.b[buf].terminal_job_id
      if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
        vim.api.nvim_set_current_win(win)
        vim.fn.chansend(job, command .. "\r")
        vim.cmd.startinsert()
        return
      end
    end
  end

  vim.cmd "botright vsplit"
  vim.cmd "vertical resize 80"
  vim.cmd.enew()
  local shell = vim.o.shell
  local job = vim.fn.termopen({ shell, "-ic", command .. "; exec " .. vim.fn.shellescape(shell) .. " -i" }, {
    cwd = root,
  })
  if job <= 0 then
    vim.notify("Terminal is unavailable", vim.log.levels.ERROR)
    return
  end
  vim.cmd.startinsert()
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
    local active_env = vim.env.PIXI_ENVIRONMENT_NAME
    if active_env and (not configured_env or configured_env == active_env) then
      command = pytest
    else
      command = "pixi run -x " .. (configured_env and "-e " .. vim.fn.shellescape(configured_env) .. " " or "") .. pytest
    end
  else
    command = pytest
  end

  terminal("cd " .. vim.fn.shellescape(root) .. " && " .. command, root)
end

return M
