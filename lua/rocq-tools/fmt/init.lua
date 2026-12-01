---@mod rocq-tools.fmt Rocq formatter
---
---@brief [[
---A formatter for Rocq written in Lua.
---
---It changes only whitespace and line breaks, never a token.
---
---Every result is checked before it's used.
---
---The code tokens must come out the same and in the same order.
---
---Comments must too, apart from their indentation and trailing spaces.
---
---Two tokens that touched may only part where |rocq-tools.fmt.layout| allows it, so `%nat`, `?p` or `<{` stay whole.
---
---If a check fails the buffer is left alone.
---@brief ]]

local lexer = require('rocq-tools.fmt.lexer')
local units = require('rocq-tools.fmt.units')
local layout = require('rocq-tools.fmt.layout')

local M = {}

---A comment with its indentation and trailing spaces taken out.
---Moving a comment changes those and nothing else.
---@param text string
---@return string
local function comment_shape(text)
  return (text:gsub('[ \t]+\n', '\n'):gsub('\n[ \t]+', '\n'))
end

---Checks `out` keeps every token of `tokens`.
---@param tokens rocq-tools.fmt.Token[]
---@param out string
---@return string|nil err
function M.verify(tokens, out)
  local after = lexer.lex(out)

  if #after ~= #tokens then
    return ('token count changed from %d to %d'):format(#tokens, #after)
  end

  for i, t in ipairs(tokens) do
    local u = after[i]
    local same = u.text == t.text

    if not same and t.kind == 'comment' and u.kind == 'comment' then
      same = comment_shape(u.text) == comment_shape(t.text)
    end

    if not same or u.kind ~= t.kind then
      return ('token %d changed from %q to %q'):format(i, t.text, u.text)
    end

    -- Two tokens that touched still touch, unless the layout rules say they can part.
    if i > 1 and not t.ws and u.ws and not layout.can_split(tokens[i - 1], t) then
      return ('a space went in before %q'):format(t.text)
    end
  end
end

---Formats Rocq source.
---@param text string
---@param opts? { width?: integer, indent?: integer }
---@return string|nil formatted
---@return string|nil err
function M.format(text, opts)
  opts = opts or {}
  local tokens = lexer.lex(text)

  if #tokens == 0 then
    return '', nil
  end

  local out = layout.render(text, tokens, units.split(tokens), {
    width = opts.width or 80,
    indent = opts.indent or 2,
  })

  local err = M.verify(tokens, out)

  if err then
    return nil, err
  end

  return out, nil
end

---Line edits that turn `old` into `new`, as LSP text edits on whole lines.
---@param old string[]
---@param new string[]
---@return lsp.TextEdit[]
function M.edits(old, new)
  local a = table.concat(old, '\n') .. '\n'
  local b = table.concat(new, '\n') .. '\n'
  local hunks = vim.text.diff(a, b, { result_type = 'indices', algorithm = 'histogram' })

  ---@cast hunks integer[][]

  local edits = {}

  for _, h in ipairs(hunks) do
    local start_a, count_a, start_b, count_b = h[1], h[2], h[3], h[4]
    local text = {}

    for k = start_b, start_b + count_b - 1 do
      text[#text + 1] = new[k] .. '\n'
    end

    -- An insertion after line start_a, or a replacement of lines start_a .. start_a + count_a - 1.
    local first = count_a == 0 and start_a or start_a - 1
    edits[#edits + 1] = {
      range = { start = { line = first, character = 0 }, ['end'] = { line = first + count_a, character = 0 } },
      newText = table.concat(text),
    }
  end

  return edits
end

---Edits that format `buf`, or only lines `first` to `last` of it, 0-based and inclusive.
---The whole file is formatted either way, and only edits inside the range are kept.
---@param buf integer
---@param first? integer
---@param last? integer
---@return lsp.TextEdit[]
function M.buffer_edits(buf, first, last)
  local config = require('rocq-tools.config.internal')
  local old = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local out, err = M.format(table.concat(old, '\n'), { width = config.format.width })

  if not out then
    require('rocq-tools.util').notify('Not formatted, the result would change the code: ' .. err, vim.log.levels.WARN)
    return {}
  end

  local new = vim.split(out, '\n', { plain = true })

  if new[#new] == '' then
    table.remove(new)
  end

  local edits = M.edits(old, new)

  if not first then
    return edits
  end

  return vim.tbl_filter(function(edit)
    return edit.range.start.line <= last and edit.range['end'].line >= first
  end, edits)
end

return M
