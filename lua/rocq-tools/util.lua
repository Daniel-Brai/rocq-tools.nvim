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

---The name under the cursor.
---
---Qualified names like Nat.add and primes like x' count as one word.
function M.cword()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local function word_char(c)
    return c:match("[%w_'%.]") ~= nil or c:byte() >= 128
  end
  if col > #line or not word_char(line:sub(col, col)) then
    return vim.fn.expand('<cword>')
  end
  local s, e = col, col
  while s > 1 and word_char(line:sub(s - 1, s - 1)) do
    s = s - 1
  end
  while e < #line and word_char(line:sub(e + 1, e + 1)) do
    e = e + 1
  end
  local word = line:sub(s, e)
  -- A sentence's final dot isn't part of the name.
  while word:sub(-1) == '.' do
    word = word:sub(1, -2)
  end
  return word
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
