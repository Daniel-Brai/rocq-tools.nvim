---@mod rocq-tools.winbar winbar
---
---@brief [[
---The winbar of .v windows shows how far Rocq got and has clickable buttons.
---
---On the left a chip says it's checking, how many errors there are or which line it checked to.
---
---On the right the proof mode pill and the buttons step, interrupt, reset, open the Rocq menu and
---show the goals panel.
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

local function button(name, label, hl)
  return '%' .. M.id(name) .. '@v:lua.RocqWinbarClick@%#' .. (hl or 'RocqButton') .. '# ' .. label .. ' %X'
end

local SEP = '%#RocqButtonSep#│'

-- Where the server has got to in `buf`, as a chip after the file name
local function progress(buf)
  local highlights = require('rocq-tools.highlights')

  if highlights.busy(buf) then
    return '%#RocqBusy# ' .. require('rocq-tools.status').spinner() .. ' checking %*'
  end

  local errors = vim.diagnostic.count(buf, { severity = vim.diagnostic.severity.ERROR })[vim.diagnostic.severity.ERROR]

  if errors and errors > 0 then
    return '%#RocqBarError# ✗ ' .. errors .. (errors == 1 and ' error' or ' errors') .. ' %*'
  end

  local done = highlights.checked_end(buf)

  if not done then
    return ''
  end

  local last = done.line

  if last + 1 >= vim.api.nvim_buf_line_count(buf) then
    return '%#RocqBarOk# ✓ checked %*'
  end

  return '%#RocqBarOk# ✓ line ' .. (last + 1) .. ' %*'
end

function M.text()
  local win = vim.g.statusline_winid or vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  local narrow = vim.api.nvim_win_get_width(win) < 80

  local mode, mode_hl = '▸ Manual', 'RocqBarMode'

  if config.server.proof.mode ~= 0 then
    mode, mode_hl = '⟳ Continuous', 'RocqBarModeAuto'
  end

  if narrow then
    mode = mode:sub(1, mode:find(' ') - 1)
  end

  local stop_hl = 'RocqButtonDim'

  if require('rocq-tools.highlights').busy(buf) then
    stop_hl = 'RocqButtonStop'
  end

  local goals_hl = 'RocqButton'

  if require('rocq-tools.goals').win() then
    goals_hl = 'RocqButtonOn'
  end

  return table.concat {
    ' ',
    progress(buf),
    '%=',
    button('mode', mode, mode_hl),
    '%* ',
    button('step_backward', '↑'),
    button('step_forward', '↓'),
    button('interpret_to_point', '⇥'),
    button('interpret_to_end', '⤓'),
    SEP,
    button('interrupt', '■', stop_hl),
    button('reset', '⟲'),
    SEP,
    button('goals', '◫', goals_hl),
    button('menu', '☰'),
    '%* ',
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
  return vim.wo[win].winbar:find('rocq-tools.winbar', 1, true) ~= nil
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
