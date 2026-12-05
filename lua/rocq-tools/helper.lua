---@mod rocq-tools.helper in-process language server
---
---@brief [[
---A small language server that runs inside Neovim next to vsrocqtop.
---
---It serves what vsrocqtop leaves to its editor.
---
---Code actions come from the quick fixes on vsrocqtop's diagnostics.
---
---Hover explains keywords, notations, binders and hypotheses, see |rocq-tools.hover|.
---
---Go to definition covers names defined in the open file.
---
---References, rename and workspace symbols come from the build's `.glob` files, see |rocq-tools.xref|.
---
---Formatting comes from |rocq-tools.fmt|.
---@brief ]]

local M = {}

M.NAME = 'rocq-tools'

-- LSP's RequestFailed
local FAILED = -32803

local CAPABILITIES = {
  codeActionProvider = true,
  hoverProvider = true,
  definitionProvider = true,
  referencesProvider = true,
  renameProvider = { prepareProvider = true },
  workspaceSymbolProvider = true,
  documentFormattingProvider = true,
  documentRangeFormattingProvider = true,
}

---@param method string
---@param params table
---@param callback fun(err: lsp.ResponseError|nil, result: any)
local function handle(method, params, callback)
  local uri = params.textDocument and params.textDocument.uri
  local buf = uri and vim.uri_to_bufnr(uri)

  if method == 'initialize' then
    callback(nil, { capabilities = CAPABILITIES })
  elseif method == 'textDocument/codeAction' then
    callback(nil, require('rocq-tools.fix').actions_for(buf, params.range))
  elseif method == 'textDocument/hover' then
    require('rocq-tools.hover').hover(buf, params.position, function(result)
      callback(nil, result)
    end)
  elseif method == 'textDocument/definition' then
    require('rocq-tools.definition').locations(buf, params.position, function(locations)
      callback(nil, locations)
    end)
  elseif method == 'textDocument/references' then
    local include = params.context and params.context.includeDeclaration
    callback(nil, require('rocq-tools.xref').references(uri, params.position, include))
  elseif method == 'textDocument/prepareRename' then
    local range, err = require('rocq-tools.xref').prepare_rename(uri, params.position)

    if err then
      callback({ code = FAILED, message = err }, nil)
    else
      callback(nil, range)
    end
  elseif method == 'textDocument/rename' then
    local edit, err = require('rocq-tools.xref').rename(uri, params.position, params.newName)

    if err then
      callback({ code = FAILED, message = err }, nil)
    else
      callback(nil, edit)
    end
  elseif method == 'workspace/symbol' then
    local target = require('rocq-tools.lsp').target_buf()
    local file = target and vim.uri_from_bufnr(target)
    callback(nil, require('rocq-tools.xref').workspace_symbols(file, params.query or ''))
  elseif method == 'textDocument/formatting' then
    callback(nil, require('rocq-tools.fmt').buffer_edits(buf))
  elseif method == 'textDocument/rangeFormatting' then
    local first, last = params.range.start.line, params.range['end'].line

    if params.range['end'].character == 0 and last > first then
      last = last - 1
    end

    callback(nil, require('rocq-tools.fmt').buffer_edits(buf, first, last))
  else
    callback(nil, nil)
  end
end

local function server()
  return function(dispatchers)
    local closing = false

    return {
      request = function(method, params, callback)
        local ok, err = pcall(handle, method, params, callback)
        if not ok then
          callback({ code = FAILED, message = tostring(err) }, nil)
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

return M
