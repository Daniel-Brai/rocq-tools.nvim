---@mod rocq-tools.pp pretty printing
---
---@brief [[
---Lays out the `Ppcmd_*` trees vsrocqtop sends to fit a width.
---
---Boxes follow Rocq's rules.
---
---  Pp_hbox    never breaks
---  Pp_vbox    breaks at every break
---  Pp_hvbox   breaks at all of its breaks or at none when it fits
---  Pp_hovbox  breaks only where the next piece wouldn't fit
---
---Tags like `constr.variable` become highlight groups like `RocqConstrVariable`.
---@brief ]]

local M = {}

local HUGE = 1e9

-- "constr.variable" -> "RocqConstrVariable"
function M.tag_group(tag)
  local parts = vim.split(tag, '.', { plain = true })
  local name = 'Rocq'

  for _, part in ipairs(parts) do
    for _, word in ipairs(vim.split(part, '-', { plain = true })) do
      name = name .. word:sub(1, 1):upper() .. word:sub(2)
    end
  end

  return name
end

-- Turns a Ppcmd tree into nodes:
--   { t = "text", s, hl } { t = "break", n, off } { t = "fnl" }
--   { t = "box", mode, indent, items, depth }
local function flatten(doc, hl, items, depth)
  if type(doc) ~= 'table' then
    return
  end

  local kind = doc[1]

  if kind == 'Ppcmd_string' then
    table.insert(items, { t = 'text', s = doc[2], hl = hl })
  elseif kind == 'Ppcmd_glue' then
    for _, child in ipairs(doc[2]) do
      flatten(child, hl, items, depth)
    end
  elseif kind == 'Ppcmd_box' then
    local spec = doc[2]
    local mode = spec[1]
    local indent = 0

    if mode ~= 'Pp_hbox' then
      indent = spec[2] or 0
    end

    local box = { t = 'box', mode = mode, indent = indent, items = {}, depth = depth }
    flatten(doc[3], hl, box.items, depth + 1)
    table.insert(items, box)
  elseif kind == 'Ppcmd_tag' then
    flatten(doc[3], M.tag_group(doc[2]), items, depth)
  elseif kind == 'Ppcmd_print_break' then
    table.insert(items, { t = 'break', n = doc[2], off = doc[3] })
  elseif kind == 'Ppcmd_force_newline' then
    table.insert(items, { t = 'fnl' })
  end
  -- Ppcmd_empty and Ppcmd_comment print nothing.
end

local function to_box(doc)
  local items = {}

  flatten(doc, nil, items, 0)

  if #items == 1 and items[1].t == 'box' then
    return items[1]
  end

  return { t = 'box', mode = 'Pp_hovbox', indent = 0, items = items, depth = 0 }
end

local function width_of(node, max_depth)
  if node.w then
    return node.w
  end

  local w

  if node.t == 'text' then
    w = vim.fn.strdisplaywidth(node.s)
  elseif node.t == 'break' then
    w = node.n
  elseif node.t == 'fnl' then
    w = HUGE
  elseif node.depth >= max_depth then
    w = 5 -- [...]
  else
    w = 0
    for _, child in ipairs(node.items) do
      w = w + width_of(child, max_depth)
    end
  end

  node.w = w

  return w
end

---@class rocq.PpOpts
---@field width? integer columns to fit in (default 80)
---@field max_depth? integer boxes at this depth or deeper print as [...] (default: no limit)
---@field indent? integer columns to put before every line

---Lays out a Ppcmd tree.
---@param doc table
---@param opts? rocq.PpOpts
---@return string[] lines
---@return { line: integer, col: integer, end_col: integer, group: string }[] highlights 0-based, byte columns
function M.render(doc, opts)
  opts = opts or {}
  local width = opts.width or 80
  local max_depth = opts.max_depth or HUGE
  local pad = string.rep(' ', opts.indent or 0)

  local lines = {}
  local hls = {}
  local cur = { pad }
  local bytes = #pad
  local col = opts.indent or 0

  local function emit(s, group)
    if s == '' then
      return
    end

    if group then
      table.insert(hls, { line = #lines, col = bytes, end_col = bytes + #s, group = group })
    end

    table.insert(cur, s)
    bytes = bytes + #s
    col = col + vim.fn.strdisplaywidth(s)
  end

  local function newline(indent)
    local text = table.concat(cur):gsub('%s+$', '')

    table.insert(lines, text)
    cur = { pad, string.rep(' ', indent) }
    bytes = #pad + indent
    col = (opts.indent or 0) + indent
  end

  -- Width of what follows item i up to the next break in the same box.
  local function segment(items, i)
    local w = 0

    for j = i + 1, #items do
      local item = items[j]

      if item.t == 'break' or item.t == 'fnl' then
        break
      end

      w = w + width_of(item, max_depth)
    end

    return w
  end

  local render_box
  render_box = function(box)
    if box.depth >= max_depth then
      emit('[...]', 'RocqEllipsis')
      return
    end

    local base = col - (opts.indent or 0)
    local inner = base + box.indent
    local fits = col + width_of(box, max_depth) <= width

    for i, item in ipairs(box.items) do
      if item.t == 'text' then
        emit(item.s, item.hl)
      elseif item.t == 'box' then
        render_box(item)
      elseif item.t == 'fnl' then
        newline(inner)
      elseif item.t == 'break' then
        local broken

        if box.mode == 'Pp_hbox' then
          broken = false
        elseif box.mode == 'Pp_vbox' then
          broken = true
        elseif box.mode == 'Pp_hvbox' then
          broken = not fits
        else
          broken = col + item.n + segment(box.items, i) > width
        end

        if broken then
          newline(inner + item.off)
        else
          emit(string.rep(' ', item.n))
        end
      end
    end
  end

  render_box(to_box(doc))
  local last = table.concat(cur):gsub('%s+$', '')
  table.insert(lines, last)

  return lines, hls
end

---The document on one line, without highlights.
---@param doc table
---@return string
function M.to_string(doc)
  local lines = M.render(doc, { width = HUGE })
  return table.concat(lines, '\n')
end

return M
