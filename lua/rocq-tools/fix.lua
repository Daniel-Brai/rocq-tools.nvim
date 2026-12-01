---@mod rocq-tools.fix quick fixes
---
---@brief [[
---vsrocqtop puts suggested replacements on its diagnostics but has no code action support.
---A small in-process server serves them as code actions.
---
---That way |vim.lsp.buf.code_action()| lists them.
---@brief ]]

local M = {}

M.NAME = 'rocq-quickfix'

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

local function actions_for(buf, range)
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

local function server()
  return function(dispatchers)
    local closing = false
    return {
      request = function(method, params, callback)
        if method == 'initialize' then
          callback(nil, { capabilities = { codeActionProvider = true } })
        elseif method == 'textDocument/codeAction' then
          local buf = vim.uri_to_bufnr(params.textDocument.uri)
          callback(nil, actions_for(buf, params.range))
        elseif method == 'shutdown' then
          callback(nil, nil)
        else
          callback(nil, nil)
        end
        return true
      end,
      notify = function(method)
        if method == 'exit' then
          dispatchers.on_exit(0, 15)
        end
      end,
      is_closing = function()
        return closing
      end,
      terminate = function()
        closing = true
      end,
    }
  end
end

function M.enable()
  if M.enabled then
    return
  end
  M.enabled = true

  vim.lsp.config(M.NAME, { cmd = server(), filetypes = { 'rocq' } })
  vim.lsp.enable(M.NAME)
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
