---@mod rocq-tools.float floating window
---
---@brief [[
---A centered float for query answers and help.
---
---`q` closes it and `y` copies its text.
---@brief ]]

local M = {}

local ns = vim.api.nvim_create_namespace('rocq.float')

---@class rocq.FloatOpts
---@field title string
---@field lines string[]
---@field hls? { line: integer, col: integer, end_col: integer, group: string }[]
---@field filetype? string
---@field yank? string text `y` copies

---@param opts rocq.FloatOpts
---@return integer win
---@return integer buf
function M.show(opts)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, opts.lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = 'wipe'

  if opts.filetype then
    vim.bo[buf].filetype = opts.filetype
  end

  for _, hl in ipairs(opts.hls or {}) do
    pcall(vim.api.nvim_buf_set_extmark, buf, ns, hl.line, hl.col, { end_col = hl.end_col, hl_group = hl.group })
  end

  -- Wide enough for the title and the longest line, within the editor.
  local width = vim.fn.strdisplaywidth(opts.title) + 4
  for _, l in ipairs(opts.lines) do
    width = math.max(width, vim.fn.strdisplaywidth(l))
  end
  width = math.min(width + 2, math.floor(vim.o.columns * 0.8))
  local height = math.max(1, math.min(#opts.lines, math.floor(vim.o.lines * 0.7)))

  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.floor((vim.o.columns - width) / 2),
    border = 'rounded',
    style = 'minimal',
    title = ' ' .. opts.title .. ' ',
    title_pos = 'center',
    footer = ' q close · y copy ',
    footer_pos = 'right',
  })
  vim.wo[win].wrap = true
  vim.wo[win].breakindent = true

  local function close()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end

  local map = function(lhs, fn)
    vim.keymap.set('n', lhs, fn, { buf = buf, nowait = true })
  end

  map('q', close)
  map('<Esc>', close)
  map('y', function()
    vim.fn.setreg(vim.v.register, opts.yank or table.concat(opts.lines, '\n'))
    vim.notify('Copied', vim.log.levels.INFO, { title = 'Rocq' })
  end)

  vim.api.nvim_create_autocmd('WinLeave', { buf = buf, once = true, callback = close })

  return win, buf
end

return M
