---@mod rocq-tools.goals goals panel
---
---@brief [[
---The Rocq Goals panel has a Proof section and a Messages section.
---
---Proof has Main, Shelved and Given up tabs.
---
---Each goal folds, and shows its hypotheses over a line with the conclusion under it.
---
---The panel clears when checking falls back before the goals it shows, after an edit or a reload.
---@brief ]]

local config = require('rocq-tools.config.internal')
local pp = require('rocq-tools.pp')
local util = require('rocq-tools.util')

local M = {}

local ns = vim.api.nvim_create_namespace('rocq.goals')
local HUGE = 1e9

local TABS = {
  { key = 'main', field = 'goals', label = 'Main', empty = 'There are no more subgoals' },
  { key = 'shelved', field = 'shelvedGoals', label = 'Shelved', empty = 'There are no shelved goals' },
  { key = 'givenUp', field = 'givenUpGoals', label = 'Given up', empty = 'There are no given up goals' },
}

local SEVERITY = {
  [1] = 'RocqMessageError',
  [2] = 'RocqMessageWarning',
  [3] = 'RocqMessageInfo',
  [4] = 'RocqMessageHint',
}

M.pv = nil -- last prover/proofView
M.buf = nil
M.src = nil -- the rocq buffer the proof view belongs to

local ui = {
  collapsed = { proof = false, messages = false },
  open = {}, -- "<list>:<index>" -> bool
  hidden_context = {}, -- "<list>:<index>" -> bool
  tab = 1,
  goal_tab = 1,
  expand = false, -- show [...] boxes in full
}

-- What <CR> acts on, by line number.
local meta = {}

function M.source_buf()
  if M.src and vim.api.nvim_buf_is_valid(M.src) then
    return M.src
  end
end

local function ensure_buf()
  if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
    return M.buf
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(buf, 'Rocq Goals')
  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].bufhidden = 'hide'
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false
  M.buf = buf
  -- Keys go in before the filetype, so mappings in a `FileType rocqgoals` autocmd win.
  M.set_keymaps(buf)
  vim.bo[buf].filetype = 'rocqgoals'

  return buf
end

function M.win()
  if not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
    return nil
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_buf(win) == M.buf then
      return win
    end
  end
end

