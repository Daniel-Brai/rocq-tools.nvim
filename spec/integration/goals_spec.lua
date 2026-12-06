-- Runs the plugin against a real vsrocqtop.
-- It's skipped when vsrocqtop isn't installed.

-- luassert takes a failure message after the value. The lua-language-server stubs don't know that.
---@diagnostic disable: redundant-parameter

if vim.fn.executable('vsrocqtop') ~= 1 then
  describe('vsrocqtop', function()
    pending('vsrocqtop is not installed', function() end)
  end)
  return
end

local root = vim.fn.getcwd()
vim.opt.rtp:prepend(root)
vim.cmd('filetype plugin on')
vim.cmd('runtime plugin/rocq-tools.lua')

local SOURCE = {
  'Theorem plus_O_n : forall n : nat, 0 + n = n.',
  'Proof.',
  '  intros n. simpl.',
  '  reflexivity.',
  'Qed.',
  '',
  'Lemma later : False.',
  'Admitted.',
  '',
  'Check plus_O_n.',
  '',
  'Lemma two : True /\\ True.',
  'Proof. split. - exact I.',
}

local function wait(ms, cond)
  return vim.wait(ms, cond, 50)
end

local function panel_text()
  local goals = require('rocq-tools.goals')

  if not (goals.buf and vim.api.nvim_buf_is_valid(goals.buf)) then
    return ''
  end

  return table.concat(vim.api.nvim_buf_get_lines(goals.buf, 0, -1, false), '\n')
end

local function has_line(line)
  return vim.list_contains(vim.split(panel_text(), '\n', { plain = true }), line)
end

-- Text of the floating window that has focus, if any.
local function float_text()
  local win = vim.api.nvim_get_current_win()

  if vim.api.nvim_win_get_config(win).relative == '' then
    return nil
  end

  local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)

  return table.concat(lines, '\n')
end

local function at(row, col)
  vim.api.nvim_win_set_cursor(0, { row, col })
end

