---@mod rocq-tools.hover hover for names and notations
---
---@brief [[
---Hover covers what vsrocqtop leaves out. Global names stay vsrocqtop's.
---
---A notation shows what it stands for and the type of the function behind it.
---
---A name bound in a statement, a definition or a `fun` shows its type.
---It's read from the source, or worked out by Rocq when the source leaves it out.
---
---A hypothesis inside a proof shows its type in the state where it's used.
---
---Keywords show their docs, see |rocq-tools.docs|.
---@brief ]]

local lexer = require('rocq-tools.fmt.lexer')
local units = require('rocq-tools.fmt.units')
local keywords = require('rocq-tools.fmt.keywords')

local M = {}

local QUANTIFIERS = { forall = true, fun = true, exists = true, exists2 = true }

-- Sentences whose name is followed by parameters
local DEFINERS = vim.tbl_extend('force', {
  Definition = true,
  Fixpoint = true,
  CoFixpoint = true,
  Let = true,
  Inductive = true,
  CoInductive = true,
  Variant = true,
  Record = true,
  Structure = true,
  Class = true,
  Instance = true,
}, keywords.STATEMENT)

-- Symbols that are syntax, never a notation
local SYNTAX = { [':'] = true, [':='] = true, ['=>'] = true, ['|'] = true, ['..'] = true, ['@'] = true }

---@class rocq-tools.Binder
---@field name string
---@field index integer token that binds it
---@field type? string as written in the source
---@field by string what binds it, like `forall`, `fun` or `param`
---@field term? string a term Rocq can elaborate to find the type the source leaves out

