---@mod rocq-tools.definition go to definition in the same file
---
---@brief [[
---vsrocqtop only jumps to names that come from other files.
---
---For a name defined in the open file it answers nothing.
---
---This finds those names in the document symbols vsrocqtop sends.
---@brief ]]

local util = require('rocq-tools.util')

local M = {}

---@param symbols table[] DocumentSymbol or SymbolInformation
---@param name string
---@return table|nil
local function find_symbol(symbols, name)
  for _, sym in ipairs(symbols or {}) do
    if sym.name == name then
      return sym
    end

    local child = find_symbol(sym.children, name)

    if child then
      return child
    end
  end
end

---Where `name` is defined in `buf`, as LSP locations.
---@param buf integer
---@param position lsp.Position
---@param callback fun(locations: lsp.Location[]|nil)
function M.locations(buf, position, callback)
  local client = require('rocq-tools.lsp').client(buf)

  if not client then
    callback(nil)
    return
  end

  local row, col = util.to_byte(buf, position, client.offset_encoding)
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''

  local word = util.word_at(line, col, true)

  if not word then
    callback(nil)
    return
  end

  -- A qualified use like Basics.negb matches a local negb.
  local name = word:match('([^%.]+)$') or word
  local uri = vim.uri_from_bufnr(buf)

  ---@diagnostic disable-next-line: param-type-mismatch
  client:request('textDocument/documentSymbol', { textDocument = { uri = uri } }, function(err, symbols)
    if err or not symbols then
      callback(nil)
      return
    end

    local sym = find_symbol(symbols, name)
    if not sym then
      callback(nil)
      return
    end

    local range = sym.selectionRange or sym.range or (sym.location and sym.location.range)
    local first, last = range.start.line, range['end'].line
    local lines = vim.api.nvim_buf_get_lines(buf, first, last + 1, false)

    for i, text in ipairs(lines) do
      local s = util.find_word(text, name)
      if s then
        local r = first + i - 1
        local start = util.to_lsp(buf, r, s - 1, client.offset_encoding)
        local finish = util.to_lsp(buf, r, s - 1 + #name, client.offset_encoding)
        callback { { uri = uri, range = { start = start, ['end'] = finish } } }
        return
      end
    end

    callback { { uri = uri, range = range } }
  end, buf)
end

return M
