local build = require('rocq-tools.build')

local function tmpdir()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')
  return dir
end

local function write(path, lines)
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  vim.fn.writefile(lines, path)
end

describe('build.parse_errors', function()
  it('reads errors with their place in the file', function()
    local output = table.concat({
      'File "./theories/A.v", line 3, characters 19-25:',
      'Error: No such goal.',
      '',
    }, '\n')

    local items = build.parse_errors(output, '/proj')
    assert.same({
      {
        filename = '/proj/theories/A.v',
        lnum = 3,
        col = 20,
        end_col = 26,
        type = 'E',
        text = 'No such goal.',
      },
    }, items)
  end)

  it('keeps messages that span lines and tells warnings apart', function()
    local output = table.concat({
      'File "/abs/B.v", line 7, characters 0-4:',
      'Warning: Notation "_ + _" was already used.',
      '[notation-overridden,parsing]',
      'File "/abs/B.v", line 9, characters 2-14:',
      'Error:',
      'Unable to unify "2" with "1".',
    }, '\n')

    local items = build.parse_errors(output, '/proj')
    assert.equal(2, #items)
    assert.equal('W', items[1].type)
    assert.equal('Notation "_ + _" was already used.\n[notation-overridden,parsing]', items[1].text)
    assert.equal('E', items[2].type)
    assert.equal('/abs/B.v', items[2].filename)
    assert.equal('Unable to unify "2" with "1".', items[2].text)
  end)

  it('finds nothing in clean output', function()
    assert.same({}, build.parse_errors('COQC theories/A.v\n', '/proj'))
  end)
end)

describe('build.project', function()
  it('picks dune when dune-project uses rocq', function()
    local dir = tmpdir()
    write(dir .. '/dune-project', { '(lang dune 3.21)', '(using rocq 0.11)' })
    write(dir .. '/theories/A.v', { '' })

    local project = build.project(dir .. '/theories/A.v')
    assert.equal('dune', project.kind)
    assert.equal(dir, project.root)
  end)

  it('picks make for a _RocqProject and notes the Makefile', function()
    local dir = tmpdir()
    write(dir .. '/_RocqProject', { '-Q . X' })
    write(dir .. '/Makefile', { 'all:' })
    write(dir .. '/A.v', { '' })

    local project = build.project(dir .. '/A.v')
    assert.equal('make', project.kind)
    assert.equal('Makefile', project.makefile)
    assert.equal(dir .. '/_RocqProject', project.project_file)
  end)

  it('treats a file with no project as a lone file', function()
    local dir = tmpdir()
    write(dir .. '/A.v', { '' })

    local project = build.project(dir .. '/A.v')
    assert.equal('file', project.kind)
    assert.equal(dir, project.root)
  end)
end)

describe('build.find_unfinished', function()
  it('finds Admitted, admit and axioms outside comments', function()
    local text = table.concat({
      'Lemma a : True.',
      'Proof. admit. Admitted.',
      '(* Admitted in a comment (* nested admit *) *)',
      'Axiom b : False.',
      'Definition admitted_ok := 1.',
      'Print Nat.admit.',
      '(* "*)" admit *)',
    }, '\n')

    local hits = vim.tbl_map(function(h)
      return { h.lnum, h.word }
    end, build.find_unfinished(text))

    assert.same({ { 2, 'admit' }, { 2, 'Admitted' }, { 4, 'Axiom' } }, hits)
  end)
end)
