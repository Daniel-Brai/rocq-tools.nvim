---@mod rocq-tools.xref references, rename and workspace symbols
---
---@brief [[
---vsrocqtop has no find references, rename or workspace symbols.
---
---This module answers them from the `.glob` files the build writes.
---
---A glob is only trusted while its digest matches the source.
---
---References fall back to a whole word search in files whose glob is out of date.
---
---Rename never guesses, so it asks for a build when a file it would touch is out of date.
---@brief ]]

local glob = require('rocq-tools.glob')
local util = require('rocq-tools.util')

local M = {}

---@class rocq-tools.Source
---@field path string
---@field uri string
---@field lines string[]
---@field glob rocq-tools.Glob|nil set when the glob matches the source
---@field starts integer[] byte offset where each line starts

---@param name string
---@return boolean
function M.valid_name(name)
  return name:match("^[%a_][%w_']*$") ~= nil
end

---@param lines string[]
---@return integer[]
local function line_starts(lines)
  local starts = {}
  local offset = 0

  for i, line in ipairs(lines) do
    starts[i] = offset
    offset = offset + #line + 1
  end

  return starts
end

---Loads every source with its glob when that glob is current.
---@param root string
---@param files string[]
---@return rocq-tools.Source[]
local function load_sources(root, files)
  local md5 = glob.md5(files)
  local sources = {}

  for _, path in ipairs(files) do
    local buf = vim.fn.bufnr(path)
    local loaded = buf ~= -1 and vim.api.nvim_buf_is_loaded(buf)

    local lines

    if loaded then
      lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    else
      local ok, read = pcall(vim.fn.readfile, path)
      lines = ok and read or {}
    end

    local current
    local gpath = glob.path_for(path, root)
    local unsaved = loaded and vim.bo[buf].modified

    if gpath and not unsaved then
      local g = glob.read(gpath)
      if g and g.digest == md5[path] then
        current = g
      end
    end

    table.insert(sources, {
      path = path,
      uri = vim.uri_from_fname(path),
      lines = lines,
      glob = current,
      starts = line_starts(lines),
    })
  end

  return sources
end

---@param source rocq-tools.Source
---@param offset integer
---@return integer row 0-based
---@return integer col 0-based byte column
local function to_row_col(source, offset)
  local lo, hi = 1, #source.starts

  while lo < hi do
    local mid = math.floor((lo + hi + 1) / 2)

    if source.starts[mid] <= offset then
      lo = mid
    else
      hi = mid - 1
    end
  end

  return lo - 1, offset - source.starts[lo]
end

