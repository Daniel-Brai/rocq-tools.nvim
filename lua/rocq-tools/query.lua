---@mod rocq-tools.query queries
---
---@brief [[
---Search opens a live Telescope picker.
---
---Results stream in as you type and the preview shows the statement.
---
---An empty search says why, like a file that isn't checked as far as the cursor.
---
---About, Check, Locate and Print answer in a float in the middle of the screen.
---
---`:Rocq queries` lists earlier answers.
---
---Search results show in a float when Telescope isn't installed.
---@brief ]]

local float = require('rocq-tools.float')
local pp = require('rocq-tools.pp')
local util = require('rocq-tools.util')

local M = {}

---@alias rocq-tools.QueryKind 'search'|'about'|'check'|'locate'|'print'

---@type rocq-tools.QueryKind[]
M.KINDS = { 'search', 'about', 'check', 'locate', 'print' }

---@type { kind: string, pattern: string, statement?: table, error?: string, results?: table[] }[]
M.history = {}

-- The running search, keyed by id.
local searches = {}
local next_id = 0

local function title(kind)
  return kind:sub(1, 1):upper() .. kind:sub(2)
end

local function remember(entry)
  table.insert(M.history, 1, entry)
  if #M.history > 100 then
    table.remove(M.history)
  end
end

local function float_width()
  return math.max(40, math.min(100, math.floor(vim.o.columns * 0.8) - 4))
end

-- Lines and highlights for a pp document
local function render(doc, width, indent)
  return pp.render(doc, { width = width, indent = indent or 0 })
end

