local hover = require('rocq-tools.hover')
local lexer = require('rocq-tools.fmt.lexer')

-- Binders of one sentence, without its dot
local function binders(sentence)
  local tokens = lexer.lex(sentence)
  local last = tokens[#tokens].kind == 'dot' and #tokens - 1 or #tokens
  return hover.binders(sentence, tokens, 1, last), tokens
end

local function find(list, name)
  for _, b in ipairs(list) do
    if b.name == name then
      return b
    end
  end
end

describe('hover.binders', function()
  it('reads a typed forall', function()
    local b = find(binders('Theorem t : forall n : nat, (n + 1) =? 0 = false.'), 'n')
    assert.equal('nat', b.type)
    assert.equal('forall', b.by)
  end)

  it('reads groups and leaves untyped names for Rocq to work out', function()
    local list = binders('Lemma rev_app : forall A (l1 l2 : list A), rev (l1 ++ l2) = rev l2 ++ rev l1.')
    assert.equal('list A', find(list, 'l1').type)
    assert.equal('list A', find(list, 'l2').type)
    local a = find(list, 'A')
    assert.is_nil(a.type)
    assert.equal('forall A (l1 l2 : list A), rev (l1 ++ l2) = rev l2 ++ rev l1', a.term)
  end)

  it('reads the parameters of a definition', function()
    local list = binders('Fixpoint rev {A} (l : list A) : list A := match l with [] => [] | x :: xs => [x] end.')
    assert.equal('list A', find(list, 'l').type)
    assert.equal('param', find(list, 'l').by)
    assert.equal('forall {A} (l : list A), list A', find(list, 'A').term)
  end)

  it('reads bare names before a colon', function()
    local b = find(binders('Definition f := fun n m : nat => n + m.'), 'm')
    assert.equal('nat', b.type)
    assert.equal('fun', b.by)
  end)

  it('skips a struct annotation', function()
    local list = binders('Fixpoint len (l : list nat) {struct l} : nat := 0.')
    assert.is_nil(find(list, 'struct'))
  end)
end)

describe('hover.binder_for', function()
  it('finds the binder a later use refers to', function()
    local list, tokens = binders('Theorem t : forall n : nat, n + 0 = n.')
    local use
    for i = #tokens, 1, -1 do
      if tokens[i].text == 'n' then
        use = i
        break
      end
    end
    assert.equal('nat', hover.binder_for(list, 'n', use).type)
  end)

  it('ignores names bound only after the cursor', function()
    local list = binders('Theorem t : forall n : nat, n = n.')
    assert.is_nil(hover.binder_for(list, 'n', 1))
  end)
end)

describe('hover.reaches_global', function()
  it('sees no global when Locate finds nothing', function()
    assert.is_nil(hover.reaches_global('No object of basename IH', 'IH'))
  end)

  it('sees no global the bare name cannot reach', function()
    local located = 'Constructor LF.Poly.MumbleGrumble.b'
      .. ' (shorter name to refer to it in current context is MumbleGrumble.b)'
    assert.is_nil(hover.reaches_global(located, 'b'))
  end)

  it('names a global the bare name reaches', function()
    assert.equal('Corelib.Init.Datatypes.cons', hover.reaches_global('Constructor Corelib.Init.Datatypes.cons', 'cons'))
  end)
end)

describe('hover.printed_type', function()
  it('reads a type from what Rocq printed', function()
    assert.equal('Type', hover.printed_type('forall (A : Type) (l1 l2 : list A), l1 = l2', 'A'))
    assert.equal('nat', hover.printed_type('forall n : nat, n = n', 'n'))
  end)
end)

describe('hover notations', function()
  local answer = table.concat({
    'Notation "{ A } + { B }" := (sumbool A B) (* A in scope _type_scope *) : type_scope'
      .. ' (default interpretation) (from Corelib.Init.Specif)',
    'Notation "x + y" := (Init.Nat.add x y) : nat_scope (default interpretation) (from Corelib.Init.Peano)',
    'Notation "x + y" := (sum x y) : type_scope',
  }, '\n')

  it('parses Locate', function()
    local list = hover.parse_locate(answer)
    assert.equal(3, #list)
    assert.same({
      pattern = 'x + y',
      meaning = '(Init.Nat.add x y)',
      scope = 'nat_scope',
      module = 'Corelib.Init.Peano',
      default = true,
    }, list[2])
  end)

  it('keeps the notations whose symbols are in the sentence', function()
    local fit = hover.fitting(hover.parse_locate(answer), '+', { ['('] = true, ['+'] = true })
    assert.equal(2, #fit)
    assert.equal('(Init.Nat.add x y)', fit[1].meaning)
  end)

  it('parses a notation in a custom entry', function()
    local list = hover.parse_locate(
      [[Notation "Gamma '|--' t '\in' T" (in custom stlc_tm) := (has_type Gamma t T) (from PLF.Norm)]]
    )
    assert.equal("Gamma '|--' t '\\in' T", list[1].pattern)
    assert.equal('(has_type Gamma t T)', list[1].meaning)
    assert.equal('has_type', hover.head(list[1]))
  end)

  it('names the constant behind a notation', function()
    local list = hover.parse_locate(answer)
    assert.equal('Init.Nat.add', hover.head(list[2]))
    assert.is_nil(hover.head({ pattern = '( x )', meaning = 'x' }))
  end)

  it('writes markdown with the constant type', function()
    local md = hover.notation_markdown('+', { hover.parse_locate(answer)[2] }, 'Init.Nat.add : nat -> nat -> nat')
    assert.truthy(md:find('Notation "x + y" := (Init.Nat.add x y) : nat_scope', 1, true))
    assert.truthy(md:find('Init.Nat.add : nat -> nat -> nat', 1, true))
    assert.truthy(md:find('From `Corelib.Init.Peano`.', 1, true))
  end)
end)

describe('hover.declared', function()
  local units = require('rocq-tools.fmt.units')
  local src = table.concat({
    'Fixpoint eqb (n m : nat) : bool := true.',
    'Notation "x =? y" := (eqb x y) (at level 70) : nat_scope.',
    'Theorem mult_n_0_m_0 : forall p q : nat, (p * 0) + (q * 0) = 0.',
    'Proof. intros p q. Qed.',
    'Inductive aevalR : nat -> nat -> Prop :=',
    '  | E_ANum (n : nat) : aevalR n n',
    "where \"e '==>' n\" := (aevalR e n) : type_scope.",
    'Goal 1 =? 1 = true. Qed.',
  }, '\n')
  local tokens = lexer.lex(src)
  local list = units.split(tokens)

  it('finds a notation declared above', function()
    local d = hover.declared(src, tokens, list, #tokens, { op = '=?' })
    assert.equal('Notation "x =? y" := (eqb x y) (at level 70) : nat_scope.', d.text)
    assert.equal(2, d.line)
  end)

  it('finds a notation from a where clause', function()
    assert.equal(5, hover.declared(src, tokens, list, #tokens, { op = '==>' }).line)
  end)

  it('shows a definition up to its body', function()
    local d = hover.declared(src, tokens, list, #tokens, { name = 'eqb' })
    assert.equal('Fixpoint eqb (n m : nat) : bool', d.text)
    local thm = hover.declared(src, tokens, list, #tokens, { name = 'mult_n_0_m_0' })
    assert.equal(3, thm.line)
  end)

  it('ignores declarations after the cursor', function()
    assert.is_nil(hover.declared(src, tokens, list, 3, { op = '=?' }))
  end)
end)
