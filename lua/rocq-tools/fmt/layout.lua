---@mod rocq-tools.fmt.layout layout rules
---
---@brief [[
---Lays out each unit with the style rules.
---
---One sentence per line, with blank lines worked out from what's next to what.
---
---Tactics indent inside proofs, bullets go one step deeper and their tactics line up after the bullet.
---
---Very deep bullets stop moving right at half the line width.
---
---A `match` is always vertical and an `Inductive` puts one constructor on each line.
---
---Comments keep their text, and code that shares a line with a comment stays on that line.
---
---A sentence with a comment inside, or a multi-line Hoare triple or `<{ ... }>` program, is copied as written.
---
---Laid out sentences are cached, so formatting again only lays out the ones that changed.
---@brief ]]

local doc = require('rocq-tools.fmt.doc')

local M = {}

local keywords = require('rocq-tools.fmt.keywords')
local PROOF_END, STATEMENT = keywords.PROOF_END, keywords.STATEMENT

local DEFINITION = {
  Definition = true,
  Fixpoint = true,
  CoFixpoint = true,
  Let = true,
  Function = true,
  Instance = true,
  Program = true,
  Ltac = true,
}

local INDUCTIVE = { Inductive = true, CoInductive = true, Variant = true }

-- One-line commands that sit together with no blank line between them.
local GROUPED = {
  Check = true,
  Compute = true,
  Eval = true,
  Locate = true,
  Print = true,
  Search = true,
  SearchPattern = true,
  SearchRewrite = true,
  About = true,
  Set = true,
  Unset = true,
  Notation = true,
  Reserved = true,
  Infix = true,
  Ltac = true,
  Coercion = true,
  Declare = true,
  Delimit = true,
  Extract = true,
  Generalizable = true,
  Parameter = true,
  Variable = true,
  Variables = true,
  Hypothesis = true,
  Hypotheses = true,
  Context = true,
  Arguments = true,
  Hint = true,
  Open = true,
  Close = true,
  Bind = true,
  Require = true,
  From = true,
  Import = true,
  Export = true,
  Implicit = true,
}

-- Prefixes that don't decide what a sentence is.
local PREFIX = { Local = true, Global = true, Fail = true, Polymorphic = true, Monomorphic = true, Program = true }

---@param t rocq-tools.fmt.Token
---@return boolean
local function wordy(t)
  return t.kind == 'ident' or t.kind == 'number' or t.kind == 'string'
end

---Whether a space may go between two tokens that touched in the source.
---
---A word can part from its neighbour, and so can a comma or semicolon from what follows.
---
---A symbol glued to a word as a prefix or postfix can't, like `?p` in Ltac or `@f`.
---
---A parenthesis can part from a symbol, except a `%` scope after it or a projection `r.(f)` before it.
---
---Other symbols and brackets that touch may be one Rocq token, like `<{`, `{|` or `[=`, so they stay touching.
---@param a rocq-tools.fmt.Token
---@param b rocq-tools.fmt.Token
---@return boolean
function M.can_split(a, b)
  if a.fixed or b.fixed then
    return false
  end

  if wordy(a) or wordy(b) then
    return true
  end

  -- Parentheses are always tokens of their own, unlike `{` and `}` that open notations like `<{`.
  if a.text == ')' and b.kind == 'sym' then
    return b.text:sub(1, 1) ~= '%'
  end

  if b.text == '(' and a.kind == 'sym' then
    return not a.text:find('[.%%]$')
  end

  return a.kind == 'sep' and b.kind ~= 'sep'
end

---Whether the space between two tokens may go away without them merging.
---@param a rocq-tools.fmt.Token
---@param b rocq-tools.fmt.Token
---@return boolean
local function can_join(a, b)
  if wordy(a) and wordy(b) then
    return false
  end

  if a.kind == 'sym' and (b.kind == 'sym' or b.kind == 'dot') then
    return false
  end

  if a.text == '(' and b.text:sub(1, 1) == '*' then
    return false
  end

  if a.kind == 'sym' and a.text:sub(-1) == '*' and b.text == ')' then
    return false
  end

  if a.kind == 'comment' or b.kind == 'comment' then
    return false
  end

  return true
end