describe('a .v buffer', function()
  local buf
  setup(function()
    -- The same config nvim-lspconfig ships, registered before the plugin starts.
    -- The plugin must still attach to rocq buffers. Skipped when another spec started it already.
    if not require('rocq-tools.lsp').enabled then
      vim.lsp.config('vsrocq', { filetypes = { 'coq' }, root_markers = { '.git' } })
    end

    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, 'p')
    vim.fn.writefile(SOURCE, dir .. '/Demo.v')
    vim.cmd.edit(dir .. '/Demo.v')
    buf = vim.api.nvim_get_current_buf()

    local lsp = require('rocq-tools.lsp')
    assert.is_true(wait(15000, function()
      local client = lsp.client(buf)
      return client ~= nil and client.initialized
    end))

    -- vsrocqtop drops steps that arrive before it has parsed the document.
    vim.wait(1500)
  end)

  teardown(function()
    require('rocq-tools.lsp').stop()
  end)

  it('is a rocq buffer', function()
    assert.equal('rocq', vim.bo[buf].filetype)
  end)

  it('shows the goal after interpreting to the cursor', function()
    at(3, 11)
    vim.cmd('Rocq interpretToPoint')

    assert.is_true(
      wait(10000, function()
        return has_line('  0 + n = n')
      end),
      panel_text()
    )

    assert.is_true(has_line('  n : nat'), panel_text())
    assert.is_true(has_line('▾ Goal 1'), panel_text())
    assert.is_truthy(panel_text():find('Main 1', 1, true))
  end)

  it('marks checked text in the buffer', function()
    local ns = vim.api.nvim_get_namespaces()['rocq.processed']
    assert.is_true(wait(5000, function()
      return #vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {}) > 0
    end))
  end)

  it('hides hypotheses and folds a goal', function()
    local goals = require('rocq-tools.goals')
    local win = goals.win()
    assert.is_truthy(win)
    ---@cast win integer

    vim.api.nvim_set_current_win(win)
    local lines = vim.api.nvim_buf_get_lines(goals.buf, 0, -1, false)
    for i, line in ipairs(lines) do
      if line:find('Goal 1', 1, true) then
        vim.api.nvim_win_set_cursor(win, { i, 0 })
        break
      end
    end

    vim.api.nvim_feedkeys('c', 'x', false)
    assert.is_false(has_line('  n : nat'), panel_text())
    assert.is_true(has_line('▾ Goal 1  (context hidden)'), panel_text())

    vim.api.nvim_feedkeys('c', 'x', false)
    vim.api.nvim_feedkeys(vim.keycode('<CR>'), 'x', false)
    assert.is_true(has_line('▸ Goal 1'), panel_text())
    assert.is_false(has_line('  0 + n = n'), panel_text())

    vim.api.nvim_feedkeys(vim.keycode('<CR>'), 'x', false)
    assert.is_true(has_line('  0 + n = n'), panel_text())

    vim.api.nvim_set_current_win(vim.fn.bufwinid(buf))
  end)

  it('steps forward to the end of the proof', function()
    vim.cmd('Rocq stepForward')
    assert.is_true(
      wait(10000, function()
        return has_line('  n = n')
      end),
      panel_text()
    )

    vim.cmd('Rocq stepForward')
    assert.is_true(
      wait(10000, function()
        return panel_text():find('There are no more subgoals', 1, true) ~= nil
      end),
      panel_text()
    )
  end)

  it('steps back', function()
    vim.cmd('Rocq stepBackward')
    assert.is_true(
      wait(10000, function()
        return has_line('  n = n')
      end),
      panel_text()
    )
  end)

  it('answers :Rocq check in a float', function()
    vim.cmd('Rocq check Nat.add')

    local text
    assert.is_true(wait(5000, function()
      text = float_text()
      return text ~= nil
    end))
    assert.equal('Nat.add\n     : nat -> nat -> nat', text)

    vim.api.nvim_feedkeys('q', 'x', false)
    assert.is_nil(float_text())
  end)

  it('lists search results', function()
    local input = stub(vim.ui, 'input', function(_, on_confirm)
      on_confirm('(_ + 0)')
    end)
    vim.cmd('Rocq search')

    local text
    assert.is_true(
      wait(10000, function()
        text = float_text()
        return text ~= nil and text:find('plus_n_O', 1, true) ~= nil
      end),
      tostring(text)
    )

    vim.api.nvim_feedkeys('q', 'x', false)
    input:revert()
  end)

  it('shows unfocused goals once a subproof is done', function()
    vim.cmd('Rocq interpretToEnd')

    assert.is_true(
      wait(10000, function()
        return panel_text():find('Next unfocused goals', 1, true) ~= nil
      end),
      panel_text()
    )
    assert.is_truthy(panel_text():find('The subproof is complete.', 1, true))
  end)

  it('lists admitted proofs in the quickfix list', function()
    vim.fn.setqflist {}
    vim.cmd('Rocq admitted')

    local items = vim.tbl_map(function(item)
      return { item.lnum, item.text }
    end, vim.fn.getqflist())
    assert.same({ { 8, 'Admitted' } }, items)
    vim.cmd.cclose()
  end)

  it('jumps to a definition in the same file', function()
    vim.api.nvim_set_current_win(vim.fn.bufwinid(buf))
    at(10, 6)
    vim.lsp.buf.definition()

    assert.is_true(
      wait(8000, function()
        return vim.api.nvim_win_get_cursor(0)[1] == 1
      end),
      vim.inspect(vim.api.nvim_win_get_cursor(0))
    )
    assert.same({ 1, 8 }, vim.api.nvim_win_get_cursor(0))
  end)

  it('puts the server, Rocq version and mode in the status line', function()
    assert.is_true(wait(3000, function()
      return require('rocq-tools.status').rocq_version ~= nil
    end))

    local text = require('rocq-tools').statusline()
    assert.is_truthy(text:find('vsrocq-language-server', 1, true), text)
    assert.is_truthy(text:find(', rocq ', 1, true), text)
    assert.is_truthy(text:find('[Manual]', 1, true), text)
  end)
end)