---`total`: the width being split (the Rocq window's, when the panel sits beside it).
local function split_size(position, total)
  local size = config.ui.size
  total = total or vim.o.columns

  if position == 'top' or position == 'bottom' then
    total = vim.o.lines
  end

  if size <= 1 then
    return math.max(20, math.floor(total * size))
  end

  return size
end

---The window showing the Rocq file: the current one, else the first in this tab.
local function source_win()
  local current = vim.api.nvim_get_current_win()
  if vim.bo[vim.api.nvim_win_get_buf(current)].filetype == 'rocq' then
    return current
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'rocq' then
      return win
    end
  end
end

---Opens a panel buffer in a split. On the left or right it sits next to the Rocq file, so it
---stays beside the proof when other windows are open; on the top or bottom it spans the editor.
function M.open_split(buf, position, enter)
  local split = ({ right = 'right', left = 'left', top = 'above', bottom = 'below' })[position] or 'right'
  local beside = (split == 'right' or split == 'left') and source_win()
  local opts = { split = split, win = beside or -1 }

  if split == 'above' or split == 'below' then
    opts.height = split_size(position)
  else
    opts.width = split_size(position, beside and vim.api.nvim_win_get_width(beside))
  end

  local win = vim.api.nvim_open_win(buf, enter, opts)
  local wo = vim.wo[win]

  wo.number = false
  wo.relativenumber = false
  wo.signcolumn = 'no'
  wo.foldcolumn = '0'
  wo.list = false
  wo.spell = false
  wo.wrap = true
  wo.breakindent = true
  wo.cursorline = true
  wo.winfixwidth = true

  return win
end

function M.open(enter)
  local win = M.win()

  if win then
    if enter then
      vim.api.nvim_set_current_win(win)
    end
    return win
  end

  local buf = ensure_buf()
  win = M.open_split(buf, config.ui.position, enter or config.ui.focus)
  vim.wo[win].winbar = '%#RocqPanelTitle# Rocq Goals %*%=%#RocqPanelButton#%'
    .. require('rocq-tools.winbar').id('help')
    .. '@v:lua.RocqWinbarClick@ ? %X%'
    .. require('rocq-tools.winbar').id('settings')
    .. '@v:lua.RocqWinbarClick@ ⚙ %X'
  M.render()

  return win
end

function M.close()
  local win = M.win()
  if win and #vim.api.nvim_tabpage_list_wins(0) > 1 then
    vim.api.nvim_win_close(win, true)
  end
end

function M.toggle()
  if M.win() then
    M.close()
  else
    M.open(false)
  end
end

local function key(list, index)
  return list .. ':' .. index
end

-- Called for every prover/proofView
local function checked_end(buf)
  return buf and require('rocq-tools.highlights').checked_end(buf)
end

local function before(a, b)
  if not a then
    return b ~= nil
  end

  return a.line < b.line or (a.line == b.line and a.character < b.character)
end

function M.show(pv)
  M.pv = pv
  M.stale = false
  M.src = require('rocq-tools.lsp').target_buf() or M.src
  M.shown_at = checked_end(M.src)
  ui.open = {}
  ui.hidden_context = {}
  ui.goal_tab = 1

  if config.ui.goals_open == 'first' then
    for _, tab in ipairs(TABS) do
      local goals = pv.proof and pv.proof[tab.field] or {}
      for i = 2, #goals do
        ui.open[key(tab.key, i)] = false
      end
    end
  end

  if not M.win() and config.server.goals.auto then
    M.open(false)
  end

  M.render()
end

function M.reset()
  M.pv = nil
  M.stale = false
  M.shown_at = nil
  M.render()
end

---Clears the goals once checking falls back before the state they show.
---
---An edit, a reload or a step back undoes checked sentences, and the old goals would mislead.
---@param uri string
function M.checked_changed(uri)
  local src = M.source_buf()

  if not (M.pv and M.shown_at and src) or vim.uri_from_bufnr(src) ~= uri then
    return
  end

  -- A step back sends highlights just before its goals, so give those a moment to land
  local pv = M.pv

  vim.defer_fn(function()
    if M.pv ~= pv or not M.shown_at or not vim.api.nvim_buf_is_valid(src) then
      return
    end

    if before(checked_end(src), M.shown_at) then
      M.pv = nil
      M.shown_at = nil
      M.stale = true
      M.render()
    end
  end, 200)
end

-- Collects lines and highlights for the panel
local Builder = {}
Builder.__index = Builder

local function builder(width)
  return setmetatable({ lines = {}, hls = {}, meta = {}, width = width }, Builder)
end

function Builder:add(text, group, info)
  table.insert(self.lines, text)
  local row = #self.lines - 1

  if group and #text > 0 then
    table.insert(self.hls, { line = row, col = 0, end_col = #text, group = group, prio = 90 })
  end

  if info then
    self.meta[row + 1] = info
  end

  return row
end

-- Adds a pp document indented by `indent`, optionally colored as a whole with `group`
function Builder:pp(doc, indent, group, info)
  local depth = config.server.goals.maxDepth

  if ui.expand then
    depth = HUGE
  end

  local lines, hls = pp.render(doc, { width = self.width, max_depth = depth, indent = indent })
  local first = #self.lines

  for _, line in ipairs(lines) do
    self:add(line, group, info)
  end

  for _, hl in ipairs(hls) do
    table.insert(self.hls, { line = first + hl.line, col = hl.col, end_col = hl.end_col, group = hl.group, prio = 100 })
  end
end

function Builder:section(name, label)
  local arrow = '▾ '

  if ui.collapsed[name] then
    arrow = '▸ '
  end

  self:add(arrow .. label, 'RocqPanelSection', { kind = 'section', name = name })

  return not ui.collapsed[name]
end

-- One goal, foldable, with hypotheses, a line and the conclusion
function Builder:goal(goal, list, index, foldable)
  local k = key(list, index)
  local info = { kind = 'goal', key = k, goal = goal }

  if foldable then
    local open = ui.open[k] ~= false
    local arrow = '▾ '

    if not open then
      arrow = '▸ '
    end

    local title = arrow .. 'Goal ' .. index

    if goal.name and goal.name ~= vim.NIL then
      title = title .. ': ' .. goal.name
    end

    if ui.hidden_context[k] then
      title = title .. '  (context hidden)'
    end

    self:add(title, 'RocqGoalHeader', info)

    if not open then
      return
    end
  end

  if not ui.hidden_context[k] then
    for _, hyp in ipairs(goal.hypotheses or {}) do
      self:pp(hyp, 2, nil, info)
    end
  end

  local rule = math.max(8, math.min(self.width - 4, 60))
  self:add('  ' .. string.rep('─', rule), 'RocqGoalSeparator', info)
  self:pp(goal.goal, 2, nil, info)
  self:add('', nil, info)
end

function Builder:goal_list(goals, list, foldable)
  for i, goal in ipairs(goals) do
    self:goal(goal, list, i, foldable)
  end
end

function Builder:tabs()
  local proof = M.pv.proof
  local parts = {}
  local ranges = {}
  local col = 1
  local hls = {}

  for i, tab in ipairs(TABS) do
    local label = ' ' .. tab.label .. ' ' .. #(proof[tab.field] or {}) .. ' '
    table.insert(parts, label)
    local group = 'RocqTab'

    if i == ui.tab then
      group = 'RocqTabActive'
    end

    table.insert(hls, { col = col, end_col = col + #label, group = group })
    table.insert(ranges, { from = col, to = col + #label, tab = i })
    col = col + #label + 1
  end

  local row = self:add(' ' .. table.concat(parts, ' '), nil, { kind = 'tabs', ranges = ranges })

  for _, hl in ipairs(hls) do
    table.insert(self.hls, { line = row, col = hl.col, end_col = hl.end_col, group = hl.group, prio = 100 })
  end

  self:add('')
end

function Builder:goal_tabs(goals)
  local parts = {}
  local ranges = {}
  local hls = {}
  local col = 2

  for i in ipairs(goals) do
    local label = ' Goal ' .. i .. ' '
    local group = 'RocqTab'

    if i == ui.goal_tab then
      group = 'RocqTabActive'
    end

    table.insert(parts, label)
    table.insert(hls, { col = col, end_col = col + #label, group = group })
    table.insert(ranges, { from = col, to = col + #label, goal = i })
    col = col + #label + 1
  end

  local row = self:add('  ' .. table.concat(parts, ' '), nil, { kind = 'goal_tabs', ranges = ranges })

  for _, hl in ipairs(hls) do
    table.insert(self.hls, { line = row, col = hl.col, end_col = hl.end_col, group = hl.group, prio = 100 })
  end

  self:add('')
end

function Builder:proof()
  if not self:section('proof', 'Proof') then
    return
  end

  if M.stale then
    self:add('  The file changed since these goals. Step to see them again.', 'RocqPanelEmpty')
    self:add('')
    return
  end

  if not M.pv or M.pv.proof == nil or M.pv.proof == vim.NIL then
    self:add('  Not in proof mode', 'RocqPanelEmpty')
    self:add('')
    return
  end

  local proof = M.pv.proof
  self:tabs()
  local tab = TABS[ui.tab]
  local goals = proof[tab.field] or {}

  if #goals == 0 then
    local unfocused = proof.unfocusedGoals or {}

    if tab.key == 'main' and #unfocused > 0 then
      self:add('  The subproof is complete.', 'RocqPanelEmpty')
      self:add('  Next unfocused goals (focus with bullet):', 'RocqPanelHint')
      self:add('')
      self:goal_list(unfocused, 'unfocused', true)
    else
      self:add('  ' .. tab.empty, 'RocqPanelEmpty')
      self:add('')
    end

    return
  end

  if config.server.goals.display == 'Tabs' and #goals > 1 then
    ui.goal_tab = math.min(ui.goal_tab, #goals)
    self:goal_tabs(goals)
    self:goal(goals[ui.goal_tab], tab.key, ui.goal_tab, false)
    return
  end

  self:goal_list(goals, tab.key, true)
end

function Builder:messages()
  if not self:section('messages', 'Messages') then
    return
  end

  local messages = M.pv and M.pv.messages or {}

  if messages == vim.NIL then
    messages = {}
  end

  for _, message in ipairs(messages) do
    local severity, doc = message[1], message[2]

    if type(message) == 'table' and message.message then
      severity, doc = message.level, message.message
    end

    self:pp(doc, 1, SEVERITY[severity], { kind = 'message', doc = doc })
  end
end

function M.render()
  local buf = M.buf

  if not (buf and vim.api.nvim_buf_is_valid(buf)) then
    return
  end

  local width = 80
  local win = M.win()

  if win then
    width = math.max(20, vim.api.nvim_win_get_width(win) - 1)
  end

  local b = builder(width)
  b:proof()
  b:messages()
  meta = b.meta
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, b.lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)

  for _, hl in ipairs(b.hls) do
    pcall(vim.api.nvim_buf_set_extmark, buf, ns, hl.line, hl.col, {
      end_col = hl.end_col,
      hl_group = hl.group,
      priority = hl.prio,
    })
  end
end

-- Plain text of a goal, for yanking
local function goal_text(goal)
  local out = {}

  for _, hyp in ipairs(goal.hypotheses or {}) do
    table.insert(out, pp.to_string(hyp))
  end

  table.insert(out, '============================')
  table.insert(out, pp.to_string(goal.goal))

  return table.concat(out, '\n')
end

local function info_at_cursor()
  return meta[vim.api.nvim_win_get_cursor(0)[1]]
end

function M.activate()
  local info = info_at_cursor()

  if not info then
    return
  end

  if info.kind == 'section' then
    ui.collapsed[info.name] = not ui.collapsed[info.name]
  elseif info.kind == 'goal' then
    ui.open[info.key] = ui.open[info.key] == false
  elseif info.kind == 'tabs' or info.kind == 'goal_tabs' then
    local col = vim.api.nvim_win_get_cursor(0)[2]

    for _, r in ipairs(info.ranges) do
      if col >= r.from and col < r.to then
        if r.tab then
          ui.tab = r.tab
        else
          ui.goal_tab = r.goal
        end
      end
    end
  end

  M.render()
end

function M.toggle_context()
  local info = info_at_cursor()

  if info and info.kind == 'goal' then
    ui.hidden_context[info.key] = not ui.hidden_context[info.key]
    M.render()
  end
end

function M.set_all_open(open)
  if not (M.pv and M.pv.proof and M.pv.proof ~= vim.NIL) then
    return
  end

  for _, tab in ipairs(TABS) do
    for i in ipairs(M.pv.proof[tab.field] or {}) do
      ui.open[key(tab.key, i)] = open
    end
  end

  for i in ipairs(M.pv.proof.unfocusedGoals or {}) do
    ui.open[key('unfocused', i)] = open
  end

  M.render()
end

function M.toggle_all_context()
  local any_hidden = next(ui.hidden_context) ~= nil
  ui.hidden_context = {}

  if not any_hidden and M.pv and M.pv.proof and M.pv.proof ~= vim.NIL then
    for _, tab in ipairs(TABS) do
      for i in ipairs(M.pv.proof[tab.field] or {}) do
        ui.hidden_context[key(tab.key, i)] = true
      end
    end
  end

  M.render()
end

function M.cycle_tab(delta)
  ui.tab = (ui.tab - 1 + delta) % #TABS + 1
  M.render()
end

function M.next_goal(delta)
  if config.server.goals.display == 'Tabs' then
    local goals = M.pv and M.pv.proof and M.pv.proof ~= vim.NIL and M.pv.proof[TABS[ui.tab].field] or {}

    if #goals > 0 then
      ui.goal_tab = (ui.goal_tab - 1 + delta) % #goals + 1
      M.render()
    end

    return
  end

  local row = vim.api.nvim_win_get_cursor(0)[1]
  local count = vim.api.nvim_buf_line_count(0)
  local r = row + delta

  while r >= 1 and r <= count do
    local info = meta[r]

    if info and info.kind == 'goal' and (meta[r - 1] == nil or meta[r - 1].key ~= info.key) then
      vim.api.nvim_win_set_cursor(0, { r, 0 })
      return
    end

    r = r + delta
  end
end

function M.toggle_expand()
  ui.expand = not ui.expand
  M.render()
end

function M.change_depth(delta)
  local goals = config.server.goals
  goals.maxDepth = math.max(1, goals.maxDepth + delta)
  require('rocq-tools.settings').save()
  require('rocq-tools.lsp').push_settings()
  util.notify('Max depth ' .. goals.maxDepth)
  M.render()
end

function M.yank()
  local info = info_at_cursor()
  local text

  if info and info.kind == 'goal' then
    text = goal_text(info.goal)
  elseif info and info.kind == 'message' then
    text = pp.to_string(info.doc)
  end

  if text then
    vim.fn.setreg(vim.v.register, text)
    util.notify('Yanked')
  end
end

M.HELP = {
  'Rocq Goals',
  '',
  '<CR> / za / o   fold or unfold the section or goal, pick a tab',
  "c               show or hide the goal's hypotheses",
  'C               show or hide all hypotheses',
  'zM / zR         fold / unfold all goals',
  '<Tab> <S-Tab>   Main / Shelved / Given up',
  ']g [g           next / previous goal',
  'E               show [...] in full',
  '+ / -           more / less depth before [...]',
  'y               yank the goal or message',
  's               settings',
  '<M-Down> <M-Up> <M-Right> <M-End>   step in the source buffer',
  'q               close',
}

function M.help()
  require('rocq-tools.float').show { title = 'Help', lines = M.HELP }
end

function M.set_keymaps(buf)
  local map = function(lhs, fn, desc)
    vim.keymap.set('n', lhs, fn, { buf = buf, nowait = true, desc = 'Rocq: ' .. desc })
  end

  map('<CR>', M.activate, 'Fold / unfold')
  map('za', M.activate, 'Fold / unfold')
  map('o', M.activate, 'Fold / unfold')
  map('<2-LeftMouse>', M.activate, 'Fold / unfold')
  map('c', M.toggle_context, 'Toggle hypotheses')
  map('C', M.toggle_all_context, 'Toggle all hypotheses')
  map('zM', function()
    M.set_all_open(false)
  end, 'Fold all goals')
  map('zR', function()
    M.set_all_open(true)
  end, 'Unfold all goals')
  map('<Tab>', function()
    M.cycle_tab(1)
  end, 'Next tab')
  map('<S-Tab>', function()
    M.cycle_tab(-1)
  end, 'Previous tab')
  map(']g', function()
    M.next_goal(1)
  end, 'Next goal')
  map('[g', function()
    M.next_goal(-1)
  end, 'Previous goal')
  map('E', M.toggle_expand, 'Expand [...]')
  map('+', function()
    M.change_depth(1)
  end, 'More depth')
  map('-', function()
    M.change_depth(-1)
  end, 'Less depth')
  map('y', M.yank, 'Yank goal')
  map('s', function()
    require('rocq-tools.settings').menu()
  end, 'Settings')
  map('?', M.help, 'Help')
  map('q', M.close, 'Close')
  require('rocq-tools.commands').buffer_keymaps(buf, true)
end

return M
