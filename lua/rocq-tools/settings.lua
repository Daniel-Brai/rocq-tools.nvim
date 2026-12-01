---@mod rocq-tools.settings settings menu
---
---@brief [[
---`:Rocq settings` changes options while you work.
---
---vsrocqtop gets each change at once.
---
---Changes are kept in stdpath("state") and come back in the next session.
---@brief ]]

local config = require('rocq-tools.config.internal')
local util = require('rocq-tools.util')

local M = {}

local FILE = vim.fn.stdpath('state') .. '/rocq-tools-settings.json'

-- Values changed from the menu, keyed by their path in the config.
local saved = {}

local function get(path)
  local t = config

  for _, k in ipairs(path) do
    t = t[k]
  end

  return t
end

local function set(path, value)
  local t = config

  for i = 1, #path - 1 do
    t = t[path[i]]
  end

  t[path[#path]] = value
  saved[table.concat(path, '\1')] = value
end

---Applies the settings saved from the menu. It runs once, before the server starts.
function M.load()
  if M.loaded then
    return
  end

  M.loaded = true

  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(FILE), '\n'))
  end)

  if not ok or type(data) ~= 'table' then
    return
  end

  for k, v in pairs(data) do
    local path = vim.split(k, '\1', { plain = true })
    pcall(set, path, v)
  end
end

function M.save()
  pcall(vim.fn.writefile, { vim.json.encode(saved) }, FILE)
end

local function applied()
  M.save()
  require('rocq-tools.lsp').push_settings()
  require('rocq-tools.highlights').reapply_all()
  require('rocq-tools.winbar').refresh_all()
  require('rocq-tools.goals').render()
  vim.cmd.redrawstatus { bang = true }
end

local function choice(label, path, options)
  return {
    label = label,
    path = path,
    show = function()
      local v = get(path)
      for _, o in ipairs(options) do
        if o[1] == v then
          return o[2]
        end
      end
      return tostring(v)
    end,
    pick = function(done)
      vim.ui.select(options, {
        prompt = label,
        format_item = function(o)
          return o[2]
        end,
      }, function(o)
        if o then
          set(path, o[1])
          applied()
        end
        done()
      end)
    end,
  }
end

local function bool(label, path)
  return choice(label, path, { { true, 'on' }, { false, 'off' } })
end

local function number(label, path)
  return {
    label = label,
    path = path,
    show = function()
      return tostring(get(path))
    end,
    pick = function(done)
      vim.ui.input({ prompt = label .. ': ', default = tostring(get(path)) }, function(input)
        local n = tonumber(input)
        if n then
          set(path, n)
          applied()
        end
        done()
      end)
    end,
  }
end

M.ITEMS = {
  choice('Proof checking mode', { 'server', 'proof', 'mode' }, { { 0, 'Manual' }, { 1, 'Continuous' } }),
  choice(
    'Interpret to point goes to',
    { 'server', 'proof', 'pointInterpretationMode' },
    { { 0, 'Cursor' }, { 1, 'NextCommand' } }
  ),
  bool('Move cursor when stepping (sticky)', { 'server', 'proof', 'cursor', 'sticky' }),
  bool('Stop at the first error', { 'server', 'proof', 'block' }),
  choice('Delegation', { 'server', 'proof', 'delegation' }, {
    { 'None', 'None: check proofs one after the other' },
    { 'Skip', 'Skip: skip proofs out of focus (needs Manual mode)' },
    { 'Delegate', 'Delegate: check proofs in workers' },
  }),
  number('Workers', { 'server', 'proof', 'workers' }),
  bool('Buttons in the winbar', { 'server', 'proof', 'display-buttons' }),
  bool('Open goals automatically', { 'server', 'goals', 'auto' }),
  choice('Several goals shown as', { 'server', 'goals', 'display' }, { { 'List', 'List' }, { 'Tabs', 'Tabs' } }),
  bool('Errors and warnings in goal messages', { 'server', 'goals', 'messages', 'full' }),
  number('Depth before [...]', { 'server', 'goals', 'maxDepth' }),
  bool('Completion from vsrocqtop', { 'server', 'completion', 'enable' }),
  number('Completion unification limit', { 'server', 'completion', 'unificationLimit' }),
  choice('Completion ranking', { 'server', 'completion', 'algorithm' }, {
    { 0, 'SplitTypeIntersection' },
    { 1, 'StructuredSplitUnification' },
  }),
  bool('Info in diagnostics', { 'server', 'diagnostics', 'full' }),
  number('Memory limit (GB)', { 'server', 'memory', 'limit' }),
  bool('Queries preempt checking', { 'server', 'interrupt', 'preempt' }),
  choice('Highlight checked text', { 'ui', 'highlight_processed' }, {
    { 'auto', 'auto (Manual mode only)' },
    { true, 'always' },
    { false, 'never' },
  }),
  bool('Bar in the sign column', { 'ui', 'signs' }),
  choice('Goals panel position', { 'ui', 'position' }, {
    { 'right', 'right' },
    { 'left', 'left' },
    { 'bottom', 'bottom' },
    { 'top', 'top' },
  }),
}

function M.menu()
  local items = vim.list_extend(vim.deepcopy(M.ITEMS, true), {})
  table.insert(items, {
    label = 'Forget changes made here',
    show = function()
      return ''
    end,
    pick = function(done)
      saved = {}
      M.save()
      util.notify('Restart Neovim to go back to your setup() options')
      done()
    end,
  })
  local width = 0

  for _, item in ipairs(items) do
    width = math.max(width, vim.fn.strdisplaywidth(item.label))
  end

  vim.ui.select(items, {
    prompt = 'Rocq settings',
    format_item = function(item)
      return item.label .. string.rep(' ', width - vim.fn.strdisplaywidth(item.label) + 2) .. item.show()
    end,
  }, function(item)
    if item then
      item.pick(function()
        vim.schedule(M.menu)
      end)
    end
  end)
end

function M.toggle_mode()
  local proof = config.server.proof
  set({ 'server', 'proof', 'mode' }, 1 - proof.mode)
  applied()
  local name = 'Manual'

  if proof.mode == 1 then
    name = 'Continuous'
    require('rocq-tools.lsp').interpret_to_point()
  end

  util.notify('Proof mode: ' .. name)
end

return M
