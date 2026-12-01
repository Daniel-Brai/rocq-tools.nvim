---@mod rocq-tools.fmt.doc layout documents
---
---@brief [[
---A small pretty printer in the style of Wadler's "prettier printer".
---
---A document is text joined by line breaks that are taken only when the text doesn't fit.
---
---A group breaks all its lines or none.
---
---A fill breaks only the lines it has to, so a long tactic chain wraps like a paragraph.
---@brief ]]

local M = {}

---@alias rocq-tools.fmt.Doc string|table

M.line = { tag = 'line' } -- a space, or a newline when the group breaks
M.hard = { tag = 'hard' } -- always a newline

---@param n integer
---@param d rocq-tools.fmt.Doc
function M.nest(n, d)
  return { tag = 'nest', n = n, d }
end

---Indents what follows a newline inside `d` to the column `d` starts at.
---@param d rocq-tools.fmt.Doc
function M.align(d)
  return { tag = 'align', d }
end

---@param d rocq-tools.fmt.Doc
function M.group(d)
  return { tag = 'group', d }
end

---Items with separators between them, each separator breaking only when the next item doesn't fit.
---@param items rocq-tools.fmt.Doc[] item, separator, item, separator, item ...
function M.fill(items)
  return { tag = 'fill', items = items }
end

local FLAT, BREAK = 1, 2

local strwidth = vim.api.nvim_strwidth

---Display width of `s`. Rocq source is nearly all ASCII, where that's the byte length.
---@param s string
---@return integer
local function width_of(s)
  if not s:find('[\128-\255]') then
    return #s
  end
  return strwidth(s)
end

---Whether a hard line forces this document to break.
---@param d rocq-tools.fmt.Doc
---@return boolean
local function has_hard(d)
  if type(d) == 'string' then
    return false
  end

  if d.hard ~= nil then
    return d.hard
  end

  local found = false

  if d.tag == 'hard' then
    found = true
  elseif d.tag == 'fill' then
    for _, item in ipairs(d.items) do
      if has_hard(item) then
        found = true
        break
      end
    end
  elseif d.tag ~= 'line' then
    for _, item in ipairs(d) do
      if has_hard(item) then
        found = true
        break
      end
    end
  end

  d.hard = found

  return found
end

local byte, sub = string.byte, string.sub

---`s` without spaces or tabs at the end.
---A backward scan, since `gsub('%s+$', '')` retries from every position of a long line.
---@param s string
---@return string
function M.rtrim(s)
  local n = #s
  local b = byte(s, n)

  if b ~= 32 and b ~= 9 then
    return s
  end

  repeat
    n = n - 1
    b = byte(s, n)
  until b ~= 32 and b ~= 9

  return sub(s, 1, n)
end

local rtrim = M.rtrim

---Whether `d` fits in `room` columns printed flat, up to the next place a line can break.
---The commands below the top of the print stack count too, since they follow on the same line.
---@param d rocq-tools.fmt.Doc
---@param room integer
---@param rdocs? rocq-tools.fmt.Doc[] docs still on the print stack
---@param rmodes? integer[] their modes
---@param rtop? integer how many of them
---@return boolean
local function fits(d, room, rdocs, rmodes, rtop)
  local stack = { d }
  local top = 1

  while room >= 0 do
    if top == 0 then
      if not rdocs or not rmodes or not rtop or rtop == 0 then
        return true
      end

      local rd = rdocs[rtop]
      local rm = rmodes[rtop]

      rtop = rtop - 1

      if rm == BREAK and type(rd) == 'table' and (rd.tag == 'line' or rd.tag == 'hard' or rd.tag == 'sep') then
        return true
      end

      top = 1
      stack[1] = rd
    end

    local x = stack[top]
    stack[top] = nil
    top = top - 1

    if type(x) == 'string' then
      room = room - width_of(x)
    else
      local tag = x.tag

      if tag == 'line' or tag == 'sep' then
        room = room - 1
      elseif tag == 'hard' then
        return false
      elseif tag == 'fill' then
        local items = x.items

        for k = #items, 1, -1 do
          top = top + 1
          stack[top] = items[k]
        end
      else
        for k = #x, 1, -1 do
          top = top + 1
          stack[top] = x[k]
        end
      end
    end
  end

  return false
end

---A fill's separators, each knowing the item after it, made once per fill.
---@param x table a fill
---@return table[]
local function separators(x)
  if not x.seps then
    local seps = {}
    local items = x.items

    for k = 2, #items, 2 do
      seps[k] = { tag = 'sep', next = items[k + 1] }
    end

    x.seps = seps
  end

  return x.seps
end

---Prints a document.
---@param d rocq-tools.fmt.Doc
---@param width integer
---@param indent integer column the first line starts at
---@return string[] lines
function M.render(d, width, indent)
  local lines = {}
  local cur = { string.rep(' ', indent) }
  local n = 1
  local col = indent

  local function newline(ind)
    lines[#lines + 1] = rtrim(table.concat(cur, '', 1, n))
    cur[1] = string.rep(' ', ind)
    n = 1
    col = ind
  end

  -- The print stack as three arrays, so pushing a command allocates nothing.
  local inds, modes, docs = { indent }, { BREAK }, { d }
  local top = 1

  local function push(ind, mode, doc)
    top = top + 1
    inds[top] = ind
    modes[top] = mode
    docs[top] = doc
  end

  while top > 0 do
    local ind, mode, x = inds[top], modes[top], docs[top]
    docs[top] = nil
    top = top - 1

    if type(x) == 'string' then
      n = n + 1
      cur[n] = x
      col = col + width_of(x)
    else
      local tag = x.tag

      if tag == 'line' then
        if mode == FLAT then
          n = n + 1
          cur[n] = ' '
          col = col + 1
        else
          newline(ind)
        end
      elseif tag == 'hard' then
        newline(ind)
      elseif tag == 'nest' then
        push(ind + x.n, mode, x[1])
      elseif tag == 'align' then
        push(col, mode, x[1])
      elseif tag == 'group' then
        if mode == FLAT or (not has_hard(x[1]) and fits(x[1], width - col, docs, modes, top)) then
          push(ind, FLAT, x[1])
        else
          push(ind, BREAK, x[1])
        end
      elseif tag == 'fill' then
        -- Items and separators go on the stack, and each separator decides when it's reached.
        local items = x.items
        local seps = separators(x)

        for k = #items, 1, -1 do
          if k % 2 == 0 then
            push(ind, mode, seps[k])
          else
            push(ind, mode, items[k])
          end
        end
      elseif tag == 'sep' then
        -- Break only when the next item doesn't fit after a space from here.
        if mode == FLAT or (not has_hard(x.next) and fits(x.next, width - col - 1)) then
          n = n + 1
          cur[n] = ' '
          col = col + 1
        else
          newline(ind)
        end
      else
        for k = #x, 1, -1 do
          push(ind, mode, x[k])
        end
      end
    end
  end

  lines[#lines + 1] = rtrim(table.concat(cur, '', 1, n))

  return lines
end

return M
