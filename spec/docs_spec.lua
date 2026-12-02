local docs = require('rocq-tools.docs')

local SAMPLE = {
  induction = { kind = 'tactic', syntax = 'induction term', summary = 'Induction.', example = 'x', url = 'u' },
  Print = { kind = 'command', syntax = 'Print qualid', summary = 'Print.', example = 'x', url = 'u' },
  ['Print Assumptions'] = {
    kind = 'command',
    syntax = 'Print Assumptions qualid',
    summary = 'Axioms.',
    example = 'x',
    url = 'u',
  },
  [';'] = { kind = 'tactical', syntax = 'tac ; tac', summary = 'Seq.', example = 'x', url = 'u' },
  ['-'] = { kind = 'tactical', syntax = '- tac', summary = 'Bullet.', example = 'x', url = 'u' },
  ['all:'] = { kind = 'tactical', syntax = 'all: tac', summary = 'All goals.', example = 'x', url = 'u' },
}

describe('docs.key_at', function()
  local real

  before_each(function()
    real = docs.data
    docs.data = function()
      return SAMPLE
    end
  end)

  after_each(function()
    docs.data = real
  end)

  it('finds a tactic under the cursor', function()
    assert.equal('induction', docs.key_at('  induction n as [| n IH].', 5))
  end)

  it('prefers a two-word command from either word', function()
    local line = 'Print Assumptions rev_involutive.'
    assert.equal('Print Assumptions', docs.key_at(line, 2))
    assert.equal('Print Assumptions', docs.key_at(line, 10))
  end)

  it('falls back to the single word', function()
    assert.equal('Print', docs.key_at('Print rev.', 1))
  end)

  it('ignores names it has no docs for', function()
    assert.is_nil(docs.key_at('  rewrite rev_app.', 12))
  end)

  it('knows tacticals and selectors', function()
    assert.equal(';', docs.key_at('  induction l; simpl.', 13))
    assert.equal('all:', docs.key_at('  all: auto.', 3))
  end)

  it('treats a dash as a bullet only at the start of a line', function()
    assert.equal('-', docs.key_at('  - reflexivity.', 2))
    assert.is_nil(docs.key_at('  rewrite <- IH.', 10))
  end)
end)

describe('docs.markdown', function()
  it('puts the syntax, summary, example and link in order', function()
    local md = docs.markdown('induction', {
      kind = 'tactic',
      syntax = 'induction term',
      summary = 'Proves by induction.',
      example = 'Lemma t : True. Proof. exact I. Qed.',
      url = 'https://example.invalid',
    })
    assert.truthy(md:find('^%*%*induction%*%* · tactic'))
    assert.truthy(md:find('Proves by induction.', 1, true))
    assert.truthy(md:find('**Example**', 1, true))
    assert.truthy(md:find('[Reference manual](https://example.invalid)', 1, true))
  end)
end)

describe('docs.data', function()
  it('gives every entry the fields hover needs', function()
    local data = require('rocq-tools.docs.data')
    local kinds = { tactic = true, command = true, term = true, attribute = true, tactical = true }
    local count = 0

    for key, doc in pairs(data) do
      count = count + 1
      assert(kinds[doc.kind], key .. ': kind')
      for _, field in ipairs { 'syntax', 'summary', 'example', 'url' } do
        assert(type(doc[field]) == 'string' and doc[field] ~= '', key .. ': ' .. field)
      end
      assert(doc.url:find('^https://rocq%-prover%.org/'), key .. ': url')
    end

    assert(count > 300, 'only ' .. count .. ' entries')
  end)
end)
