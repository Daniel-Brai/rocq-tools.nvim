---@mod rocq-tools.highlights checked text
---
---@brief [[
---Marks what the server has checked, is checking and has queued.
---
---The sentence that stopped checking flashes red.
---
---It also says how far checking got, and sets the winbar colors from the colorscheme.
---@brief ]]

local config = require('rocq-tools.config.internal')
local util = require('rocq-tools.util')

local M = {}

local ns = vim.api.nvim_create_namespace('rocq.processed')
local flash_ns = vim.api.nvim_create_namespace('rocq.flash')

-- uri -> { prepared, processing, processed } as sent by the server
M.state = {}

local function hex(n)
  if not n then
    return nil
  end
  return { math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256 }
end

---@param rgb integer[]
---@return string
local function to_hex(rgb)
  return string.format('#%02x%02x%02x', rgb[1], rgb[2], rgb[3])
end

-- Mixes a color into the Normal background, so it works on any colorscheme.
local function blend(rgb, alpha)
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  local bg = hex(normal.bg)

  if not bg then
    if vim.o.background == 'light' then
      bg = { 255, 255, 255 }
    else
      bg = { 30, 30, 30 }
    end
  end

  local out = {}

  for i = 1, 3 do
    out[i] = math.floor(rgb[i] * alpha + bg[i] * (1 - alpha) + 0.5)
  end

  return to_hex(out)
end

function M.define_colors()
  local set = function(name, val)
    val.default = true
    vim.api.nvim_set_hl(0, name, val)
  end

  set('RocqProcessed', { bg = blend({ 0, 150, 0 }, 0.2) })
  set('RocqProcessing', { bg = blend({ 0, 0, 255 }, 0.3) })
  set('RocqPrepared', { bg = blend({ 0, 255, 255 }, 0.2) })
  set('RocqProcessedSign', { fg = '#20b2aa' })
  set('RocqProcessingSign', { fg = '#5f5fff' })
  set('RocqPreparedSign', { fg = '#00cccc' })

  for i = 1, 10 do
    vim.api.nvim_set_hl(0, 'RocqErrorFlash' .. i, { bg = blend({ 150, 0, 0 }, i / 10) })
  end

  -- Winbar chips: each takes the color of a highlight group, tinted onto the background
  local function fg(group, fallback)
    return hex(vim.api.nvim_get_hl(0, { name = group, link = false }).fg) or fallback
  end

  local text = fg('Normal', vim.o.background == 'light' and { 40, 40, 40 } or { 210, 210, 210 })
  local dim = fg('Comment', { 128, 128, 128 })
  local function chip(name, rgb, extra)
    local val = { fg = to_hex(rgb), bg = blend(rgb, 0.18) }
    for k, v in pairs(extra or {}) do
      val[k] = v
    end
    set(name, val)
  end

  local button_bg = blend(text, 0.09)
  local accent = fg('Function', { 100, 150, 255 })

  chip('RocqBarMode', accent, { bold = true })
  chip('RocqBarModeAuto', fg('String', { 120, 200, 120 }), { bold = true })
  chip('RocqBarOk', fg('DiagnosticOk', { 120, 200, 120 }))
  chip('RocqBarError', fg('DiagnosticError', { 230, 90, 90 }), { bold = true })
  chip('RocqBusy', fg('DiagnosticWarn', { 230, 180, 80 }))
  set('RocqButton', { fg = to_hex(text), bg = button_bg })
  set('RocqButtonDim', { fg = to_hex(dim), bg = button_bg })
  set('RocqButtonSep', { fg = blend(text, 0.25), bg = button_bg })
  set('RocqButtonStop', { fg = to_hex(fg('DiagnosticError', { 230, 90, 90 })), bg = button_bg, bold = true })
  set('RocqButtonOn', { fg = to_hex(accent), bg = blend(accent, 0.18), bold = true })

  local links = {
    RocqPanelTitle = 'Title',
    RocqPanelButton = 'Special',
    RocqPanelSection = 'Title',
    RocqPanelEmpty = 'Comment',
    RocqPanelHint = 'Comment',
    RocqGoalHeader = 'Function',
    RocqGoalSeparator = 'NonText',
    RocqTab = 'TabLine',
    RocqTabActive = 'TabLineSel',
    RocqMessageError = 'DiagnosticError',
    RocqMessageWarning = 'DiagnosticWarn',
    RocqMessageInfo = 'Normal',
    RocqMessageHint = 'DiagnosticHint',
    RocqEllipsis = 'Comment',
    RocqQueryName = 'Function',

    -- Tags in pretty printed terms
    RocqConstrKeyword = 'Keyword',
    RocqConstrNotation = 'Operator',
    RocqConstrVariable = 'Identifier',
    RocqConstrReference = 'Function',
    RocqConstrPath = 'Include',
    RocqConstrType = 'Type',
    RocqConstrEvar = 'Constant',
    RocqConstrPrimitive = 'Number',
    RocqModuleDefinition = 'Structure',
    RocqModuleKeyword = 'Keyword',
    RocqTacticKeyword = 'Statement',
    RocqTacticPrimitive = 'Statement',
    RocqTacticString = 'String',
    RocqDiffAdded = 'Added',
    RocqDiffAddedBg = 'DiffAdd',
    RocqDiffRemoved = 'Removed',
    RocqDiffRemovedBg = 'DiffDelete',
    RocqMessageErrorTag = 'DiagnosticError',
    RocqMessageWarningTag = 'DiagnosticWarn',
  }

  for name, target in pairs(links) do
    vim.api.nvim_set_hl(0, name, { link = target, default = true })
  end
