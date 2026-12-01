local pp = require('rocq-tools.pp')

local function str(s)
  return { 'Ppcmd_string', s }
end

local function tag(name, doc)
  return { 'Ppcmd_tag', name, doc }
end

local function brk(n, off)
  return { 'Ppcmd_print_break', n, off }
end

local function box(mode, indent, items)
  return { 'Ppcmd_box', { mode, indent }, { 'Ppcmd_glue', items } }
end

-- 0 + n = n, as vsrocqtop sends it
local goal = box('Pp_hovbox', 0, {
  box('Pp_hovbox', 0, {
    str('0'),
    tag('constr.notation', str(' +')),
    brk(1, 0),
    tag('constr.variable', str('n')),
  }),
  tag('constr.notation', str(' =')),
  brk(1, 0),
  tag('constr.variable', str('n')),
})

describe('pp.render', function()
  it('puts a short term on one line', function()
    local lines = pp.render(goal, { width = 80 })
    assert.same({ '0 + n = n' }, lines)
  end)

  it('turns tags into highlight groups', function()
    local _, hls = pp.render(goal, { width = 80 })
    local groups = vim.tbl_map(function(h)
      return h.group
    end, hls)
    assert.same({ 'RocqConstrNotation', 'RocqConstrVariable', 'RocqConstrNotation', 'RocqConstrVariable' }, groups)
    assert.same({ line = 0, col = 4, end_col = 5, group = 'RocqConstrVariable' }, hls[2])
  end)

  it('breaks a hov box only where the rest does not fit', function()
    local long = box('Pp_hovbox', 2, { str('aaaa'), brk(1, 0), str('bbbb'), brk(1, 0), str('cccc') })
    assert.same({ 'aaaa bbbb', '  cccc' }, pp.render(long, { width = 10 }))
  end)

  it('breaks every break of an hv box that does not fit', function()
    local long = box('Pp_hvbox', 0, { str('aaaa'), brk(1, 0), str('bbbb'), brk(1, 0), str('cccc') })
    assert.same({ 'aaaa', 'bbbb', 'cccc' }, pp.render(long, { width = 10 }))
  end)

  it('keeps an h box on one line whatever the width', function()
    local long = box('Pp_hbox', 0, { str('aaaa'), brk(1, 0), str('bbbb') })
    assert.same({ 'aaaa bbbb' }, pp.render(long, { width = 4 }))
  end)

  it('breaks at a forced newline and indents to the box', function()
    local doc = box('Pp_hovbox', 2, { str('a'), { 'Ppcmd_force_newline' }, str('b') })
    assert.same({ 'a', '  b' }, pp.render(doc, { width = 80 }))
  end)

  it('shows deep boxes as [...]', function()
    assert.same({ '[...] = n' }, pp.render(goal, { width = 80, max_depth = 1 }))
  end)

  it('indents every line', function()
    assert.same({ '  0 + n = n' }, pp.render(goal, { width = 80, indent = 2 }))
  end)
end)

describe('pp.to_string', function()
  it('gives the plain text', function()
    assert.equal('0 + n = n', pp.to_string(goal))
  end)
end)

describe('pp.tag_group', function()
  it('names the group after the tag', function()
    assert.equal('RocqDiffAddedBg', pp.tag_group('diff.added.bg'))
    assert.equal('RocqTacticPrimitive', pp.tag_group('tactic.primitive'))
  end)
end)
