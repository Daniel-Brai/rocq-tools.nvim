local compat = require('rocq-tools.compat')

describe('compat.status', function()
  local function status(tool, v)
    return compat.status(tool, compat.parse(v))
  end

  it('places vsrocq versions in the window', function()
    assert.equal('old', status('vsrocq', '2.3.4'))
    assert.equal('supported', status('vsrocq', '2.4.0'))
    assert.equal('supported', status('vsrocq', '2.5.1'))
    assert.equal('supported', status('vsrocq', '2.5.9'))
    assert.equal('newer', status('vsrocq', '2.6.0'))
    assert.equal('newer', status('vsrocq', '3.0.0'))
    assert.equal('unknown', status('vsrocq', nil))
  end)

  it('places Rocq versions in the window', function()
    assert.equal('old', status('rocq', '8.20.1'))
    assert.equal('supported', status('rocq', '9.0.0'))
    assert.equal('supported', status('rocq', '9.3.0'))
    assert.equal('newer', status('rocq', '9.4.0'))
  end)

  it('reads versions with a suffix', function()
    assert.equal('supported', status('rocq', '9.1+rc1'))
  end)
end)

describe('compat.has', function()
  after_each(function()
    compat.server = nil
  end)

  it('assumes a feature while the server version is unknown', function()
    compat.server = nil
    assert.is_true(compat.has('interrupt'))
  end)

  it('gates features on the server version', function()
    compat.server = compat.parse('2.4.3')
    assert.is_false(compat.has('interrupt'))
    assert.is_false(compat.has('edit_wait'))

    compat.server = compat.parse('2.5.0')
    assert.is_true(compat.has('interrupt'))
    assert.is_false(compat.has('edit_wait'))

    compat.server = compat.parse('2.5.1')
    assert.is_true(compat.has('edit_wait'))
  end)

  it('rejects a feature it does not know', function()
    assert.has_error(function()
      compat.has('teleport')
    end)
  end)
end)

describe('compat.set_server', function()
  local notify

  before_each(function()
    notify = vim.notify
  end)

  after_each(function()
    vim.notify = notify
    compat.server = nil
  end)

  it('warns once about an old vsrocq', function()
    local msgs = {}
    vim.notify = function(msg)
      table.insert(msgs, msg)
    end

    compat.set_server { name = 'vsrocq-language-server', version = '2.3.4' }
    compat.set_server { name = 'vsrocq-language-server', version = '2.3.4' }

    assert.equal(1, #msgs)
    assert.truthy(msgs[1]:find('opam upgrade vsrocq-language-server', 1, true))
  end)

  it('stays quiet for a supported vsrocq', function()
    local msgs = {}
    vim.notify = function(msg)
      table.insert(msgs, msg)
    end

    compat.set_server { name = 'vsrocq-language-server', version = '2.5.1' }

    assert.same({}, msgs)
    assert.equal('2.5.1', tostring(compat.server))
  end)
end)
