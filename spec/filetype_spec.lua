vim.opt.rtp:prepend(vim.fn.getcwd())
vim.cmd('runtime plugin/rocq-tools.lua')

---@param name string
---@param lines string[]
---@return string|nil
local function detect(name, lines)
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(buf, dir .. '/' .. name)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  local ft = vim.filetype.match { buf = buf }
  vim.api.nvim_buf_delete(buf, { force = true })

  return ft
end

describe('filetype detection', function()
  it('leaves Verilog alone', function()
    assert.equal('verilog', detect('top.v', { 'module top(input a);', 'endmodule' }))
  end)

  it('takes .v files that look like Rocq as rocq', function()
    assert.equal('rocq', detect('a.v', { 'Theorem t : True.', 'Proof. exact I. Qed.' }))
    assert.equal('rocq', detect('b.v', { '(* A comment first *)', 'Goal True. exact I. Qed.' }))
  end)

  it('knows project files', function()
    assert.equal('rocqproject', detect('_RocqProject', { '-Q . Demo' }))
    assert.equal('rocqproject', detect('_CoqProject', { '-Q . Demo' }))
  end)
end)