local function show_answer(entry)
  local lines, hls

  if entry.error then
    lines = vim.split(entry.error, '\n')
    hls = {}

    for i, l in ipairs(lines) do
      table.insert(hls, { line = i - 1, col = 0, end_col = #l, group = 'RocqMessageError' })
    end
  else
    lines, hls = render(entry.statement, float_width())
  end

  float.show {
    title = title(entry.kind) .. ': ' .. entry.pattern,
    lines = lines,
    hls = hls,
    yank = table.concat(lines, '\n'),
  }
end

---Runs a query.
---
---About, Check, Locate and Print answer in a float and Search opens the picker.
---@param kind rocq-tools.QueryKind
---@param pattern string
---@param origin? { buf: integer, row: integer, col: integer }
function M.run(kind, pattern, origin)
  if pattern == nil or pattern == '' then
    return
  end

  if kind == 'search' then
    return M.search(pattern, origin)
  end

  require('rocq-tools.lsp').query(kind, pattern, nil, function(err, result)
    vim.schedule(function()
      local entry = { kind = kind, pattern = pattern }
      if err then
        entry.error = err.message
      else
        entry.statement = result
      end
      remember(entry)
      show_answer(entry)
    end)
  end, origin)
end

---Handles one `prover/searchResult` of a running search.
function M.search_result(result)
  local search = searches[result.id]

  if not search then
    return
  end

  local item = { name = result.name, statement = result.statement }
  table.insert(search.results, item)

  if search.on_result then
    search.on_result(item)
  end
end

---Starts a search.
---
---Results go to `on_result` as they arrive.
---@return table|nil search { id, pattern, results }
local function start_search(pattern, origin, on_result, on_done)
  next_id = next_id + 1
  local id = 'nvim-search-' .. next_id
  local search = { id = id, pattern = pattern, results = {}, on_result = on_result }

  searches = { [id] = search } -- older searches stop updating
  local sent = require('rocq-tools.lsp').query('search', pattern, id, function(err)
    vim.schedule(function()
      if err and not on_done then
        util.notify('Search: ' .. err.message, vim.log.levels.ERROR)
      end

      -- Results come as notifications that can trail the reply a little
      if on_done then
        vim.defer_fn(function()
          if searches[id] then
            on_done(err)
          end
        end, 400)
      end
    end)
  end, origin)

  if not sent then
    return nil
  end

  remember { kind = 'search', pattern = pattern, results = search.results }

  return search
end

local function flat(doc)
  return (pp.to_string(doc):gsub('%s+', ' '))
end

local function insert_at(origin, text)
  if not (origin and vim.api.nvim_buf_is_valid(origin.buf)) then
    return
  end
  vim.api.nvim_buf_set_text(origin.buf, origin.row, origin.col, origin.row, origin.col, { text })
end

local function copy(text)
  vim.fn.setreg('"', text)

  if vim.fn.has('clipboard') == 1 then
    pcall(vim.fn.setreg, '+', text)
  end

  util.notify('Copied ' .. text)
end

-- The last line the server has checked in `buf`, 0-based, or -1
local function checked_line(buf)
  local done = require('rocq-tools.highlights').checked_end(buf)
  return done and done.line or -1
end

---Why a search found nothing, as short lines for the picker or float.
---@param origin? { buf: integer, row: integer }
---@param err? lsp.ResponseError
---@return string[]
function M.empty_reasons(origin, err)
  if err then
    return { 'Search failed: ' .. err.message }
  end

  local lines = { 'No results.' }

  if origin and vim.api.nvim_buf_is_valid(origin.buf) then
    local last = checked_line(origin.buf)

    if last < origin.row then
      if last < 0 then
        table.insert(lines, 'Nothing is checked yet, so your imports and definitions are not loaded.')
      else
        table.insert(lines, 'Rocq has only checked up to line ' .. (last + 1) .. '.')
      end
      table.insert(lines, 'Check up to the cursor first, then search again.')
    end
  end

  table.insert(lines, 'Patterns go in parentheses, like (_ ++ []). Names in quotes, like "app_nil".')

  return lines
end

-- Search without Telescope shows the results so far in a float.
local function search_float(pattern, origin)
  local search = start_search(pattern, origin)

  if not search then
    return
  end

  vim.defer_fn(function()
    local lines, hls = {}, {}
    for _, r in ipairs(search.results) do
      local name = flat(r.name)
      table.insert(hls, { line = #lines, col = 0, end_col = #name, group = 'RocqQueryName' })
      table.insert(lines, name)
      local sl, shl = render(r.statement, float_width(), 4)
      for _, h in ipairs(shl) do
        h.line = h.line + #lines
        table.insert(hls, h)
      end
      vim.list_extend(lines, sl)
    end
    if #lines == 0 then
      lines = M.empty_reasons(origin)
    end
    float.show { title = 'Search: ' .. pattern, lines = lines, hls = hls }
  end, 1000)
end

local function has_telescope()
  return pcall(require, 'telescope.pickers')
end

local function entry_maker(item)
  if item.note then
    return {
      value = item,
      ordinal = '',
      display = function()
        return item.note, { { { 0, #item.note }, 'Comment' } }
      end,
    }
  end

  local name = flat(item.name)
  local statement = flat(item.statement)

  return {
    value = item,
    ordinal = name,
    name = name,
    display = function()
      local text = name .. '  ' .. statement
      return text, { { { 0, #name }, 'RocqQueryName' }, { { #name + 2, #text }, 'Comment' } }
    end,
  }
end

local function previewer()
  local previewers = require('telescope.previewers')
  local preview_ns = vim.api.nvim_create_namespace('rocq.query.preview')

  return previewers.new_buffer_previewer {
    title = 'Statement',
    define_preview = function(self, entry)
      local buf = self.state.bufnr
      if entry.value.note then
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, {})
        return
      end
      local width = 80
      if self.state.winid and vim.api.nvim_win_is_valid(self.state.winid) then
        width = vim.api.nvim_win_get_width(self.state.winid) - 2
      end
      local lines = { entry.name, '' }
      local hls = { { line = 0, col = 0, end_col = #entry.name, group = 'RocqQueryName' } }
      local sl, shl = render(entry.value.statement, width, 2)
      for _, h in ipairs(shl) do
        h.line = h.line + 2
        table.insert(hls, h)
      end
      vim.list_extend(lines, sl)
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
      vim.api.nvim_buf_clear_namespace(buf, preview_ns, 0, -1)
      for _, h in ipairs(hls) do
        pcall(vim.api.nvim_buf_set_extmark, buf, preview_ns, h.line, h.col, { end_col = h.end_col, hl_group = h.group })
      end
    end,
  }
end

---Opens the live search picker.
---@param default? string text to start with (default: the word under the cursor)
---@param origin? { buf: integer, row: integer, col: integer }
function M.search(default, origin)
  origin = origin or require('rocq-tools.lsp').origin()

  if default == nil then
    default = util.cword()
  end

  if not has_telescope() then
    vim.ui.input({ prompt = 'Search: ', default = default }, function(input)
      if input and input ~= '' then
        search_float(input, origin)
      end
    end)

    return
  end

  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local sorters = require('telescope.sorters')
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')

  local picker
  local results = {}
  local last_pattern
  local refresh_pending = false
  local debounce = assert(vim.uv.new_timer())

  local function finder()
    return finders.new_table { results = vim.list_slice(results, 1, #results), entry_maker = entry_maker }
  end

  local function refresh()
    if refresh_pending then
      return
    end

    refresh_pending = true
    vim.defer_fn(function()
      refresh_pending = false
      if picker and not picker.closed then
        picker:refresh(finder(), { reset_prompt = false })
      end
    end, 80)
  end

  local function launch(pattern)
    results = {}

    if pattern == '' then
      searches = {}
      refresh()
      return
    end

    start_search(pattern, origin, function(item)
      table.insert(results, item)
      refresh()
    end, function(err)
      if #results == 0 then
        for _, note in ipairs(M.empty_reasons(origin, err)) do
          table.insert(results, { note = note })
        end
        refresh()
      end
    end)

    refresh()
  end

  local function selected_name()
    local entry = action_state.get_selected_entry()
    return entry and entry.name
  end

  local results_title = 'Results'
  local last = origin and checked_line(origin.buf) or -1

  if origin and last < origin.row then
    results_title = last < 0 and 'Results · nothing checked yet' or ('Results · checked to line ' .. (last + 1))
  end

  -- Runs another query about the selected result.
  ---@param kind rocq-tools.QueryKind
  local function query_selected(kind)
    return function(prompt_buf)
      local name = selected_name()
      actions.close(prompt_buf)

      if name then
        M.run(kind, name, origin)
      end
    end
  end

  picker = pickers.new({
    layout_strategy = 'horizontal',
    layout_config = { width = 0.9, height = 0.8, preview_width = 0.5 },
    default_text = default,
  }, {
    prompt_title = 'Rocq Search',
    results_title = results_title,
    finder = finder(),
    sorter = sorters.empty(),
    previewer = previewer(),
    on_input_filter_cb = function(prompt)
      if prompt ~= last_pattern then
        last_pattern = prompt
        debounce:stop()
        debounce:start(
          250,
          0,
          vim.schedule_wrap(function()
            launch(prompt)
          end)
        )
      end
      return { prompt = '' }
    end,
    attach_mappings = function(prompt_buf, map)
      actions.select_default:replace(function()
        local name = selected_name()
        actions.close(prompt_buf)
        if name then
          copy(name)
        end
      end)
      local function insert()
        local name = selected_name()
        actions.close(prompt_buf)
        if name then
          insert_at(origin, name)
        end
      end
      for _, mode in ipairs { 'i', 'n' } do
        map(mode, '<C-y>', insert, { desc = 'Insert at cursor' })
        map(mode, '<C-p>', query_selected('print'), { desc = 'Print' })
        map(mode, '<C-a>', query_selected('about'), { desc = 'About' })
        map(mode, '<C-l>', query_selected('locate'), { desc = 'Locate' })
        map(mode, '<C-t>', query_selected('check'), { desc = 'Check' })
      end
      actions.close:enhance {
        post = function()
          debounce:stop()
          searches = {}
        end,
      }
      return true
    end,
  })
  picker:find()
end

---Asks for the pattern and runs the query.
---
---The selection or the word under the cursor fills it in.
---@param kind rocq-tools.QueryKind
---@param default? string
function M.prompt(kind, default)
  local origin = require('rocq-tools.lsp').origin()

  if default == nil then
    default = util.cword()
  end

  if kind == 'search' then
    return M.search(default, origin)
  end

  vim.ui.input({ prompt = title(kind) .. ': ', default = default }, function(input)
    if input and input ~= '' then
      M.run(kind, input, origin)
    end
  end)
end

---Picks the kind of query and asks for the pattern.
function M.prompt_any()
  local origin = require('rocq-tools.lsp').origin()
  vim.ui.select(M.KINDS, { prompt = 'Rocq query', format_item = title }, function(kind)
    if not kind then
      return
    end
    if kind == 'search' then
      return M.search('', origin)
    end
    vim.ui.input({ prompt = title(kind) .. ': ', default = util.cword() }, function(input)
      if input and input ~= '' then
        M.run(kind, input, origin)
      end
    end)
  end)
end

local function history_text(entry)
  if entry.error then
    return entry.error
  end

  if entry.statement then
    return pp.to_string(entry.statement)
  end

  local out = {}

  for _, r in ipairs(entry.results or {}) do
    table.insert(out, flat(r.name) .. ' : ' .. flat(r.statement))
  end

  return table.concat(out, '\n')
end

---Earlier queries and their answers.
---
---<CR> shows an answer again and reruns a search.
function M.pick_history()
  if #M.history == 0 then
    util.notify('No queries yet')
    return
  end

  local function open(entry)
    if entry.kind == 'search' then
      M.search(entry.pattern)
    else
      show_answer(entry)
    end
  end

  if not has_telescope() then
    vim.ui.select(M.history, {
      prompt = 'Rocq queries',
      format_item = function(e)
        return title(e.kind) .. ': ' .. e.pattern
      end,
    }, function(entry)
      if entry then
        open(entry)
      end
    end)

    return
  end

  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local conf = require('telescope.config').values
  local previewers = require('telescope.previewers')
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')

  pickers
    .new({}, {
      prompt_title = 'Rocq Queries',
      finder = finders.new_table {
        results = M.history,
        entry_maker = function(e)
          local label = title(e.kind) .. ': ' .. e.pattern
          return { value = e, ordinal = label, display = label }
        end,
      },
      sorter = conf.generic_sorter {},
      previewer = previewers.new_buffer_previewer {
        title = 'Answer',
        define_preview = function(self, entry)
          vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, vim.split(history_text(entry.value), '\n'))
        end,
      },
      attach_mappings = function(prompt_buf)
        actions.select_default:replace(function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_buf)
          if entry then
            open(entry.value)
          end
        end)
        return true
      end,
    })
    :find()
end

return M