---@param tokens rocq-tools.fmt.Token[]
local function brackets(tokens, first, last)
  local match, stack = {}, {}

  for i = first, last do
    local k = tokens[i].kind
    if k == 'open' then
      stack[#stack + 1] = i
    elseif k == 'close' and #stack > 0 then
      local o = table.remove(stack)
      match[o], match[i] = i, o
    end
  end

  return match
end

local function is(t, kind, text)
  return t.kind == kind and (text == nil or t.text == text)
end

---Collects the names bound in tokens `first` to `last`, a sentence without its dot.
---@param text string
---@param tokens rocq-tools.fmt.Token[]
---@param first integer
---@param last integer
---@return rocq-tools.Binder[]
function M.binders(text, tokens, first, last)
  local match = brackets(tokens, first, last)
  local found = {}

  local function slice(a, b)
    if a > b then
      return nil
    end
    return (text:sub(tokens[a].s, tokens[b].e):gsub('%s+', ' '))
  end

  -- End of the scope a binder at `i` opens: before the bracket around it, or the sentence end
  local function scope_end(i)
    local depth = 0
    for j = i, last do
      local k = tokens[j].kind
      if k == 'open' then
        depth = depth + 1
      elseif k == 'close' then
        if depth == 0 then
          return j - 1
        end
        depth = depth - 1
      end
    end
    return last
  end

  -- Binders between `a` and `b`: bare names, then groups like `(x y : T)`, `{A}` or `[n]`
  local function region(a, b, by, term)
    local i = a
    while i <= b do
      local t = tokens[i]

      if t.kind == 'open' and match[i] and match[i] <= b then
        local close = match[i]
        local names, j = {}, i + 1

        while j < close and is(tokens[j], 'ident') do
          names[#names + 1] = j
          j = j + 1
        end

        local typed = j < close and is(tokens[j], 'sym', ':')

        if #names > 0 and (typed or j == close) and tokens[i + 1].text ~= 'struct' then
          local ty = typed and slice(j + 1, close - 1) or nil
          for _, n in ipairs(names) do
            found[#found + 1] = { name = tokens[n].text, index = n, type = ty, by = by, term = term }
          end
        end

        i = close + 1
      elseif t.kind == 'ident' then
        local names, j = {}, i

        while j <= b and is(tokens[j], 'ident') do
          names[#names + 1] = j
          j = j + 1
        end

        local ty = (j <= b and is(tokens[j], 'sym', ':')) and slice(j + 1, b) or nil
        for _, n in ipairs(names) do
          found[#found + 1] = { name = tokens[n].text, index = n, type = ty, by = by, term = term }
        end

        i = ty and b + 1 or j
      else
        i = i + 1
      end
    end
  end

  -- Parameters of a definition or a statement, up to its `:` or `:=`
  local head = tokens[first]
  if head and DEFINERS[head.text] and first + 1 <= last and is(tokens[first + 1], 'ident') then
    local stop = last + 1
    local depth = 0

    for j = first + 2, last do
      local k = tokens[j].kind
      if k == 'open' then
        depth = depth + 1
      elseif k == 'close' then
        depth = depth - 1
      elseif depth == 0 and (is(tokens[j], 'sym', ':') or is(tokens[j], 'sym', ':=')) then
        stop = j
        break
      end
    end

    if stop > first + 2 then
      local result = 'True'
      if stop <= last and tokens[stop].text == ':' then
        local body = last
        for j = stop + 1, last do
          if is(tokens[j], 'sym', ':=') then
            body = j - 1
            break
          end
        end
        result = slice(stop + 1, body) or 'True'
      end
      local term = 'forall ' .. slice(first + 2, stop - 1) .. ', ' .. result
      region(first + 2, stop - 1, 'param', term)
    end
  end

  -- forall, fun and exists, up to their `,` or `=>`
  for q = first, last do
    if is(tokens[q], 'ident') and QUANTIFIERS[tokens[q].text] then
      local stop
      local depth = 0

      for j = q + 1, last do
        local t = tokens[j]
        if t.kind == 'open' then
          depth = depth + 1
        elseif t.kind == 'close' then
          if depth == 0 then
            break
          end
          depth = depth - 1
        elseif depth == 0 and (is(t, 'sep', ',') or is(t, 'sym', '=>')) then
          stop = j
          break
        end
      end

      if stop and stop > q + 1 then
        region(q + 1, stop - 1, tokens[q].text, slice(q, scope_end(q)))
      end
    end
  end

  table.sort(found, function(a, b)
    return a.index < b.index
  end)

  return found
end

---The binder a name at token `index` refers to: the last one before it with that name.
---@param binders rocq-tools.Binder[]
---@param name string
---@param index integer
---@return rocq-tools.Binder|nil
function M.binder_for(binders, name, index)
  local best

  for _, b in ipairs(binders) do
    if b.name == name and b.index <= index then
      best = b
    end
  end

  return best
end

---The type of `name` in a term Rocq printed, like `forall (A : Type) (l : list A), ...`.
---@param printed string
---@param name string
---@return string|nil
function M.printed_type(printed, name)
  local tokens = lexer.lex(printed)

  for _, b in ipairs(M.binders(printed, tokens, 1, #tokens)) do
    if b.name == name and b.type then
      return b.type
    end
  end
end

---@class rocq-tools.Notation
---@field pattern string like `x =? y`
---@field meaning string like `(Nat.eqb x y)`
---@field scope? string
---@field module? string where it comes from
---@field default boolean the default interpretation

---Reads the answer to `Locate "op"`.
---@param answer string
---@return rocq-tools.Notation[]
function M.parse_locate(answer)
  local found = {}

  for entry in (answer .. '\n'):gmatch('(Notation.-)\n') do
    local pattern = entry:match('^Notation "(.-)"')
    if pattern then
      local rest = entry:gsub('%s*%(%*.-%*%)', '')
      local module = rest:match('%(from ([%w_%.\']+)%)')
      rest = rest:gsub('%s*%(from [%w_%.\']+%)', '')
      local default = rest:find('(default interpretation)', 1, true) ~= nil
      rest = rest:gsub('%s*%(default interpretation%)', '')
      rest = rest:gsub('^Notation ".-"%s*%(in custom [%w_]+%)', 'Notation ""')
      local meaning, scope = rest:match('^Notation ".-" := (.-) : ([%w_]+)%s*$')
      if not meaning then
        meaning = rest:match('^Notation ".-" := (.-)%s*$')
      end
      found[#found + 1] = {
        pattern = pattern,
        meaning = vim.trim(meaning or ''),
        scope = scope,
        module = module,
        default = default,
      }
    end
  end

  return found
end

---Notations that fit the sentence: the other symbols in their pattern appear in it.
---The default interpretation comes first.
---@param notations rocq-tools.Notation[]
---@param op string the hovered symbol
---@param present table<string, boolean> token texts of the sentence
---@return rocq-tools.Notation[]
function M.fitting(notations, op, present)
  local fit = {}

  for _, n in ipairs(notations) do
    local ok = true
    for word in n.pattern:gmatch('%S+') do
      local placeholder = word:match("^[%a_][%w_']*$") ~= nil
      if not placeholder and word ~= op and word ~= '..' and not present[word] then
        ok = false
        break
      end
    end
    if ok then
      fit[#fit + 1] = n
    end
  end

  if #fit == 0 then
    fit = vim.list_slice(notations, 1, #notations)
  end

  table.sort(fit, function(a, b)
    return a.default and not b.default
  end)

  return fit
end

---The constant a notation stands for, like `Nat.eqb` in `(Nat.eqb x y)`.
---@param n rocq-tools.Notation
---@return string|nil
function M.head(n)
  local name = n.meaning:match("^%(?@?([%a_][%w_%.']*)")

  if not name then
    return nil
  end

  for word in n.pattern:gmatch('%S+') do
    if word == name then
      return nil
    end
  end

  return name
end

---@class rocq-tools.Declaration
---@field text string the declaring sentence, on one line
---@field line integer 1-based

-- The words of a notation string like `"e '==>' n"`, without quotes
local function notation_words(str)
  local words = {}
  for w in str:sub(2, -2):gmatch('%S+') do
    words[#words + 1] = w:gsub("^'(.*)'$", '%1')
  end
  return words
end

---Declarations in the source before token `before`, for code Rocq hasn't checked yet.
---A notation is declared by `Notation`, `Infix` or a `where "..."` clause, a name by its definition.
---@param text string
---@param tokens rocq-tools.fmt.Token[]
---@param list rocq-tools.fmt.Unit[]
---@param before integer
---@param what { op?: string, name?: string }
---@return rocq-tools.Declaration|nil the closest one
function M.declared(text, tokens, list, before, what)
  local found

  for _, u in ipairs(list) do
    if u.kind == 'sentence' and u.last < before then
      local head = tokens[u.first].text
      local hit = false

      if what.name then
        hit = DEFINERS[head] ~= nil and tokens[u.first + 1] and tokens[u.first + 1].text == what.name
      else
        local notation = head == 'Notation' or head == 'Infix'
        for i = u.first, u.last do
          local t = tokens[i]
          if t.kind == 'string' and (notation or (i > 1 and tokens[i - 1].text == 'where')) then
            if vim.tbl_contains(notation_words(t.text), what.op) then
              hit = true
            end
          end
        end
      end

      if hit then
        -- A definition shows up to its body, a notation in full
        local stop = u.last
        if what.name then
          for i = u.first, u.last do
            if is(tokens[i], 'sym', ':=') then
              stop = i - 1
              break
            end
          end
        end
        local line = select(2, text:sub(1, tokens[u.first].s):gsub('\n', '')) + 1
        found = { text = (text:sub(tokens[u.first].s, tokens[stop].e):gsub('%s+', ' ')), line = line }
      end
    end
  end

  return found
end

---Markdown for a declaration read from the source.
---@param title string
---@param decl rocq-tools.Declaration
---@return string
function M.declared_markdown(title, decl)
  return table.concat({
    title,
    '',
    '```rocq',
    decl.text,
    '```',
    '',
    'From line ' .. decl.line .. ". Rocq hasn't checked this far yet.",
  }, '\n')
end

---Markdown for a notation.
---@param op string
---@param notations rocq-tools.Notation[]
---@param head_type? string like `Nat.eqb : nat -> nat -> bool`
---@return string
function M.notation_markdown(op, notations, head_type)
  local out = { '**' .. op .. '** · notation', '', '```rocq' }

  for i = 1, math.min(3, #notations) do
    local n = notations[i]
    local line = 'Notation "' .. n.pattern .. '" := ' .. n.meaning
    if n.scope then
      line = line .. ' : ' .. n.scope
    end
    out[#out + 1] = line
  end

  if head_type then
    out[#out + 1] = head_type
  end

  out[#out + 1] = '```'

  local module = notations[1] and notations[1].module
  if module then
    vim.list_extend(out, { '', 'From `' .. module .. '`.' })
  end

  return table.concat(out, '\n')
end

local UNCHECKED = "Rocq hasn't checked this far. Check up to here to see it."

local WHERE = {
  param = function(owner)
    return 'A parameter of `' .. owner .. '`.'
  end,
  hypothesis = function()
    return 'A hypothesis here.'
  end,
  introduced = function()
    return 'Introduced here, for a goal later on.'
  end,
  loaded = function()
    return "From what Rocq has loaded. It hasn't checked this far yet."
  end,
}

---Markdown for a name and its type.
---@param name string
---@param ty string|nil
---@param by string what binds it
---@param owner? string the definition it belongs to
---@return string
function M.name_markdown(name, ty, by, owner)
  local out = { '```rocq', ty and (name .. ' : ' .. ty) or name, '```', '' }

  if WHERE[by] then
    out[#out + 1] = WHERE[by](owner or '')
  else
    out[#out + 1] = 'Bound by `' .. by .. '`' .. (owner and (' in `' .. owner .. '`') or '') .. '.'
  end

  return table.concat(out, '\n')
end

-- The answer to a Check: the type after the `:` line, joined onto one line
local function checked_type(answer)
  local ty = answer:match('\n%s*:%s*(.-)%s*$') or answer:match('^.-:%s*(.-)%s*$')
  if ty then
    ty = ty:gsub('\nwhere\n.*$', ''):gsub('%s+', ' ')
  end
  return ty
end

---@class rocq-tools.HoverContext
---@field buf integer
---@field text string
---@field starts integer[] byte offset where each line starts
---@field tokens rocq-tools.fmt.Token[]
---@field index integer token under the cursor
---@field unit rocq-tools.fmt.Unit

---The token under the cursor and the sentence around it.
---@param buf integer
---@param row integer 0-based
---@param col integer 0-based byte
---@return rocq-tools.HoverContext|nil
function M.context(buf, row, col)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local starts, offset = {}, 0

  for i, l in ipairs(lines) do
    starts[i] = offset
    offset = offset + #l + 1
  end

  local text = table.concat(lines, '\n')
  local at = (starts[row + 1] or 0) + col + 1
  local tokens = lexer.lex(text)

  local lo, hi, index = 1, #tokens, nil
  while lo <= hi do
    local mid = math.floor((lo + hi) / 2)
    local t = tokens[mid]
    if at < t.s then
      hi = mid - 1
    elseif at > t.e then
      lo = mid + 1
    else
      index = mid
      break
    end
  end

  if not index then
    return nil
  end

  for _, u in ipairs(units.split(tokens)) do
    if u.first <= index and index <= u.last then
      return { buf = buf, text = text, starts = starts, tokens = tokens, index = index, unit = u }
    end
  end
end

-- Buffer row and column of byte offset `at`, 1-based, for a query asked exactly there
local function origin_at(ctx, at)
  local row = 1
  for i, s in ipairs(ctx.starts) do
    if s < at then
      row = i
    else
      break
    end
  end
  return { buf = ctx.buf, row = row - 1, col = at - 1 - ctx.starts[row], exact = true }
end

-- The last token of the sentence, without its dot
local function body_end(ctx)
  local u = ctx.unit
  return is(ctx.tokens[u.last], 'dot') and u.last - 1 or u.last
end

local function query(kind, pattern, origin, callback)
  local sent = require('rocq-tools.lsp').query(kind, pattern, nil, function(err, result)
    vim.schedule(function()
      callback(not err and result and require('rocq-tools.pp').to_string(result) or nil)
    end)
  end, origin)

  if not sent then
    callback(nil)
  end
end

local function markdown(value)
  return { contents = { kind = 'markdown', value = value } }
end

local function not_checked(ctx)
  local done = require('rocq-tools.highlights').checked_end(ctx.buf)
  local start = ctx.tokens[ctx.unit.first].s
  return not done or ctx.starts[done.line + 1] + done.character < start - 1
end

local function declared(ctx, what)
  return M.declared(ctx.text, ctx.tokens, units.split(ctx.tokens), ctx.unit.first, what)
end

local function hover_notation(ctx, op, callback)
  if not_checked(ctx) then
    local decl = declared(ctx, { op = op })
    if decl then
      callback(markdown(M.declared_markdown('**' .. op .. '** · notation', decl)))
      return
    end
  end

  local before = origin_at(ctx, ctx.tokens[ctx.unit.first].s)
  local after = origin_at(ctx, ctx.tokens[ctx.unit.last].e + 1)

  local function show(origin, notations)
    local present = {}
    for i = ctx.unit.first, ctx.unit.last do
      present[ctx.tokens[i].text] = true
    end

    local fit = M.fitting(notations, op, present)
    local head = M.head(fit[1])

    if not head then
      callback(markdown(M.notation_markdown(op, fit)))
      return
    end

    -- `@` prints implicit arguments as binders instead of `?A` holes
    query('check', '@' .. head, origin, function(checked)
      local ty = checked and checked_type(checked)
      callback(markdown(M.notation_markdown(op, fit, ty and (head .. ' : ' .. ty))))
    end)
  end

  -- Before the sentence, then after it for a notation the sentence declares with `where`
  query('locate', '"' .. op .. '"', before, function(answer)
    local notations = answer and M.parse_locate(answer) or {}
    if #notations > 0 then
      show(before, notations)
      return
    end

    query('locate', '"' .. op .. '"', after, function(later)
      local own = later and M.parse_locate(later) or {}
      if #own > 0 then
        show(after, own)
      elseif not_checked(ctx) then
        callback(markdown('**' .. op .. '** · notation\n\n' .. UNCHECKED))
      else
        callback(nil)
      end
    end)
  end)
end

local function hover_binder(ctx, b, callback)
  local owner
  local head = ctx.tokens[ctx.unit.first]
  if DEFINERS[head.text] and ctx.tokens[ctx.unit.first + 1] then
    owner = ctx.tokens[ctx.unit.first + 1].text
  end

  if b.type or not b.term then
    callback(markdown(M.name_markdown(b.name, b.type, b.by, owner)))
    return
  end

  query('check', '(' .. b.term .. ')', origin_at(ctx, ctx.tokens[ctx.unit.first].s), function(answer)
    local printed = answer and answer:match('^(.-)\n%s*:') or answer
    local ty = printed and M.printed_type(printed, b.name)
    callback(markdown(M.name_markdown(b.name, ty, b.by, owner)))
  end)
end

-- Where to ask about a name used in a proof, in order:
-- before its sentence, right after it for names it introduces like `intros n`,
-- then before the next sentence that uses it, for names an `as [| k]` gives a later goal.
local function hypothesis_spots(ctx, name)
  local u = ctx.unit
  local spots = { origin_at(ctx, ctx.tokens[u.first].s) }

  -- Right after a bullet vsrocqtop can fail, before it the goal is first in line
  local j = u.first - 1
  while j >= 1 and ctx.tokens[j].kind == 'comment' do
    j = j - 1
  end
  if j >= 1 and (ctx.tokens[j].text:find('^[-+*]+$') or ctx.tokens[j].text == '{') then
    spots[#spots + 1] = origin_at(ctx, ctx.tokens[j].s)
  end

  spots[#spots + 1] = origin_at(ctx, ctx.tokens[u.last].e + 1)

  local start
  for i = u.last + 1, #ctx.tokens do
    local t = ctx.tokens[i]
    -- A bullet or brace focuses the goal, so the sentence starts after it
    local focus = (t.kind == 'sym' and t.text:find('^[-+*]+$')) or t.text == '{' or t.text == '}'

    if t.kind == 'dot' then
      start = nil
    elseif t.kind ~= 'comment' and not (focus and not start) then
      start = start or i
      if keywords.PROOF_END[t.text] and i == start then
        break
      end
      if t.kind == 'ident' and t.text == name then
        spots[#spots + 1] = origin_at(ctx, ctx.tokens[start].s)
        break
      end
    end
  end

  return spots
end

---Whether a name in a proof is the global `Locate` found, rather than a hypothesis.
---@param located string|nil the answer to `Locate name`
---@param name string
---@return string|nil qualified the global's full name, when the bare name reaches it
function M.reaches_global(located, name)
  if not located or located:find('^No object') then
    return nil
  end

  local first = located:match('^[^\n]*')
  local qualified = first:match('^%a+ ([%w_%.\']+)')
  local shorter = first:match('shorter name to refer to it in current context is ([%w_%.\']+)')

  if shorter and shorter ~= name then
    return nil
  end

  return qualified
end

-- The statement a proof belongs to, as a context for its binders
local function statement_of(ctx)
  local list = units.split(ctx.tokens)

  for i = #list, 1, -1 do
    local u = list[i]
    if u.first < ctx.unit.first and u.kind == 'sentence' then
      local head = ctx.tokens[u.first].text
      if keywords.PROOF_END[head] then
        return nil
      end
      if DEFINERS[head] then
        return vim.tbl_extend('force', ctx, { unit = u })
      end
    end
  end
end

local function hover_hypothesis(ctx, name, callback)
  local spots = hypothesis_spots(ctx, name)

  local function show(answer)
    callback(markdown(M.name_markdown(name, checked_type(answer), 'hypothesis')))
  end

  -- vsrocqtop shows globals itself. A hypothesis shadows a global of the same name.
  local function local_only(origin, answer)
    query('locate', name, origin, function(located)
      local qualified = M.reaches_global(located, name)
      if not qualified then
        show(answer)
        return
      end
      query('check', qualified, origin, function(global)
        if global and checked_type(global) == checked_type(answer) then
          callback(nil)
        else
          show(answer)
        end
      end)
    end)
  end

  local function fallback()
    -- A name only bound by the theorem, like `n` in `destruct n` right after `Proof.`
    local stmt = statement_of(ctx)
    local b = stmt and M.binder_for(M.binders(stmt.text, stmt.tokens, stmt.unit.first, body_end(stmt)), name, math.huge)
    if b then
      hover_binder(stmt, b, callback)
      return
    end

    -- Named in an intro pattern of this sentence but never used afterwards
    for j = ctx.unit.first, ctx.index do
      if is(ctx.tokens[j], 'ident', 'as') or is(ctx.tokens[j], 'ident', 'intros') then
        callback(markdown(M.name_markdown(name, nil, 'introduced')))
        return
      end
    end

    callback(nil)
  end

  local function try(i)
    if not spots[i] then
      fallback()
      return
    end

    query('check', name, spots[i], function(answer)
      if answer then
        local_only(spots[i], answer)
      else
        try(i + 1)
      end
    end)
  end

  try(1)
end

-- Before Rocq has checked this far vsrocqtop's hover has nothing, so a global gets its type
-- from what's loaded already, like a prelude lemma. Anything else says to check first.
local function hover_unchecked(ctx, name, callback)
  if ctx.unit.proof then
    local stmt = statement_of(ctx)
    local b = stmt and M.binder_for(M.binders(stmt.text, stmt.tokens, stmt.unit.first, body_end(stmt)), name, math.huge)
    if b then
      hover_binder(stmt, b, callback)
      return
    end
  end

  local decl = declared(ctx, { name = name })
  if decl then
    callback(markdown(M.declared_markdown('**' .. name .. '**', decl)))
    return
  end

  query('check', name, origin_at(ctx, ctx.tokens[ctx.unit.first].s), function(answer)
    local ty = answer and checked_type(answer)
    callback(markdown(ty and M.name_markdown(name, ty, 'loaded') or ('**' .. name .. '**\n\n' .. UNCHECKED)))
  end)
end

---Hover at `position` in `buf`, given to `callback`.
---@param buf integer
---@param position lsp.Position
---@param callback fun(result: lsp.Hover|nil)
function M.hover(buf, position, callback)
  local docs = require('rocq-tools.docs').hover(buf, position)

  if docs then
    callback(docs)
    return
  end

  local row, col = require('rocq-tools.util').to_byte(buf, position, 'utf-16')
  local ctx = M.context(buf, row, col)

  if not ctx then
    callback(nil)
    return
  end

  local t = ctx.tokens[ctx.index]

  if t.kind == 'sym' and not SYNTAX[t.text] then
    hover_notation(ctx, t.text, callback)
  elseif t.kind == 'open' or t.kind == 'close' then
    if t.text == '[' or t.text == ']' then
      hover_notation(ctx, t.text, callback)
    else
      callback(nil)
    end
  elseif t.kind == 'ident' then
    local b = M.binder_for(M.binders(ctx.text, ctx.tokens, ctx.unit.first, body_end(ctx)), t.text, ctx.index)

    if b then
      hover_binder(ctx, b, callback)
    elseif not_checked(ctx) then
      hover_unchecked(ctx, t.text, callback)
    elseif ctx.unit.proof then
      hover_hypothesis(ctx, t.text, callback)
    else
      callback(nil)
    end
  else
    callback(nil)
  end
end

return M
