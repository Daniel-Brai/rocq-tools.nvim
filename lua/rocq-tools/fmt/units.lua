---@mod rocq-tools.fmt.units sentences, bullets and comments
---
---@brief [[
---Groups tokens into the units the formatter lays out one at a time.
---
---A sentence runs up to its dot.
---
---Inside a proof a bullet and a `{` or `}` are units of their own.
---
---A comment between sentences is a unit too, and a comment inside a sentence stays part of it.
---@brief ]]

local M = {}

---@alias rocq-tools.fmt.UnitKind 'sentence'|'comment'|'bullet'|'open'|'close'|'tail'

---@class rocq-tools.fmt.Unit
---@field kind rocq-tools.fmt.UnitKind
---@field first integer index of the first token
---@field last integer index of the last token
---@field proof boolean inside a proof
---@field inner_comment boolean a comment sits between its tokens
---@field trailing? boolean a comment on the same line as the code before it

local keywords = require('rocq-tools.fmt.keywords')
local PROOF_START, PROOF_END, STATEMENT = keywords.PROOF_START, keywords.PROOF_END, keywords.STATEMENT

---Splits tokens into units.
---@param tokens rocq-tools.fmt.Token[]
---@return rocq-tools.fmt.Unit[]
function M.split(tokens)
  local units = {}
  local proof = false
  local after_statement = false
  local start = nil -- first token of the sentence being read
  local inner_comment = false

  local function push(kind, first, last, extra)
    local unit = { kind = kind, first = first, last = last, proof = proof, inner_comment = false }

    if extra then
      for k, v in pairs(extra) do
        unit[k] = v
      end
    end

    units[#units + 1] = unit
  end

  for i, t in ipairs(tokens) do
    if start then
      if t.kind == 'comment' then
        inner_comment = true
      elseif t.kind == 'dot' then
        local head = tokens[start].text
        push('sentence', start, i, { inner_comment = inner_comment })
        start = nil

        if PROOF_START[head] then
          proof = true
        elseif PROOF_END[head] then
          proof = false
        elseif STATEMENT[head] then
          after_statement = true
        end
      end
    elseif t.kind == 'comment' then
      push('comment', i, i, { trailing = t.nl == 0 and i > 1 })
    elseif proof and t.kind == 'sym' and t.text:find('^[-+*]+$') then
      push('bullet', i, i)
    elseif proof and t.text == '{' then
      push('open', i, i)
    elseif proof and t.text == '}' then
      push('close', i, i)
    else
      -- A statement followed straight by tactics, with no `Proof.`
      if after_statement and t.kind == 'ident' and not PROOF_START[t.text] then
        proof = true
      end

      after_statement = false
      start = i
      inner_comment = false
    end
  end

  if start then
    push('tail', start, #tokens, { inner_comment = inner_comment })
  end

  return units
end

return M