---The space wanted between two tokens: '' or ' '.
---@param a rocq-tools.fmt.Token
---@param b rocq-tools.fmt.Token
---@param glue_import boolean keep `Nat(succ)` in import filters together
---@return string
local function space(a, b, glue_import)
  local want = ' '

  if b.kind == 'sep' or b.kind == 'close' or b.kind == 'dot' then
    want = ''
  elseif a.kind == 'open' then
    want = ''
  elseif a.text == '@' or a.text == '%' or b.text:sub(1, 1) == '%' then
    want = ''
  elseif glue_import and a.kind == 'ident' and b.text == '(' and not b.ws then
    want = ''
  end

  if want == ' ' and not b.ws and not M.can_split(a, b) then
    want = ''
  elseif want == '' and b.ws and not can_join(a, b) then
    want = ' '
  elseif want == '' and b.ws and (a.fixed or b.fixed) and b.text ~= '%' and a.text ~= '%' then
    -- Joining the open side of `?p` or `@f` would glue it on both sides, and the next run would read it differently.
    want = ' '
  end

  return want
end

local CLOSER = { ['('] = ')', ['['] = ']', ['{'] = '}' }

---@class rocq-tools.fmt.Node
---@field kind 'token'|'bracket'|'match'
---@field token? rocq-tools.fmt.Token
---@field open? rocq-tools.fmt.Token
---@field close? rocq-tools.fmt.Token
---@field items? rocq-tools.fmt.Node[]
---@field head? rocq-tools.fmt.Node[] `match ... with`
---@field arms? { bar: rocq-tools.fmt.Token|nil, items: rocq-tools.fmt.Node[] }[]
---@field finish? rocq-tools.fmt.Token `end`
---@field first rocq-tools.fmt.Token
---@field last rocq-tools.fmt.Token