---@param source rocq-tools.Source
---@param row integer
---@param col integer byte column
---@return lsp.Position
local function lsp_pos(source, row, col)
  local line = source.lines[row + 1] or ''
  local ok, character = pcall(vim.str_utfindex, line, 'utf-16', math.min(col, #line), false)
  return { line = row, character = ok and character or col }
end

---Range of `name` at the end of the bytes `s` to `e`, so a qualified use like Basics.negb only touches negb.
---@param source rocq-tools.Source
---@param s integer
---@param e integer inclusive
---@param name string
---@return lsp.Range|nil
local function name_range(source, s, e, name)
  local row, col = to_row_col(source, s)
  local line = source.lines[row + 1] or ''
  local text = line:sub(col + 1, col + 1 + (e - s))

  if text:sub(-#name) ~= name then
    return nil
  end

  local start = col + #text - #name

  return { start = lsp_pos(source, row, start), ['end'] = lsp_pos(source, row, start + #name) }
end

---@param entry rocq-tools.GlobEntry
---@param target rocq-tools.GlobEntry
---@return boolean
local function same(entry, target)
  return entry.name == target.name and entry.secpath == target.secpath and entry.lib == target.lib
end

---Whole word uses of `name` outside comments and strings.
---@param source rocq-tools.Source
---@param name string
---@return lsp.Range[]
local function text_matches(source, name)
  local ranges = {}
  local masked = vim.split(util.mask(table.concat(source.lines, '\n')), '\n', { plain = true })

  for row, line in ipairs(masked) do
    local s, e = util.find_word(line, name)

    while s and e do
      table.insert(ranges, { start = lsp_pos(source, row - 1, s - 1), ['end'] = lsp_pos(source, row - 1, e) })
      s, e = util.find_word(line, name, e + 1)
    end
  end

  return ranges
end

---The name under an LSP position in `source`.
---@param source rocq-tools.Source
---@param pos lsp.Position
---@return string|nil word
---@return integer|nil row
---@return integer|nil start 0-based byte column where the word starts
local function word_at(source, pos)
  local line = source.lines[pos.line + 1] or ''
  local ok, col = pcall(vim.str_byteindex, line, 'utf-16', pos.character, false)
  local word, start = util.word_at(line, ok and col or pos.character)
  return word, word and pos.line, start
end

---Which global name sits at `pos`, from the file's own glob.
---@param source rocq-tools.Source
---@param pos lsp.Position
---@return rocq-tools.GlobEntry|nil
local function target_at(source, pos)
  if not source.glob then
    return nil
  end

  local line = source.lines[pos.line + 1] or ''
  local ok, col = pcall(vim.str_byteindex, line, 'utf-16', pos.character, false)
  local offset = source.starts[pos.line + 1] + (ok and col or pos.character)

  local function hit(entry)
    return entry.s <= offset and offset <= entry.e and entry.kind ~= 'lib' and not vim.startswith(entry.name, '::')
  end

  for _, entry in ipairs(source.glob.defs) do
    if hit(entry) then
      return entry
    end
  end

  for _, entry in ipairs(source.glob.refs) do
    if hit(entry) then
      return entry
    end
  end
end

---@param uri string
---@return string path
---@return rocq-tools.Source[] sources
---@return rocq-tools.Source|nil current
local function setup(uri)
  local path = vim.uri_to_fname(uri)
  local root, files = require('rocq-tools.build').sources(path)

  if not vim.list_contains(files, path) then
    table.insert(files, path)
  end

  local sources = load_sources(root, files)
  local current

  for _, s in ipairs(sources) do
    if s.path == path then
      current = s
    end
  end

  return path, sources, current
end

---Every use of the name at `pos`, across the project.
---@param uri string
---@param pos lsp.Position
---@param include_declaration boolean
---@return lsp.Location[]
function M.references(uri, pos, include_declaration)
  local _, sources, current = setup(uri)

  if not current then
    return {}
  end

  local target = target_at(current, pos)
  local word = word_at(current, pos)
  local name = target and target.name or word

  if not name then
    return {}
  end

  local locations = {}

  for _, source in ipairs(sources) do
    if target and source.glob then
      for _, entry in ipairs(source.glob.refs) do
        if same(entry, target) then
          local range = name_range(source, entry.s, entry.e, name)
          if range then
            table.insert(locations, { uri = source.uri, range = range })
          end
        end
      end

      if include_declaration and source.glob.lib == target.lib then
        for _, entry in ipairs(source.glob.defs) do
          if same(entry, target) then
            local range = name_range(source, entry.s, entry.e, name)
            if range then
              table.insert(locations, { uri = source.uri, range = range })
            end
          end
        end
      end
    else
      for _, range in ipairs(text_matches(source, name)) do
        table.insert(locations, { uri = source.uri, range = range })
      end
    end
  end

  return locations
end

---Checks a rename can be done and gives the range of the name.
---@param uri string
---@param pos lsp.Position
---@return lsp.Range|nil range
---@return string|nil err
function M.prepare_rename(uri, pos)
  local _, _, current = setup(uri)

  if not current then
    return nil, 'Not a Rocq file of this project'
  end

  local target = target_at(current, pos)

  if not target then
    if not current.glob then
      return nil, 'This file changed since its last build. Save it and run :Rocq build, then rename.'
    end
    return nil, 'Rename works on global names, not on local variables or notations.'
  end

  local word, row, start = word_at(current, pos)

  if not word or not row or not start then
    return nil, 'No name under the cursor'
  end

  return { start = lsp_pos(current, row, start), ['end'] = lsp_pos(current, row, start + #word) }
end

---Renames the global name at `pos` in every file that uses it.
---@param uri string
---@param pos lsp.Position
---@param new_name string
---@return lsp.WorkspaceEdit|nil edit
---@return string|nil err
function M.rename(uri, pos, new_name)
  if not M.valid_name(new_name) then
    return nil, new_name .. ' is not a valid Rocq name'
  end

  local _, err = M.prepare_rename(uri, pos)

  if err then
    return nil, err
  end

  local _, sources, current = setup(uri)
  ---@cast current rocq-tools.Source
  local target = target_at(current, pos)

  ---@cast target rocq-tools.GlobEntry

  local stale = {}

  for _, source in ipairs(sources) do
    if not source.glob and #text_matches(source, target.name) > 0 then
      table.insert(stale, vim.fs.basename(source.path))
    end
  end

  if #stale > 0 then
    return nil,
      'These files changed since the last build, so their uses are unknown: '
        .. table.concat(stale, ', ')
        .. '. Run :Rocq build, then rename.'
  end

  local changes = {}

  for _, source in ipairs(sources) do
    local edits = {}
    local entries = vim.list_extend({}, source.glob.refs)

    if source.glob.lib == target.lib then
      vim.list_extend(entries, source.glob.defs)
    end

    for _, entry in ipairs(entries) do
      if same(entry, target) then
        local range = name_range(source, entry.s, entry.e, target.name)
        if range then
          table.insert(edits, { range = range, newText = new_name })
        end
      end
    end

    if #edits > 0 then
      changes[source.uri] = edits
    end
  end

  return { changes = changes }
end

local SYMBOL_KIND = {
  def = 12,
  prf = 12,
  thm = 12,
  lem = 12,
  fix = 12,
  ind = 23,
  rec = 23,
  constr = 22,
  proj = 8,
  coe = 12,
  inst = 19,
  class = 5,
  meth = 6,
  mod = 2,
  modtype = 11,
  ax = 14,
  var = 13,
}

---Definitions across the project whose name contains `query`.
---@param uri string|nil a file in the project, or nil for the working directory
---@param query string
---@return lsp.SymbolInformation[]
function M.workspace_symbols(uri, query)
  local path = uri and vim.uri_to_fname(uri) or vim.fn.getcwd()
  local root, files = require('rocq-tools.build').sources(path)
  local sources = load_sources(root, files)
  local q = query:lower()

  local symbols = {}

  for _, source in ipairs(sources) do
    for _, entry in ipairs(source.glob and source.glob.defs or {}) do
      if entry.kind ~= 'binder' and entry.name:lower():find(q, 1, true) and not vim.startswith(entry.name, '::') then
        local range = name_range(source, entry.s, entry.e, entry.name)

        if range then
          table.insert(symbols, {
            name = entry.name,
            kind = SYMBOL_KIND[entry.kind] or 13,
            containerName = source.glob.lib,
            location = { uri = source.uri, range = range },
          })
        end
      end
    end
  end

  return symbols
end

return M
