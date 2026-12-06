---@mod rocq-tools.lsp vsrocqtop client
---
---@brief [[
---Registers vsrocqtop with |vim.lsp.config()| as `vsrocq` and handles its `prover/*` messages.
---
---It sends the stepping requests and the About, Check, Locate, Print and Search queries.
---
---Steps wait until vsrocqtop has read a file it just opened, since it drops the ones before.
---
---Queries run in the state at the end of the cursor's line.
---
---The plugin's fields win over other `vsrocq` configs, so the server attaches to rocq buffers.
---@brief ]]

local config = require('rocq-tools.config.internal')
local util = require('rocq-tools.util')

local M = {}

M.NAME = 'vsrocq'

---Debug messages from the server, shown by `:Rocq log`.
---@type string[]
M.log = {}

local function push_log(line)
  table.insert(M.log, os.date('%H:%M:%S ') .. line)

  if #M.log > 2000 then
    table.remove(M.log, 1)
  end
end

---@param buf? integer
---@return vim.lsp.Client|nil
function M.client(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  return vim.lsp.get_clients({ bufnr = buf, name = M.NAME })[1]
end

---@return vim.lsp.Client|nil
function M.any_client()
  return vim.lsp.get_clients({ name = M.NAME })[1]
end

-- Buffers vsrocqtop has read. It drops steps that come while it still parses a file it just opened.
local ready = {} ---@type table<string, boolean>
-- Steps waiting for that, keyed by uri
local waiting = {} ---@type table<string, fun()[]>
-- The buffer version the last highlights came in for. The server sends highlights once it has
-- read an edit, and since 2.5.1 it drops a step that comes while it still reads one.
local read_version = {} ---@type table<string, integer>

-- Longest wait for the server to read an edit before a step goes anyway, in ms
local EDIT_WAIT = 300
-- The server sends a few rounds of highlights while it reads an edit, a few ms apart.
-- It has read it once they stop for this long.
local EDIT_QUIET = 25
-- Counts highlights per uri, so a quiet spell can be told apart from a busy one.
local rounds = {} ---@type table<string, integer>

-- Sends the steps that waited for the server.
-- The first highlights can come before parsing ends, so when nothing has started a moment later
-- the server dropped them and they go again. An accepted step shows up as running at once.
local function flush(uri, tries)
  local queued = waiting[uri]
  waiting[uri] = nil

  if not queued then
    return
  end

  for _, fn in ipairs(queued) do
    fn()
  end

  tries = tries or 0

  if tries >= 10 then
    return
  end

  vim.defer_fn(function()
    if not require('rocq-tools.highlights').started(uri) and waiting[uri] == nil then
      waiting[uri] = queued
      flush(uri, tries + 1)
    end
  end, 300)
end

---@type table<string, lsp.Handler>
local handlers = {
  ['prover/updateHighlights'] = function(_, result)
    require('rocq-tools.highlights').update(result)
    require('rocq-tools.status').refresh()
    require('rocq-tools.goals').checked_changed(result.uri)

    local buf = util.buf_for_uri(result.uri)
    read_version[result.uri] = buf and vim.lsp.util.buf_versions[buf]

    if not ready[result.uri] then
      ready[result.uri] = true
      vim.schedule(function()
        flush(result.uri)
      end)
    elseif waiting[result.uri] then
      -- Steps that waited for an edit to be read go once the highlights stop.
      -- They don't need the retries for a new file.
      local uri = result.uri
      rounds[uri] = (rounds[uri] or 0) + 1
      local round = rounds[uri]

      vim.defer_fn(function()
        if rounds[uri] == round then
          flush(uri, math.huge)
        end
      end, EDIT_QUIET)
    end
  end,

  ['prover/proofView'] = function(_, result)
    require('rocq-tools.goals').show(result)
  end,

  ['prover/moveCursor'] = function(_, result, ctx)
    local proof = config.server.proof
    if not (proof.cursor.sticky or proof.mode == 1) then
      return
    end

    local buf = util.buf_for_uri(result.uri)
    if not buf then
      return
    end

    local client = vim.lsp.get_client_by_id(ctx.client_id)
    local enc = client and client.offset_encoding
    local row, col = util.to_byte(buf, result.range['end'], enc)
    for _, win in ipairs(util.wins_of(buf)) do
      pcall(vim.api.nvim_win_set_cursor, win, { row + 1, col })
    end
  end,

  ['prover/blockOnError'] = function(_, result)
    require('rocq-tools.highlights').flash_error(result.uri, result.range)
  end,

  ['prover/searchResult'] = function(_, result)
    require('rocq-tools.query').search_result(result)
  end,

  ['prover/debugMessage'] = function(_, result)
    push_log(tostring(result.message))
  end,
}

local function capabilities()
  local caps = vim.lsp.protocol.make_client_capabilities()

  local ok, cmp = pcall(require, 'cmp_nvim_lsp')

  if ok then
    caps = vim.tbl_deep_extend('force', caps, cmp.default_capabilities())
  end

  return caps
end

---Registers the `vsrocq` config and enables it for rocq buffers.
---
---Fields we don't set, like `on_attach`, can come from `vim.lsp.config('vsrocq', ...)`.
function M.enable()
  if M.enabled then
    return
  end

  M.enabled = true

  local ours = {
    cmd = config.cmd,
    filetypes = { 'rocq' },
    root_markers = config.root_markers,
    init_options = config.server,
    settings = { vsrocq = config.server },
    capabilities = capabilities(),
    handlers = handlers,
    -- Edits must reach the server before the next step command.
    flags = { debounce_text_changes = 0 },
    on_init = function(client)
      require('rocq-tools.compat').set_server(client.server_info)
      require('rocq-tools.status').on_init(client)
    end,
    on_exit = vim.schedule_wrap(function()
      ready = {}
      read_version = {}
      rounds = {}
      require('rocq-tools.compat').server = nil
      require('rocq-tools.highlights').clear_all()
      require('rocq-tools.status').refresh()
    end),
  }

  -- nvim-lspconfig ships a vsrocq config for the `coq` filetype.
  -- Our fields win so the server attaches to rocq buffers.
  local others = vim.lsp.config[M.NAME] or {}
  vim.lsp.config(M.NAME, vim.tbl_deep_extend('force', others, ours))

  local install = require('rocq-tools.install')
  install.activate()

  require('rocq-tools.compat').check_coq_only()

  if vim.fn.executable(config.cmd[1]) == 0 then
    install.offer()
    return
  end

  vim.lsp.enable(M.NAME)
end

function M.start()
  M.enabled = false
  M.enable()
end

function M.stop()
  vim.lsp.enable(M.NAME, false)
end

function M.restart()
  M.stop()

  vim.defer_fn(function()
    vim.lsp.enable(M.NAME)
  end, 500)
end

---Sends the current settings to every running server.
function M.push_settings()
  for _, client in ipairs(vim.lsp.get_clients { name = M.NAME }) do
    client.settings = { vsrocq = config.server }
    client:notify('workspace/didChangeConfiguration', { settings = config.server })
  end
end

---The rocq buffer to act on.
---
---That's the current buffer, or the one the goals panel belongs to, or one in a visible window.
---@return integer|nil
function M.target_buf()
  local buf = vim.api.nvim_get_current_buf()

  if util.is_rocq(buf) then
    return buf
  end

  local last = require('rocq-tools.goals').source_buf()

  if last and util.is_rocq(last) then
    return last
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local b = vim.api.nvim_win_get_buf(win)
    if util.is_rocq(b) then
      return b
    end
  end
end

---Sends one of vsrocqtop's own requests.
---
---The client's types only list standard LSP methods, so this is the one place that says otherwise.
---@param client vim.lsp.Client
---@param method string
---@param params table
---@param handler lsp.Handler
---@param buf integer
local function request(client, method, params, handler, buf)
  ---@diagnostic disable-next-line: param-type-mismatch
  client:request(method, params, handler, buf)
end

---@param buf integer
---@return lsp.VersionedTextDocumentIdentifier
local function versioned(buf)
  -- Same version the client sent in didOpen and didChange. It isn't changedtick.
  return { uri = vim.uri_from_bufnr(buf), version = vim.lsp.util.buf_versions[buf] }
end

---@param fn fun(client: vim.lsp.Client, buf: integer)
local function with_client(fn)
  local buf = M.target_buf()

  if not buf then
    util.notify('No Rocq buffer', vim.log.levels.WARN)
    return
  end

  local client = M.client(buf)

  if not client then
    util.notify('vsrocqtop is not running for this buffer', vim.log.levels.WARN)
    return
  end

  return fn(client, buf)
end

---Runs `fn` once vsrocqtop has read the buffer, right away when it has.
---
---Steps sent while the server is still starting or reading the file would be lost.
---@param fn fun(client: vim.lsp.Client, buf: integer)
local function when_ready(fn)
  local buf = M.target_buf()

  if not buf then
    util.notify('No Rocq buffer', vim.log.levels.WARN)
    return
  end

  local uri = vim.uri_from_bufnr(buf)
  local client = M.client(buf)

  -- Only vsrocq 2.5.1 and newer drop a step that comes while they read an edit.
  local edited = read_version[uri] ~= vim.lsp.util.buf_versions[buf] and require('rocq-tools.compat').has('edit_wait')

  if client and ready[uri] and not edited then
    return fn(client, buf)
  end

  if not client and not vim.lsp.is_enabled(M.NAME) then
    util.notify('vsrocqtop is not running for this buffer', vim.log.levels.WARN)
    return
  end

  local first = waiting[uri] == nil
  waiting[uri] = waiting[uri] or {}

  table.insert(waiting[uri], function()
    local c = M.client(buf)
    if c and vim.api.nvim_buf_is_valid(buf) then
      fn(c, buf)
    end
  end)

  if first and ready[uri] then
    -- Waiting for an edit to be read. Send anyway if no highlights come.
    vim.defer_fn(function()
      flush(uri, math.huge)
    end, EDIT_WAIT)
  elseif first then
    vim.defer_fn(function()
      if waiting[uri] then
        waiting[uri] = nil
        util.notify('vsrocqtop is still reading the file, try again in a moment', vim.log.levels.WARN)
      end
    end, 15000)
  end
end

---The rocq buffer and cursor a query or step runs at.
---@return { buf: integer, row: integer, col: integer }|nil
function M.origin()
  local buf = M.target_buf()

  if not buf then
    return nil
  end

  local win = vim.api.nvim_get_current_win()

  if vim.api.nvim_win_get_buf(win) ~= buf then
    win = util.wins_of(buf)[1] or win
  end

  local cursor = vim.api.nvim_win_get_cursor(win)

  return { buf = buf, row = cursor[1] - 1, col = cursor[2] }
end

---@param method string
---@param with_position? boolean
local function step(method, with_position)
  return function()
    when_ready(function(client, buf)
      local params = { textDocument = versioned(buf) }

      if with_position then
        local origin = M.origin()
        if not origin then
          return
        end
        local col = origin.col

        -- In normal mode the cursor sits on a character, so a `Qed.` under it counts as reached.
        -- Insert mode puts the cursor between characters and needs no change.
        if vim.api.nvim_get_mode().mode:sub(1, 1) ~= 'i' then
          local line = vim.api.nvim_buf_get_lines(buf, origin.row, origin.row + 1, false)[1] or ''
          if col < #line then
            col = col + 1 + vim.str_utf_end(line, col + 1)
          end
        end

        params.position = util.to_lsp(buf, origin.row, col, client.offset_encoding)
      end

      client:notify(method, params)
    end)
  end
end

M.step_forward = step('prover/stepForward')
M.step_backward = step('prover/stepBackward')
M.interpret_to_point = step('prover/interpretToPoint', true)
M.interpret_to_end = step('prover/interpretToEnd')
local interrupt = step('prover/interrupt')

function M.interrupt()
  local compat = require('rocq-tools.compat')

  if not compat.has('interrupt') then
    util.notify(
      ('Interrupting needs vsrocq %s or newer, this is %s.'):format(compat.FEATURES.interrupt, tostring(compat.server)),
      vim.log.levels.WARN
    )
    return
  end

  interrupt()
end

function M.reset()
  with_client(function(client, buf)
    local params = { textDocument = { uri = vim.uri_from_bufnr(buf) } }
    request(client, 'prover/resetRocq', params, function(err)
      if err then
        util.notify('Reset failed: ' .. err.message, vim.log.levels.ERROR)
        return
      end
      require('rocq-tools.goals').reset()
    end, buf)
  end)
end

-- How long the cursor rests before continuous mode checks up to it, in ms.
-- vsrocq 2.5.1 can replay a step that was pending when an edit came in, after the newer step,
-- so checking falls back behind the cursor. Waiting for a pause keeps steps away from edits.
-- TODO: report the replay to https://github.com/rocq-prover/vsrocq/issues. Its unreleased main has
-- "Try requeuing events that wait for parsing", which may fix it. Check the next release and drop
-- this wait for versions that no longer replay.
local CURSOR_REST = 100
local cursor_moves = 0

---Interprets to the cursor once it rests, in continuous mode.
---@param buf integer
function M.cursor_moved(buf)
  if config.server.proof.mode ~= 1 or not M.client(buf) then
    return
  end

  cursor_moves = cursor_moves + 1
  local move = cursor_moves

  vim.defer_fn(function()
    if move == cursor_moves and config.server.proof.mode == 1 and vim.api.nvim_buf_is_valid(buf) then
      M.interpret_to_point()
    end
  end, CURSOR_REST)
end

---Sends a query about `pattern`.
---
---Search results don't come back in the response.
---
---They arrive one by one as `prover/searchResult` notifications tagged with `id`.
---@param kind rocq-tools.QueryKind
---@param pattern string
---@param id string|nil
---@param callback fun(err: lsp.ResponseError|nil, result: any)
---@param origin? { buf: integer, row: integer, col: integer, exact?: boolean } Defaults to the cursor.
---`exact` asks at `col` itself instead of the end of the line.
---@return boolean|nil sent
function M.query(kind, pattern, id, callback, origin)
  origin = origin or M.origin()

  if not origin or not vim.api.nvim_buf_is_valid(origin.buf) then
    util.notify('No Rocq buffer', vim.log.levels.WARN)
    return nil
  end

  local buf = origin.buf
  local client = M.client(buf)

  if not client then
    util.notify('vsrocqtop is not running for this buffer', vim.log.levels.WARN)
    return nil
  end

  -- vsrocqtop answers in the state before the sentence at `position`.
  -- The end of the line counts the sentence the cursor is on, like the `Qed.` you just wrote.
  local col = origin.col

  if not origin.exact then
    col = #(vim.api.nvim_buf_get_lines(buf, origin.row, origin.row + 1, false)[1] or '')
  end

  local params = {
    textDocument = versioned(buf),
    pattern = pattern,
    position = util.to_lsp(buf, origin.row, col, client.offset_encoding),
    id = id,
  }
  request(client, 'prover/' .. kind, params, callback, buf)

  return true
end

---@param callback fun(err: lsp.ResponseError|nil, result: { document: string }|nil)
function M.document_state(callback)
  with_client(function(client, buf)
    request(client, 'prover/documentState', { textDocument = { uri = vim.uri_from_bufnr(buf) } }, callback, buf)
  end)
end

---@param callback fun(err: lsp.ResponseError|nil, result: table|nil, buf: integer, client: vim.lsp.Client)
function M.document_proofs(callback)
  with_client(function(client, buf)
    local params = { textDocument = { uri = vim.uri_from_bufnr(buf) } }
    request(client, 'prover/documentProofs', params, function(err, result)
      callback(err, result, buf, client)
    end, buf)
  end)
end

return M
