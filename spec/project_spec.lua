local project = require('rocq-tools.project')

local function run(cmd, cwd)
  local out = vim.system(cmd, { cwd = cwd, text = true }):wait()
  return out.code, (out.stdout or '') .. (out.stderr or '')
end

local has_rocq = vim.fn.executable('rocq') == 1

describe('project.create', function()
  it('turns down names Rocq cannot load', function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, 'p')

    for _, name in ipairs { '2fast', 'my-lib', '' } do
      assert.is_nil(project.create(name, 'make', dir))
    end
    assert.same({}, vim.fn.readdir(dir))
  end)

  it("won't write over an existing directory", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. '/Demo', 'p')
    assert.is_nil(project.create('Demo', 'make', dir))
  end)

  if not has_rocq then
    pending('needs rocq to build the new projects', function() end)
    return
  end

  it('writes a make project whose tests pass', function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, 'p')

    local root = project.create('demo', 'make', dir)
    assert.is_truthy(root)
    assert.is_truthy(vim.uv.fs_stat(root .. '/theories/Demo.v'))

    local code, output = run({ 'make', 'test' }, root)
    assert.equal(0, code, output)
    assert.is_truthy(vim.uv.fs_stat(root .. '/tests/TestDemo.vo'))
  end)

  if vim.fn.executable('dune') == 1 then
    it('writes a dune project whose tests pass', function()
      local dir = vim.fn.tempname()
      vim.fn.mkdir(dir, 'p')

      local root = project.create('demo', 'dune', dir)
      local code, output = run({ 'dune', 'test' }, root)
      assert.equal(0, code, output)
    end)
  end
end)
