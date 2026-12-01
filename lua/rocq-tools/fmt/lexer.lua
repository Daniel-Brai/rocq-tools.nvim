---@mod rocq-tools.fmt.lexer Rocq lexer
---
---@brief [[
---Splits Rocq source into tokens for the formatter.
---
---It doesn't know the notations a file defines.
---
---So a run of symbol characters like `:=` or `<->` stays one token and the formatter never splits or joins it.
---
---A symbol run that may be one token with the word after it, like `==>b`, `?p` or `@f`, is marked so it stays glued.
---@brief ]]

local M = {}

local byte, find, sub = string.byte, string.find, string.sub

---@alias rocq-tools.fmt.Kind 'comment'|'string'|'ident'|'number'|'sym'|'dot'|'open'|'close'|'sep'

---@class rocq-tools.fmt.Token
---@field kind rocq-tools.fmt.Kind
---@field text string
---@field s integer first byte, 1-based
---@field e integer last byte, inclusive
---@field nl integer newlines in the whitespace before the token
---@field ws boolean whitespace before the token
---@field fixed? boolean a symbol run that may be one token with the word after it, like `==>b`, `?p` or `@f`

-- ( [ { and ) ] } are tokens on their own, so are , and ;
local OPEN = { [40] = true, [91] = true, [123] = true }
local CLOSE = { [41] = true, [93] = true, [125] = true }
local SEP = { [44] = true, [59] = true }

---Byte after the `*)` that closes the comment opening at `i`.
---Comments nest and a string inside a comment can hold `*)`.
---@param text string
---@param i integer
---@return integer
local function comment_end(text, i)
  local depth = 0
  local n = #text

  while i <= n do
    local s, _, what = find(text, '([%(%*"])', i)

    if not s then
      return n + 1
    end

    if what == '"' then
      local close = find(text, '"', s + 1, true)

      while close and byte(text, close + 1) == 34 do
        close = find(text, '"', close + 2, true)
      end

      i = (close or n) + 1
    elseif what == '(' and byte(text, s + 1) == 42 then
      depth = depth + 1
      i = s + 2
    elseif what == '*' and byte(text, s + 1) == 41 then
      depth = depth - 1
      i = s + 2

      if depth == 0 then
        return i
      end
    else
      i = s + 1
    end
  end

  return n + 1
end

---Byte after the string opening at `i`. A doubled `""` is an escaped quote.
---@param text string
---@param i integer
---@return integer
local function string_end(text, i)
  local close = find(text, '"', i + 1, true)

  while close and byte(text, close + 1) == 34 do
    close = find(text, '"', close + 2, true)
  end

  return close and close + 1 or #text + 1
end

---@param c integer|nil
---@return boolean
local function ident_start(c)
  return c ~= nil and ((c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 95 or c >= 128)
end

---Lexes `text`.
---@param text string
---@return rocq-tools.fmt.Token[]
function M.lex(text)
  local tokens = {}
  local count = 0
  local n = #text
  local i = 1
  local nl = 0
  local ws = false

  while i <= n do
    local _, ws_end = find(text, '^%s+', i)

    if ws_end then
      local at = find(text, '\n', i, true)

      while at and at <= ws_end do
        nl = nl + 1
        at = find(text, '\n', at + 1, true)
      end

      ws = true
      i = ws_end + 1
    else
      local c = byte(text, i)
      local kind, stop

      if c == 40 and byte(text, i + 1) == 42 then
        kind, stop = 'comment', comment_end(text, i)
      elseif c == 34 then
        kind, stop = 'string', string_end(text, i)
      elseif ident_start(c) then
        -- Qualified names like Nat.add stay one token.
        local _, e = find(text, "^[%w_'\128-\255]*", i + 1)
        e = e or i

        while byte(text, e + 1) == 46 and ident_start(byte(text, e + 2)) do
          local _, e2 = find(text, "^[%w_'\128-\255]*", e + 3)
          e = e2 or (e + 2)
        end

        kind, stop = 'ident', e + 1
      elseif c >= 48 and c <= 57 then
        local _, e = find(text, '^[%d_]*', i + 1)
        e = e or i
        local d = byte(text, e + 2)

        if byte(text, e + 1) == 46 and d and d >= 48 and d <= 57 then
          local _, e2 = find(text, '^[%d_]*', e + 2)
          e = e2
        end

        kind, stop = 'number', e + 1
      elseif c == 46 and (i == n or find(text, '^%s', i + 1)) then
        kind, stop = 'dot', i + 1
      elseif OPEN[c] then
        kind, stop = 'open', i + 1
      elseif CLOSE[c] then
        kind, stop = 'close', i + 1
      elseif SEP[c] then
        kind, stop = 'sep', i + 1
      else
        -- A run of symbol characters. A dot inside the run is part of it, like `..`.
        local _, e = find(text, "^[!#$%%&*+%-/:<=>?@\\^|~`'.]+", i)

        if not e then
          e = i
        else
          -- The run ends before a sentence dot, so `foo =.` is not possible to misread.
          while e > i and byte(text, e) == 46 and (e == n or find(text, '^%s', e + 1)) do
            e = e - 1
          end
        end

        kind, stop = 'sym', e + 1
      end

      count = count + 1
      tokens[count] = { kind = kind, text = sub(text, i, stop - 1), s = i, e = stop - 1, nl = nl, ws = ws }
      nl = 0
      ws = false
      i = stop
    end
  end

  -- A symbol run glued to the word after it may be one Rocq token with that word, like the
  -- notation `==>b`, the pattern variable `?p` or `@f`. Rocq reads a name before any symbol,
  -- so a token can start with symbols and go on with letters, never the other way round.
  -- So the run stays glued when it stands where a token starts, after a space or an opening
  -- bracket, or when it ends with a prefix character as in `_:?A`. In `x:T` the `:` sits
  -- after a word, so it can't start a token there and may be spaced.
  for k = 1, count do
    local t = tokens[k]
    local before, after = tokens[k - 1], tokens[k + 1]
    local glued_after = after
      and not after.ws
      and (after.kind == 'ident' or after.kind == 'number' or after.kind == 'string' or after.kind == 'open')

    if t.kind == 'sym' and glued_after then
      local starts_token = t.ws or not before or before.kind == 'open' or before.kind == 'sep'
      if starts_token or t.text:find("[?@$'&#!]$") then
        t.fixed = true
      end
    end
  end

  return tokens
end

return M