---Parses tokens `i` to `j` into brackets and matches.
---@param tokens rocq-tools.fmt.Token[]
---@param i integer
---@param j integer
---@return rocq-tools.fmt.Node[]|nil nodes nil when the brackets don't pair up
function M.parse(tokens, i, j)
  local pos = i

  local parse_seq

  ---@return rocq-tools.fmt.Node|nil
  local function parse_match()
    local start = tokens[pos]

    pos = pos + 1
    local head = parse_seq { with = true }

    if not head or pos > j or tokens[pos].text ~= 'with' then
      return nil
    end

    local with = tokens[pos]
    pos = pos + 1
    head[#head + 1] = { kind = 'token', token = with, first = with, last = with }

    local arms = {}

    while pos <= j and tokens[pos].text ~= 'end' do
      local bar = nil

      if tokens[pos].text == '|' then
        bar = tokens[pos]
        pos = pos + 1
      end

      local items = parse_seq { ['|'] = true, ['end'] = true }

      if not items then
        return nil
      end

      arms[#arms + 1] = { bar = bar, items = items }
    end

    if pos > j then
      return nil
    end

    local finish = tokens[pos]
    pos = pos + 1

    return {
      kind = 'match',
      head = vim.list_extend({ { kind = 'token', token = start, first = start, last = start } }, head),
      arms = arms,
      finish = finish,
      first = start,
      last = finish,
    }
  end

  ---@param stop table<string, boolean>
  ---@return rocq-tools.fmt.Node[]|nil
  parse_seq = function(stop)
    local items = {}

    while pos <= j do
      local t = tokens[pos]

      if stop[t.text] and t.kind ~= 'string' then
        return items
      end

      if t.kind == 'open' then
        local close = CLOSER[t.text]
        pos = pos + 1
        local inner = parse_seq { [close] = true }

        if not inner or pos > j or tokens[pos].text ~= close then
          return nil
        end

        local c = tokens[pos]
        pos = pos + 1
        items[#items + 1] = { kind = 'bracket', open = t, close = c, items = inner, first = t, last = c }
      elseif t.kind == 'close' then
        return nil
      elseif t.text == 'match' and t.kind == 'ident' then
        local m = parse_match()

        if not m then
          return nil
        end

        items[#items + 1] = m
      else
        items[#items + 1] = { kind = 'token', token = t, first = t, last = t }
        pos = pos + 1
      end
    end

    return items
  end

  local nodes = parse_seq {}

  if not nodes or pos <= j then
    return nil
  end

  return nodes
end

local render_items

---@param node rocq-tools.fmt.Node
---@param ctx table
---@return rocq-tools.fmt.Doc
local function render_node(node, ctx)
  if node.kind == 'token' then
    return node.token.text
  end

  if node.kind == 'bracket' then
    if #node.items == 0 then
      return { node.open.text, space(node.open, node.close, ctx.glue_import), node.close.text }
    end

    local first = space(node.open, node.items[1].first, ctx.glue_import)
    local last = space(node.items[#node.items].last, node.close, ctx.glue_import)

    return doc.group { node.open.text, first, doc.align(render_items(node.items, ctx)), last, node.close.text }
  end

  -- match: head on one line, each arm on its own line under `match`, `end` under `match`.
  local parts = { render_items(node.head, ctx) }

  for _, arm in ipairs(node.arms) do
    parts[#parts + 1] = doc.hard

    if arm.bar then
      parts[#parts + 1] = arm.bar.text
      parts[#parts + 1] = ' '
    end

    -- A nested match as the whole arm body goes on its own line, 2 in.
    local items = arm.items
    local arrow

    for k, it in ipairs(items) do
      if it.kind == 'token' and it.token.text == '=>' then
        arrow = k
        break
      end
    end

    if arrow and arrow == #items - 1 and items[#items].kind == 'match' then
      parts[#parts + 1] = render_items(vim.list_slice(items, 1, arrow), ctx)
      parts[#parts + 1] = doc.nest(2, { doc.hard, render_node(items[#items], ctx) })
    else
      parts[#parts + 1] = doc.align(render_items(items, ctx))
    end
  end

  parts[#parts + 1] = doc.hard
  parts[#parts + 1] = node.finish.text

  return doc.align(parts)
end

---Items wrapped like a paragraph, breaking only where a line would get too long.
---@param items rocq-tools.fmt.Node[]
---@param ctx table
---@return rocq-tools.fmt.Doc
render_items = function(items, ctx)
  local parts = {}

  for k, node in ipairs(items) do
    local glued = k > 1 and space(items[k - 1].last, node.first, ctx.glue_import) == ''

    if glued then
      -- No break here, so the item joins the one before.
      parts[#parts] = { parts[#parts], render_node(node, ctx) }
    else
      if k > 1 then
        parts[#parts + 1] = doc.line
      end
      parts[#parts + 1] = render_node(node, ctx)
    end
  end

  return doc.fill(parts)
end

---@param nodes rocq-tools.fmt.Node[]
---@param text string
---@return integer|nil
local function find_top(nodes, text)
  for k, n in ipairs(nodes) do
    if n.kind == 'token' and n.token.text == text then
      return k
    end
  end
end

---The word that says what a sentence is, past `Local`, `Fail` and attributes.
---@param tokens rocq-tools.fmt.Token[]
---@return string
local function head_of(tokens)
  for _, t in ipairs(tokens) do
    if t.kind == 'ident' and not PREFIX[t.text] then
      return t.text
    end

    if t.kind ~= 'ident' and t.text ~= '#' and t.kind ~= 'open' and t.kind ~= 'close' then
      return t.text
    end
  end

  return ''
end

---Lays out one sentence.
---@param tokens rocq-tools.fmt.Token[] the sentence, dot included
---@param ctx table
---@return rocq-tools.fmt.Doc|nil nil when it should be copied as written
local function sentence_doc(tokens, ctx)
  local n = #tokens
  local nodes = M.parse(tokens, 1, n - 1)

  if not nodes or #nodes == 0 then
    return nil
  end

  local dot = tokens[n]
  local head = head_of(tokens)
  local tail = space(tokens[n - 1], dot, false) .. dot.text

  local assign = find_top(nodes, ':=')

  if INDUCTIVE[head] and assign then
    -- Header, then each constructor on its own line as `  | C ...`.
    local header = render_items(vim.list_slice(nodes, 1, assign), ctx)
    local body = vim.list_slice(nodes, assign + 1)

    if find_top(body, 'with') or find_top(body, 'where') then
      return nil
    end

    -- The first constructor may come without its `|`.
    local ctors = {}

    for _, node in ipairs(body) do
      if node.kind == 'token' and node.token.text == '|' then
        ctors[#ctors + 1] = { bar = node.token, items = {} }
      else
        if #ctors == 0 then
          ctors[1] = { items = {} }
        end

        local items = ctors[#ctors].items
        items[#items + 1] = node
      end
    end

    ---@type rocq-tools.fmt.Doc[]
    local parts = { doc.group(header) }

    for _, c in ipairs(ctors) do
      local line = {}

      if c.bar then
        line[#line + 1] = c.bar.text .. ' '
      end

      line[#line + 1] = doc.align(render_items(c.items, ctx))
      parts[#parts + 1] = doc.nest(2, { doc.hard, line })
    end

    if #ctors == 0 then
      return { doc.group(header), tail }
    end

    parts[#parts + 1] = tail

    return parts
  end

  if (DEFINITION[head] or head == 'Notation') and assign and assign < #nodes then
    local header = render_items(vim.list_slice(nodes, 1, assign), ctx)
    local body = vim.list_slice(nodes, assign + 1)
    local first = body[1]
    local structural = first.kind == 'match'
      or (first.kind == 'token' and (first.token.text == 'let' or first.token.text == 'fun'))

    if structural or head == 'Function' then
      return { doc.group(header), doc.nest(2, { doc.hard, render_items(body, ctx), tail }) }
    end

    return doc.group { header, doc.nest(2, { doc.line, render_items(body, ctx), tail }) }
  end

  if STATEMENT[head] then
    local colon = find_top(nodes, ':')

    if colon and colon < #nodes then
      local header = render_items(vim.list_slice(nodes, 1, colon), ctx)
      local stmt = vim.list_slice(nodes, colon + 1)
      return doc.group { header, doc.nest(2, { doc.line, render_items(stmt, ctx), tail }) }
    end
  end

  -- Everything else, tactics included, wraps like a paragraph with continuation lines 2 in.
  local body = render_items(nodes, ctx)

  return doc.nest(2, { body, tail })
end

---Text of tokens `first` to `last` as written, moved so it starts at column `col`.
---@param text string
---@param tokens rocq-tools.fmt.Token[]
---@param first integer
---@param last integer
---@param col integer
---@return string[]
local function verbatim(text, tokens, first, last, col)
  local s, e = tokens[first].s, tokens[last].e
  local line_start = s

  while line_start > 1 and text:byte(line_start - 1) ~= 10 do
    line_start = line_start - 1
  end

  local old_col = s - line_start

  -- A string over several lines keeps its column, since moving its lines would change it.
  -- Line ends inside a string keep their trailing spaces for the same reason.
  -- A comment moves as a whole, which only changes the indentation inside it.
  local keep_end = {}
  local multiline = false

  for k = first, last do
    local t = tokens[k]

    if t.kind == 'string' and t.text:find('\n', 1, true) then
      multiline = true
      local row = select(2, text:sub(s, t.s):gsub('\n', ''))
      local rows = select(2, t.text:gsub('\n', ''))

      for r = row + 1, row + rows do
        keep_end[r] = true
      end
    end
  end

  if multiline then
    col = old_col
  end

  local lines = vim.split(text:sub(s, e), '\n', { plain = true })
  local delta = col - old_col
  local out = { string.rep(' ', col) .. lines[1] }

  for k = 2, #lines do
    local line = lines[k]

    if delta > 0 then
      line = (line ~= '' and string.rep(' ', delta) or '') .. line
    elseif delta < 0 then
      local lead = #line:match('^ *')
      line = line:sub(math.min(-delta, lead) + 1)
    end

    out[k] = line
  end

  for k, l in ipairs(out) do
    if not keep_end[k] then
      out[k] = doc.rtrim(l)
    end
  end

  return out
end

---Whether a sentence lays out a custom notation over several lines on purpose.
---Hoare triples like `{{P}} c {{Q}}` and programs in `<{ ... }>` read best as written.
---@param stoks rocq-tools.fmt.Token[]
---@return boolean
local function custom_layout(stoks)
  local multiline = false
  local custom = false

  for k = 2, #stoks do
    local a, b = stoks[k - 1], stoks[k]

    if b.nl > 0 then
      multiline = true
    end

    if not b.ws and not wordy(a) and not wordy(b) and (a.text:find('[{}]') or b.text:find('[{}]')) then
      custom = true
    end
  end

  return multiline and custom
end

-- Laid out sentences, keyed by their source text and position, so formatting again only
-- lays out what changed. Cleared when it gets large, which keeps memory bounded.
local cache = {}
local cached = 0

---@param key string
---@param lines string[]
local function remember(key, lines)
  if cached >= 20000 then
    cache = {}
    cached = 0
  end

  cache[key] = lines
  cached = cached + 1
end

---Lays out the whole file.
---@param text string
---@param tokens rocq-tools.fmt.Token[]
---@param units rocq-tools.fmt.Unit[]
---@param opts { width: integer, indent: integer }
---@return string
function M.render(text, tokens, units, opts)
  local out = {}
  local width = opts.width
  local step = opts.indent

  local module_depth = 0
  local in_proof = false
  local proof_col = 0
  -- Open bullets and braces: { text, col, content }
  local stack = {}

  ---@class rocq-tools.fmt.Info
  ---@field kind 'code'|'comment'
  ---@field single? boolean a comment on one line
  ---@field head? string
  ---@field oneline? boolean
  ---@field proof_part? boolean
  ---@field opens_block? boolean
  ---@field closes_block? boolean

  ---@type rocq-tools.fmt.Info|nil
  local prev = nil
  local pending_bullet = nil

  local function content_col()
    if #stack > 0 then
      return stack[#stack].content
    end
    return proof_col + step
  end

  local function blank_before(unit, info)
    if not prev then
      return false
    end

    if prev.opens_block or info.closes_block then
      return false
    end

    local first_tok = tokens[unit.first]

    if unit.kind == 'comment' or prev.kind == 'comment' then
      return first_tok.nl >= 2
    end

    if info.proof_part then
      return false
    end

    if prev.proof_part and info.head == 'Proof' then
      return false
    end

    if info.head == prev.head and GROUPED[info.head] and info.oneline and prev.oneline then
      return false
    end

    return true
  end

  local function emit(lines, unit, info)
    if blank_before(unit, info) and #out > 0 and out[#out] ~= '' then
      out[#out + 1] = ''
    end

    for _, l in ipairs(lines) do
      out[#out + 1] = l
    end

    prev = info
  end

  for _, unit in ipairs(units) do
    local base = module_depth * step

    if unit.kind == 'comment' then
      local tok = tokens[unit.first]

      if pending_bullet and unit.trailing then
        local lines = vim.split(tok.text, '\n', { plain = true })
        lines[1] = string.rep(' ', pending_bullet.col) .. pending_bullet.text .. ' ' .. lines[1]
        emit(lines, pending_bullet.unit, { kind = 'code', proof_part = true })
        pending_bullet = nil
      elseif unit.trailing and #out > 0 and out[#out] ~= '' then
        local gap = text:sub(tokens[unit.first - 1].e + 1, tok.s - 1)
        local lines = vim.split(tok.text, '\n', { plain = true })

        out[#out] = out[#out] .. (gap ~= '' and gap or ' ') .. lines[1]

        for k = 2, #lines do
          out[#out + 1] = doc.rtrim(lines[k])
        end

        -- Code after the comment on the same line joins it, as in `Proof. (* FILL IN HERE *) Admitted.`
        prev = { kind = 'comment', single = #lines == 1 }
      else
        local col = in_proof and content_col() or base
        local lines = verbatim(text, tokens, unit.first, unit.last, col)
        emit(lines, unit, { kind = 'comment', single = #lines == 1 })
      end
    elseif unit.kind == 'bullet' then
      local b = tokens[unit.first].text
      local found = nil

      for k = #stack, 1, -1 do
        if stack[k].text == '{' then
          break
        end

        if stack[k].text == b then
          found = k
          break
        end
      end

      local col

      if found then
        col = stack[found].col
        for _ = #stack, found, -1 do
          table.remove(stack)
        end
      else
        -- Very deep bullets stop moving right at half the width, or nothing would fit.
        col = math.min(content_col() + step, math.floor(width / 2))
      end

      stack[#stack + 1] = { text = b, col = col, content = col + #b + 1 }
      pending_bullet = { text = b, col = col, unit = unit }
    elseif unit.kind == 'open' then
      local col = content_col()

      if pending_bullet then
        emit(
          { string.rep(' ', pending_bullet.col) .. pending_bullet.text },
          pending_bullet.unit,
          { kind = 'code', proof_part = true }
        )
        pending_bullet = nil
      end

      emit({ string.rep(' ', col) .. '{' }, unit, { kind = 'code', proof_part = true })
      stack[#stack + 1] = { text = '{', col = col, content = col + step }
    elseif unit.kind == 'close' then
      while #stack > 0 and stack[#stack].text ~= '{' do
        table.remove(stack)
      end

      local brace = table.remove(stack)
      local col = brace and brace.col or content_col()

      emit({ string.rep(' ', col) .. '}' }, unit, { kind = 'code', proof_part = true })
    else
      local stoks = vim.list_slice(tokens, unit.first, unit.last)
      local head = head_of(stoks)

      local col
      local proof_part = false

      if PROOF_END[head] then
        col = proof_col
        proof_part = true
      elseif head == 'Proof' then
        col = proof_col
        proof_part = true
        in_proof = true
        stack = {}
      elseif unit.proof then
        if not in_proof then
          in_proof = true
          stack = {}
        end

        col = content_col()
        proof_part = true
      else
        col = base
      end

      if head == 'End' and module_depth > 0 then
        module_depth = module_depth - 1
        col = module_depth * step
      end

      local lines
      local first_col = col

      if pending_bullet then
        first_col = pending_bullet.col
      end

      local key

      if unit.kind == 'sentence' and not unit.inner_comment then
        key = table.concat({
          first_col,
          width,
          pending_bullet and pending_bullet.text or '',
          tostring(stoks[1].fixed),
          text:sub(stoks[1].s, stoks[#stoks].e),
        }, '\0')
        lines = cache[key]
      end

      if not lines and key and not custom_layout(stoks) then
        local ok, d = pcall(sentence_doc, stoks, {
          glue_import = head == 'Require' or head == 'Import' or head == 'Export' or head == 'From',
        })

        if ok and d then
          if pending_bullet then
            d = { pending_bullet.text .. ' ', doc.align(d) }
          end

          lines = doc.render(d, width, first_col)
          remember(key, lines)
        end
      end

      if not lines then
        lines = verbatim(text, tokens, unit.first, unit.last, col)
        if pending_bullet then
          lines[1] = string.rep(' ', pending_bullet.col) .. pending_bullet.text .. ' ' .. vim.trim(lines[1])
        end
      end

      local info = {
        kind = 'code',
        head = head,
        oneline = #lines == 1,
        proof_part = proof_part or (pending_bullet ~= nil),
        opens_block = false,
        closes_block = head == 'End',
      }

      if not unit.proof and not proof_part and (STATEMENT[head] or DEFINITION[head]) then
        proof_col = col
      end

      local glue = prev and prev.kind == 'comment' and prev.single and tokens[unit.first].nl == 0

      if glue and #out > 0 then
        out[#out] = out[#out] .. ' ' .. vim.trim(lines[1])

        for k = 2, #lines do
          out[#out + 1] = lines[k]
        end

        prev = info
      else
        emit(lines, unit, info)
      end

      pending_bullet = nil

      if PROOF_END[head] and in_proof then
        in_proof = false
        stack = {}
      end

      -- `Module M.` and `Section S.` indent what follows, `Module M := N.` doesn't.
      local opens = head == 'Module' or head == 'Section'

      if opens then
        for _, t in ipairs(stoks) do
          if t.text == ':=' then
            opens = false
            break
          end
        end
      end

      if opens then
        module_depth = module_depth + 1
        prev.opens_block = true
      end
    end
  end

  if pending_bullet then
    out[#out + 1] = string.rep(' ', pending_bullet.col) .. pending_bullet.text
  end

  -- Exactly one newline at the end, no blank lines before it.
  while #out > 0 and out[#out] == '' do
    out[#out] = nil
  end

  if #out == 0 then
    return ''
  end

  return table.concat(out, '\n') .. '\n'
end

return M
