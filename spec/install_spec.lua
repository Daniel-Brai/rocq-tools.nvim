local config = require('rocq-tools.config.internal')
local install = require('rocq-tools.install')

describe('install.parse_env', function()
  it('reads the variables opam env prints', function()
    local output = table.concat({
      "OPAMSWITCH='default'; export OPAMSWITCH;",
      "PATH='/home/me/.opam/default/bin:/usr/bin'; export PATH;",
      '',
    }, '\n')

    assert.same({
      OPAMSWITCH = 'default',
      PATH = '/home/me/.opam/default/bin:/usr/bin',
    }, install.parse_env(output))
  end)

  it('unescapes single quotes', function()
    assert.same({ X = "it's" }, install.parse_env("X='it'\\''s'; export X;"))
  end)

  it('skips lines it does not know', function()
    assert.same({}, install.parse_env('# comment\nunset FOO\n'))
  end)
end)

describe('install.commands', function()
  local packages

  before_each(function()
    packages = config.install.packages
    config.install.packages = { 'rocq-prover', 'vsrocq-language-server' }
  end)

  after_each(function()
    config.install.packages = packages
  end)

  it('installs into the active switch', function()
    assert.same({ { 'opam', 'install', '--', 'rocq-prover', 'vsrocq-language-server' } }, install.commands(nil, true))
  end)

  it('installs into a switch that exists', function()
    assert.same(
      { { 'opam', 'install', '--switch=rocq', '--', 'rocq-prover', 'vsrocq-language-server' } },
      install.commands('rocq', true)
    )
  end)

  it('creates a missing switch first', function()
    assert.same({
      { 'opam', 'switch', 'create', '/data/rocq-tools/rocq', 'ocaml-base-compiler' },
      { 'opam', 'install', '--switch=/data/rocq-tools/rocq', '--', 'rocq-prover', 'vsrocq-language-server' },
    }, install.commands('/data/rocq-tools/rocq', false))
  end)

  it('passes names with shell characters through untouched', function()
    config.install.packages = { 'a;rm -rf ~' }
    local steps = install.commands("x'$(id)", false)
    assert.equal("x'$(id)", steps[1][4])
    assert.equal('a;rm -rf ~', steps[2][#steps[2]])
  end)
end)

describe('install.target', function()
  local switch

  before_each(function()
    switch = config.install.switch
  end)

  after_each(function()
    config.install.switch = switch
  end)

  it('is the active switch without install.switch', function()
    config.install.switch = false
    local target, exists = install.target()
    assert.is_nil(target)
    assert.is_true(exists)
  end)

  it('takes a path as a local switch', function()
    local dir = vim.fn.tempname()
    config.install.switch = dir

    local target, exists = install.target()
    assert.equal(vim.fs.normalize(dir), target)
    assert.is_false(exists)

    vim.fn.mkdir(dir .. '/_opam', 'p')
    local _, made = install.target()
    assert.is_true(made)
  end)
end)

describe('config.check', function()
  local check = require('rocq-tools.config.check')

  it('rejects install.switch = true', function()
    local cfg = vim.deepcopy(config)
    cfg.install.switch = true
    assert.truthy(check.validate(cfg))
  end)

  it('rejects a package that looks like a flag', function()
    local cfg = vim.deepcopy(config)
    cfg.install.packages = { '--destdir=/tmp' }
    assert.truthy(check.validate(cfg))
  end)

  it('rejects a switch that looks like a flag or ..', function()
    local cfg = vim.deepcopy(config)
    cfg.install.switch = '--root=/tmp'
    assert.truthy(check.validate(cfg))
    cfg.install.switch = '..'
    assert.truthy(check.validate(cfg))
  end)

  it('accepts versioned packages', function()
    local cfg = vim.deepcopy(config)
    cfg.install.packages = { 'rocq-prover.9.3.0', 'dune>=3.21' }
    assert.is_nil(check.validate(cfg))
  end)

  it('accepts a switch name', function()
    local cfg = vim.deepcopy(config)
    cfg.install.switch = 'rocq-tools'
    assert.is_nil(check.validate(cfg))
  end)
end)