end

local function backgrounds()
  local opt = config.ui.highlight_processed

  if opt == 'auto' then
    return config.server.proof.mode == 0
  end

  return opt == true
end

local KINDS = {
  { key = 'preparedRange', hl = 'RocqPrepared', sign = 'RocqPreparedSign', prio = 101 },
  { key = 'processingRange', hl = 'RocqProcessing', sign = 'RocqProcessingSign', prio = 102 },
  { key = 'processedRange', hl = 'RocqProcessed', sign = 'RocqProcessedSign', prio = 100 },
}

local function encoding_for(buf)
  local client = require('rocq-tools.lsp').client(buf)
  return client and client.offset_encoding or 'utf-16'
end

function M.apply(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local st = M.state[vim.uri_from_bufnr(buf)]

  if not st then
    return
  end

  local ui = config.ui
  local bg = backgrounds()
  local enc = encoding_for(buf)

  for _, kind in ipairs(KINDS) do
    for _, range in ipairs(st[kind.key] or {}) do
      local sr, sc = util.to_byte(buf, range.start, enc)
      local er, ec = util.to_byte(buf, range['end'], enc)

      if bg then
        pcall(vim.api.nvim_buf_set_extmark, buf, ns, sr, sc, {
          end_row = er,
          end_col = ec,
          hl_group = kind.hl,
          priority = kind.prio,
          hl_eol = false,
        })
      end

      if ui.signs then
        for row = sr, er do
          pcall(vim.api.nvim_buf_set_extmark, buf, ns, row, 0, {
            sign_text = ui.sign_text,
            sign_hl_group = kind.sign,
            priority = kind.prio,
          })
        end
      end
    end
  end
end

function M.update(result)
  M.state[result.uri] = {
    preparedRange = result.preparedRange,
    processingRange = result.processingRange,
    processedRange = result.processedRange,
  }
  local buf = util.buf_for_uri(result.uri)

  if buf then
    M.apply(buf)
  end
end

---Where checking has got to in `buf`, or nil when nothing is checked.
---@param buf integer
---@return lsp.Position|nil
function M.checked_end(buf)
  local st = M.state[vim.uri_from_bufnr(buf)]
  local last

  for _, range in ipairs(st and st.processedRange or {}) do
    local e = range['end']
    if not last or e.line > last.line or (e.line == last.line and e.character > last.character) then
      last = e
    end
  end

  return last
end

---Whether the server has anything queued, running or checked in `uri`.
---@param uri string
---@return boolean
function M.started(uri)
  local st = M.state[uri]

  if not st then
    return false
  end

  return #(st.preparedRange or {}) + #(st.processingRange or {}) + #(st.processedRange or {}) > 0
end

-- Whether the server is checking something in `buf`
function M.busy(buf)
  local st = M.state[vim.uri_from_bufnr(buf)]
  return st ~= nil and (#(st.processingRange or {}) > 0 or #(st.preparedRange or {}) > 0)
end

function M.reapply_all()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and util.is_rocq(buf) then
      M.apply(buf)
    end
  end
end

function M.clear_all()
  M.state = {}

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    end
  end
end

---Fades red in and out over the range.
function M.flash_error(uri, range)
  if not config.ui.error_flash then
    return
  end

  local buf = util.buf_for_uri(uri)

  if not buf then
    return
  end

  local enc = encoding_for(buf)
  local sr, sc = util.to_byte(buf, range.start, enc)
  local er, ec = util.to_byte(buf, range['end'], enc)
  local steps = {}

  for i = 1, 10 do
    table.insert(steps, i)
  end

  for i = 9, 1, -1 do
    table.insert(steps, i)
  end

  for n, level in ipairs(steps) do
    vim.defer_fn(function()
      if not vim.api.nvim_buf_is_valid(buf) then
        return
      end
      vim.api.nvim_buf_clear_namespace(buf, flash_ns, 0, -1)
      pcall(vim.api.nvim_buf_set_extmark, buf, flash_ns, sr, sc, {
        end_row = er,
        end_col = ec,
        hl_group = 'RocqErrorFlash' .. level,
        priority = 200,
      })
    end, (n - 1) * 50)
  end

  vim.defer_fn(function()
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_clear_namespace(buf, flash_ns, 0, -1)
    end
  end, #steps * 50)
end

return M
