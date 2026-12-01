---@mod rocq-tools.winbar winbar buttons
---
---@brief [[
---Clickable buttons in the winbar of .v windows.
---
---They step, interrupt, reset, switch the proof mode, open the Rocq menu and show the goals panel.
---@brief ]]

local config = require('rocq-tools.config.internal')
local util = require('rocq-tools.util')

local M = {}

local ACTIONS = {
  'menu',
  'interrupt',
  'step_forward',
  'step_backward',
  'interpret_to_point',
  'interpret_to_end',
  'reset',
  'goals',
  'mode',
  'help',
  'settings',
}

local index = {}
for i, name in ipairs(ACTIONS) do
  index[name] = i
end

function M.id(name)
  return tostring(index[name])
end

local function run(name)
  local lsp = require('rocq-tools.lsp')

  if name == 'menu' then
    require('rocq-tools.commands').menu()
  elseif name == 'goals' then
    require('rocq-tools.goals').toggle()
  elseif name == 'mode' then
    require('rocq-tools.settings').toggle_mode()
  elseif name == 'help' then
    require('rocq-tools.goals').help()
  elseif name == 'settings' then
    require('rocq-tools.settings').menu()
  else
    lsp[name]()
  end
end

-- %N@v:lua.RocqWinbarClick@ passes N as the first argument
_G.RocqWinbarClick = function(minwid)
  local name = ACTIONS[minwid]

  if name then
    vim.schedule(function()
      run(name)
    end)
  end
end

local function button(name, label)
  return '%' .. M.id(name) .. '@v:lua.RocqWinbarClick@%#RocqButton# ' .. label .. ' %*%X'
end

function M.text()
  local mode = 'Manual'

  if config.server.proof.mode ~= 0 then
    mode = 'Continuous'
  end

  local busy = ''
  local buf = vim.api.nvim_get_current_buf()

  if require('rocq-tools.highlights').busy(buf) then
    busy = '%#RocqBusy# checking… %*'
  end

  return table.concat {
    '%#WinBar# %t %*',
    busy,
    '%=',
    button('mode', mode),
    button('menu', '☰'),
    button('interrupt', '■'),
    button('step_backward', '↑'),
    button('step_forward', '↓'),
    button('interpret_to_point', '→'),
    button('interpret_to_end', '⇊'),
    button('reset', '⟲'),
    button('goals', '◫'),
  }
end

function M.enabled()
  return config.server.proof['display-buttons']
end

function M.attach(win)
  if not M.enabled() then
    return
  end

  if vim.wo[win].winbar == '' or M.ours(win) then
    vim.wo[win].winbar = "%{%v:lua.require'rocq-tools.winbar'.text()%}"
  end
end

function M.ours(win)
  return vim.wo[win].winbar:find('rocq.winbar', 1, true) ~= nil
end

-- Buttons on windows showing .v buffers, none elsewhere
function M.refresh_win(win)
  local buf = vim.api.nvim_win_get_buf(win)

  if util.is_rocq(buf) and M.enabled() then
    M.attach(win)
  elseif M.ours(win) then
    vim.wo[win].winbar = ''
  end
end

function M.refresh_all()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    M.refresh_win(win)
  end
end

return M
