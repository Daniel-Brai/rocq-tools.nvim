---@mod rocq-tools.docs keyword docs on hover
---
---@brief [[
---`K` on a keyword, tactic or command shows what it does, its syntax and an example.
---
---The text comes from |rocq-tools.docs.data|, written from the Rocq reference manual.
---Names you define still get their type from vsrocqtop, in the same hover window.
---@brief ]]

local util = require('rocq-tools.util')

local M = {}

local data

---@return table<string, rocq-tools.KeywordDoc>
function M.data()
  if not data then
    local ok, loaded = pcall(require, 'rocq-tools.docs.data')
    data = ok and loaded or {}
  end

  return data
end

-- Symbols that are tacticals or bullets, longest first
local SYMBOLS = { '||', ';', '{', '}', '-', '+', '*' }

local function in_comment(buf, row, col)
  local ok, stack = pcall(vim.fn.synstack, row + 1, col + 1)

  if not ok then
    return false
  end

  for _, id in ipairs(stack) do
    if vim.fn.synIDattr(id, 'name'):find('Comment') then
      return true
    end
  end

  local captures = vim.treesitter.get_captures_at_pos(buf, row, col)

  for _, c in ipairs(captures) do
    if c.capture:find('comment') then
      return true
    end
  end

  return false
end

-- The word before byte `s` and the word after byte `e` on `line`
local function neighbours(line, s, e)
  local before = line:sub(1, s):match('([%a_][%w_]*)%s+$')
  local after = line:sub(e + 2):match('^%s+([%a_][%w_]*)')
  return before, after
end

---The doc key for the text at `row`, `col`, or nil.
---@param line string
---@param col integer 0-based byte column
---@return string|nil
function M.key_at(line, col)
  local docs = M.data()
  local word, s = util.word_at(line, col, false)

  if word then
    local e = s + #word - 1
    local before, after = neighbours(line, s, e)

    -- Two-word commands like `Print Assumptions` or `Module Type`
    if after and docs[word .. ' ' .. after] then
      return word .. ' ' .. after
    end

    if before and docs[before .. ' ' .. word] then
      return before .. ' ' .. word
    end

    if line:sub(e + 2, e + 2) == ':' and docs[word .. ':'] then
      return word .. ':'
    end

    if docs[word] then
      return word
    end

    return nil
  end

  for _, sym in ipairs(SYMBOLS) do
    for start = math.max(1, col + 2 - #sym), col + 1 do
      if line:sub(start, start + #sym - 1) == sym and docs[sym] then
        -- A bullet only counts at the start of its line
        if sym:match('^[%-%+%*]$') and not line:sub(1, start - 1):match('^%s*[%-%+%*%s]*$') then
          break
        end
        return sym
      end
    end
  end
end

---Markdown for a doc entry.
---@param key string
---@param doc rocq-tools.KeywordDoc
---@return string
function M.markdown(key, doc)
  local out = {
    '**' .. key .. '** · ' .. doc.kind,
    '',
    '```rocq',
    vim.trim(doc.syntax),
    '```',
    '',
    doc.summary,
  }

  if doc.details and doc.details ~= '' then
    vim.list_extend(out, { '', doc.details })
  end

  vim.list_extend(out, { '', '**Example**', '', '```rocq', vim.trim(doc.example), '```' })

  if doc.url then
    vim.list_extend(out, { '', '[Reference manual](' .. doc.url .. ')' })
  end

  return table.concat(out, '\n')
end

---LSP hover result for `position` in `buf`, or nil.
---@param buf integer
---@param position lsp.Position
---@return lsp.Hover|nil
function M.hover(buf, position)
  if not vim.api.nvim_buf_is_loaded(buf) then
    return nil
  end

  local row, col = util.to_byte(buf, position, 'utf-16')
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''

  if in_comment(buf, row, col) then
    return nil
  end

  local key = M.key_at(line, col)
  local doc = key and M.data()[key]

  if not doc then
    return nil
  end

  return { contents = { kind = 'markdown', value = M.markdown(key, doc) } }
end

return M
