---@mod rocq-tools.config.check configuration check
---
---@brief [[
---Validates the merged config and reports the first wrong value.
---@brief ]]

local M = {}

---@param name string
---@param value unknown
---@param validator vim.validate.Validator
---@return string|nil err
local function validate(name, value, validator)
  local ok, err = pcall(vim.validate, name, value, validator)

  if ok then
    return nil
  end

  return 'rocq-tools: Invalid config: ' .. tostring(err)
end

---@param ... unknown
---@return fun(v: unknown): boolean, string
local function one_of(...)
  local allowed = { ... }
  local expected = table.concat(vim.tbl_map(vim.inspect, allowed), ' or ')

  return function(v)
    return vim.list_contains(allowed, v), expected
  end
end

---@param checks { [1]: string, [2]: unknown, [3]: vim.validate.Validator }[]
---@return string|nil err
local function run(checks)
  for _, c in ipairs(checks) do
    local err = validate(c[1], c[2], c[3])
    if err then
      return err
    end
  end
end

---Validates the merged config.
---@param cfg rocq-tools.Config
---@return string|nil err Nil when the config is valid.
function M.validate(cfg)
  local err = run {
    { 'cmd', cfg.cmd, 'table' },
    { 'root_markers', cfg.root_markers, 'table' },
    { 'server', cfg.server, 'table' },
    { 'ui', cfg.ui, 'table' },
    { 'keymaps', cfg.keymaps, { 'table', 'boolean' } },
    { 'format', cfg.format, 'table' },
    { 'install', cfg.install, 'table' },
  }

  if err then
    return err
  end

  err = run {
    { 'server.proof', cfg.server.proof, 'table' },
    { 'server.goals', cfg.server.goals, 'table' },
  }

  if err then
    return err
  end

  local proof = cfg.server.proof
  local goals = cfg.server.goals
  local ui = cfg.ui

  return run {
    { 'server.proof.mode', proof.mode, one_of(0, 1) },
    { 'server.proof.pointInterpretationMode', proof.pointInterpretationMode, one_of(0, 1) },
    { 'server.proof.delegation', proof.delegation, one_of('None', 'Skip', 'Delegate') },
    { 'server.proof.workers', proof.workers, 'number' },
    { 'server.goals.display', goals.display, one_of('List', 'Tabs') },
    { 'server.goals.maxDepth', goals.maxDepth, 'number' },
    { 'ui.position', ui.position, one_of('right', 'left', 'top', 'bottom') },
    { 'ui.size', ui.size, 'number' },
    { 'format.width', cfg.format.width, 'number' },
    {
      'install.switch',
      cfg.install.switch,
      function(v)
        if v == false then
          return true
        end

        local ok = type(v) == 'string' and v ~= '' and not v:find('^%-') and v ~= '.' and v ~= '..'
        return ok, 'a switch name, a path or false'
      end,
    },
    {
      'install.packages',
      cfg.install.packages,
      function(v)
        if type(v) ~= 'table' or #v == 0 then
          return false, 'a list of opam package names'
        end

        for _, p in ipairs(v) do
          if type(p) ~= 'string' or not p:find('^[%w_][%w_.+~=<>!-]*$') then
            return false, 'opam package names, not ' .. vim.inspect(p)
          end
        end

        return true
      end,
    },
    { 'ui.goals_open', ui.goals_open, one_of('all', 'first') },
    { 'ui.highlight_processed', ui.highlight_processed, one_of('auto', true, false) },
  }
end

return M
