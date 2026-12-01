---@mod rocq-tools.fix quick fixes
---
---@brief [[
---vsrocqtop puts suggested replacements on its diagnostics but has no code action support.
---
---|rocq-tools.helper| serves them as code actions, so |vim.lsp.buf.code_action()| lists them.
---@brief ]]

local M = {}

local function diagnostics_at(buf, row)
  local out = {}

  for _, d in ipairs(vim.diagnostic.get(buf, { lnum = row })) do
    local lsp = d.user_data and d.user_data.lsp
    if lsp and lsp.code == 'quickfix-replace' and type(lsp.data) == 'table' then
      table.insert(out, lsp)
    end
  end

  return out
end

---Code actions for the quick fixes in `range`.
---@param buf integer
---@param range lsp.Range
---@return lsp.CodeAction[]
function M.actions_for(buf, range)
  local uri = vim.uri_from_bufnr(buf)
  local actions = {}

  for row = range.start.line, range['end'].line do
    for _, d in ipairs(diagnostics_at(buf, row)) do
      for _, fix in ipairs(d.data) do
        table.insert(actions, {
          title = fix.text,
          kind = 'quickfix',
          diagnostics = { d },
          edit = { changes = { [uri] = { { range = fix.range or d.range, newText = fix.text } } } },
        })
      end
    end
  end

  return actions
end

---Quick fixes on the cursor line.
function M.pick()
  vim.lsp.buf.code_action {
    filter = function(action)
      return action.kind == 'quickfix'
    end,
  }
end

return M
