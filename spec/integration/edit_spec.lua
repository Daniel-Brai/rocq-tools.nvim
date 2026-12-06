-- Edits while vsrocqtop checks. Since 2.5.1 an edit cancels the checks still pending.
-- These make sure the stepping queue and its retries in lsp.lua stay right around that.
-- It's skipped when vsrocqtop isn't installed.

---@diagnostic disable: redundant-parameter

if vim.fn.executable('vsrocqtop') ~= 1 then
  describe('edits while checking', function()
    pending('vsrocqtop is not installed', function() end)
  end)
  return
end

local root = vim.fn.getcwd()
vim.opt.rtp:prepend(root)
vim.cmd('filetype plugin on')
vim.cmd('runtime plugin/rocq-tools.lua')

local lsp = require('rocq-tools.lsp')
local hl = require('rocq-tools.highlights')
local config = require('rocq-tools.config.internal')

local DEFS = {
  'Definition a := 1.',
  'Definition b := 2.',
  'Definition c := 3.',
  'Definition d := 4.',
  'Definition e := 5.',
}

-- About three seconds of checking, and nothing big printed.
local SLOW = 'Definition slow : Nat.pow 2 19 = 524288 := eq_refl.'

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, 'p')
local count = 0

---Opens `lines` in a new file. Doesn't wait for the server.
local function open(lines)
  count = count + 1
  local path = ('%s/Edit%d.v'):format(dir, count)
  vim.fn.writefile(lines, path)
  vim.cmd.edit(path)
  return vim.api.nvim_get_current_buf()
end

local function attached(buf)
  return vim.wait(15000, function()
    local c = lsp.client(buf)
    return c ~= nil and c.initialized
  end, 20)
end

---Waits until nothing is queued or running and the checked end stays put for `quiet` ms.
---@return lsp.Position|nil
local function settle(buf, quiet)
  quiet = quiet or 1500
  local last, since = nil, vim.uv.now()

  vim.wait(30000, function()
    local e = hl.checked_end(buf)
    local key = e and (e.line .. ':' .. e.character) or '-'

    if key ~= last or hl.busy(buf) then
      last, since = key, vim.uv.now()
      return false
    end

    return vim.uv.now() - since >= quiet
  end, 50)

  return hl.checked_end(buf)
end

local function errors(buf)
  return vim.diagnostic.get(buf, { severity = vim.diagnostic.severity.ERROR })
end

local function step(n)
  for _ = 1, n do
    lsp.step_forward()
  end
end

local function append(buf, lines)
  vim.api.nvim_buf_set_lines(buf, -1, -1, false, lines)
end

local function show(e)
  return e and (e.line .. ':' .. e.character) or 'nothing'
end

describe('edits while checking', function()
  before_each(function()
    config.server.proof.mode = 0
  end)

  after_each(function()
    vim.cmd('silent! %bwipe!')
  end)

  -- Stop the servers but leave the config enabled, so specs that run after this one get a server.
  teardown(function()
    config.server.proof.mode = 0

    -- A graceful stop lets the server finish what it sent, so nothing errors in the next spec.
    for _, client in ipairs(vim.lsp.get_clients { name = lsp.NAME }) do
      client:stop()
    end

    vim.wait(5000, function()
      return #vim.lsp.get_clients { name = lsp.NAME } == 0
    end, 50)
    vim.wait(300)
  end)

  it('checks exactly the queued steps of a file that just opened', function()
    local buf = open(DEFS)
    step(3)
    assert.is_true(attached(buf))

    local e = settle(buf)
    assert.same({ line = 2, character = 18 }, e, show(e))
  end)

  it('checks the queued steps when an edit lands right after them', function()
    local buf = open(DEFS)
    assert.is_true(attached(buf))
    step(3)

    vim.wait(100)
    append(buf, { '(* typed while it starts *)' })

    local e = settle(buf)
    assert.is_truthy(e, 'nothing was checked')
    assert.same({ line = 2, character = 18 }, e, show(e))
    assert.equal(0, #errors(buf))
  end)

  it('recovers when an edit after the slow part cancels checking', function()
    local lines = vim.list_extend({ SLOW }, DEFS)
    local buf = open(lines)
    assert.is_true(attached(buf))
    settle(buf, 500)

    lsp.interpret_to_end()
    assert.is_true(vim.wait(5000, function()
      return hl.busy(buf)
    end, 20))

    append(buf, { 'Definition f := 6.' })

    settle(buf)
    assert.is_false(hl.busy(buf), 'still busy after the edit')

    lsp.interpret_to_end()
    local e = settle(buf)
    assert.same({ line = 6, character = 18 }, e, show(e))
    assert.equal(0, #errors(buf))
  end)

  it('drops checked state from an edit above it and steps again from there', function()
    local buf = open(vim.list_extend({ SLOW }, DEFS))
    assert.is_true(attached(buf))
    settle(buf, 500)

    lsp.interpret_to_end()
    assert.is_true(vim.wait(5000, function()
      return hl.busy(buf)
    end, 20))

    -- Rename `b` while the slow sentence still runs.
    vim.api.nvim_buf_set_lines(buf, 2, 3, false, { 'Definition bb := 2.' })

    local e = settle(buf)
    assert.is_false(hl.busy(buf))
    assert.is_true(e == nil or e.line < 2, 'checked text past the edit: ' .. show(e))

    lsp.interpret_to_end()
    e = settle(buf)
    assert.same({ line = 5, character = 18 }, e, show(e))
  end)

  it('steps over text typed in the same moment', function()
    local buf = open(DEFS)
    assert.is_true(attached(buf))
    settle(buf, 500)

    step(2)
    local e = settle(buf)
    assert.same({ line = 1, character = 18 }, e, show(e))

    vim.api.nvim_buf_set_lines(buf, 2, 2, false, { 'Definition new := 0.' })
    step(1)

    e = settle(buf)
    assert.same({ line = 2, character = 20 }, e, show(e))
  end)

  it('keeps up with typing in continuous mode', function()
    config.server.proof.mode = 1
    local buf = open(DEFS)
    assert.is_true(attached(buf))
    settle(buf, 500)

    vim.api.nvim_win_set_cursor(0, { 5, 17 })
    lsp.interpret_to_point()

    for i = 1, 15 do
      append(buf, { ('Definition t%d := %d.'):format(i, i) })
      vim.api.nvim_win_set_cursor(0, { vim.api.nvim_buf_line_count(buf), 0 })
      lsp.cursor_moved(buf)
      vim.wait(30)
    end

    local e = settle(buf)
    assert.is_false(hl.busy(buf))
    assert.is_truthy(e)
    assert.is_true(e.line >= 18, show(e))
    assert.equal(0, #errors(buf))
  end)
end)
