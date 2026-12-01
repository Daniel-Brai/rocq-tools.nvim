---@mod rocq-tools.util shared helpers
---
---@brief [[
---Positions between LSP and Neovim, project roots, names under the cursor and comment masking.
---
---Everything that reads Rocq names or skips comments uses these, so they agree.
---@brief ]]

local M = {}

function M.exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

function M.notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = 'Rocq' })
end

function M.buf_for_uri(uri)
  local ok, buf = pcall(vim.uri_to_bufnr, uri)
  if ok and vim.api.nvim_buf_is_loaded(buf) then
    return buf
  end
end

function M.is_rocq(buf)
  return vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == 'rocq'
end

-- Windows that show `buf`, in every tab
function M.wins_of(buf)
  local wins = {}

  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_buf(win) == buf then
      table.insert(wins, win)
    end
  end

  return wins
end

---Turns an LSP position into a 0-based row and byte column inside the buffer.
function M.to_byte(buf, pos, encoding)
  local count = vim.api.nvim_buf_line_count(buf)

  if pos.line >= count then
    local last = vim.api.nvim_buf_get_lines(buf, count - 1, count, false)[1] or ''
    return count - 1, #last
  end

  local line = vim.api.nvim_buf_get_lines(buf, pos.line, pos.line + 1, false)[1] or ''
  local ok, col = pcall(vim.str_byteindex, line, encoding or 'utf-16', pos.character, false)

  if not ok then
    col = math.min(pos.character, #line)
  end

  return pos.line, math.min(col, #line)
end

---Turns a 0-based row and byte column into an LSP position.
function M.to_lsp(buf, row, col, encoding)
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''
  col = math.min(col, #line)
  local ok, character = pcall(vim.str_utfindex, line, encoding or 'utf-16', col, false)

  if not ok then
    character = col
  end

  return { line = row, character = character }
end

---The nearest directory with a root marker, or the file's own directory.
function M.root(path, markers)
  local found = vim.fs.root(path, markers)

  if found then
    return found
  end

  return vim.fs.dirname(path)
end

---Whether the one-character string `c` can be part of a Rocq name.
---@param c string
---@param qualified? boolean dots count too, as in `Nat.add`
---@return boolean
local function name_char(c, qualified)
  if c == '' then
    return false
  end

  if c:byte() >= 128 or c:find("^[%w_']") then
    return true
  end

  return qualified == true and c == '.'
end

---The name in `line` around the 0-based byte column `col`.
---A sentence's final dot is never part of it.
---@param line string
---@param col integer
---@param qualified? boolean take a qualified name like `Nat.add` whole
---@return string|nil name
---@return integer|nil start 0-based byte column where it starts
function M.word_at(line, col, qualified)
  local i = col + 1

  if not name_char(line:sub(i, i), qualified) then
    return nil
  end

  local s, e = i, i

  while s > 1 and name_char(line:sub(s - 1, s - 1), qualified) do
    s = s - 1
  end

  while e < #line and name_char(line:sub(e + 1, e + 1), qualified) do
    e = e + 1
  end

  while e > s and line:sub(e, e) == '.' do
    e = e - 1
  end

  return line:sub(s, e), s - 1
end

---The next whole-word `name` in `line`, starting the search at byte `from`.
---@param line string
---@param name string
---@param from? integer
---@return integer|nil s first byte, 1-based
---@return integer|nil e last byte
function M.find_word(line, name, from)
  from = from or 1

  while true do
    local s, e = line:find(name, from, true)

    if not s or not e then
      return nil
    end

    if not name_char(line:sub(s - 1, s - 1)) and not name_char(line:sub(e + 1, e + 1)) then
      return s, e
    end

    from = e + 1
  end
end

---`text` with comments and strings blanked out and every other byte in place, so columns still match.
---Comments nest, and a string inside a comment can hold `*)`.
---@param text string
---@return string
function M.mask(text)
  local out = {}
  local depth = 0
  local in_string = false
  local i = 1
  local n = #text

  local function blank(c)
    return c == '\n' and '\n' or ' '
  end

  while i <= n do
    local c = text:sub(i, i)
    local two = text:sub(i, i + 1)

    if in_string then
      if c == '"' then
        in_string = false
      end

      out[#out + 1] = blank(c)
      i = i + 1
    elseif two == '(*' then
      depth = depth + 1
      out[#out + 1] = '  '
      i = i + 2
    elseif two == '*)' and depth > 0 then
      depth = depth - 1
      out[#out + 1] = '  '
      i = i + 2
    elseif c == '"' then
      in_string = true
      out[#out + 1] = ' '
      i = i + 1
    elseif depth > 0 then
      out[#out + 1] = blank(c)
      i = i + 1
    else
      out[#out + 1] = c
      i = i + 1
    end
  end

  return table.concat(out)
end

---The name under the cursor, with qualified names like `Nat.add` taken whole.
---@return string
function M.cword()
  local line = vim.api.nvim_get_current_line()
  local word = M.word_at(line, vim.api.nvim_win_get_cursor(0)[2], true)
  return word or vim.fn.expand('<cword>')
end

-- Text of the last visual selection when it is on one line
function M.visual_text()
  local s = vim.fn.getpos("'<")
  local e = vim.fn.getpos("'>")

  if s[2] ~= e[2] or s[2] == 0 then
    return nil
  end

  local line = vim.fn.getline(s[2])

  return line:sub(s[3], e[3])
end

return M
