-- luassert takes a failure message after the value. The lua-language-server stubs don't know that.
---@diagnostic disable: redundant-parameter

local fmt = require('rocq-tools.fmt')

---@param lines string[]
---@return string
local function format(lines)
  local out, err = fmt.format(table.concat(lines, '\n') .. '\n')
  assert(out, err)
  return out
end

---@param lines string[]
---@return string
local function text(lines)
  return table.concat(lines, '\n') .. '\n'
end

describe('the formatter', function()
  it('never adds a token, not even a leading bar', function()
    assert.equal(
      text { 'Inductive color : Type :=', '  red', '  | green.' },
      format { 'Inductive color : Type := red | green.' }
    )
  end)

  it('never splits a notation token that goes on with letters', function()
    local out = format { 'Lemma l : forall b bv, b ==>b bv <-> b = bv.' }
    assert.truthy(out:find('==>b bv', 1, true), out)
  end)

  it('never splits a pattern variable or a custom notation bracket', function()
    local out = format {
      'Ltac f := match goal with | |- ?P => idtac end.',
      'Definition p := <{ x }>.',
    }
    assert.truthy(out:find('?P', 1, true), out)
    assert.truthy(out:find('<{', 1, true), out)
    assert.is_nil(out:find('? P', 1, true), out)
  end)

  it('keeps comments as written', function()
    local out = format {
      '(** * A title *)',
      '',
      '(* A note',
      '   over two lines. *)',
      'Definition one := 1.',
    }
    assert.truthy(out:find('(** * A title *)', 1, true))
    assert.truthy(out:find('(* A note\n   over two lines. *)', 1, true))
  end)

  it('keeps code that shares a line with a comment on that line', function()
    assert.equal(
      text { 'Theorem t : True.', 'Proof. (* FILL IN HERE *) Admitted.' },
      format { 'Theorem t : True.', 'Proof. (* FILL IN HERE *) Admitted.' }
    )
  end)

  it('leaves an empty file empty', function()
    assert.equal('', fmt.format(''))
  end)

  it('puts each sentence of a proof on its own line, indented', function()
    assert.equal(
      text {
        'Example plus_0 : 0 + 1 = 1.',
        'Proof.',
        '  simpl.',
        '  reflexivity.',
        'Qed.',
      },
      format { 'Example plus_0:   0+1 = 1.', 'Proof. simpl. reflexivity.  Qed.' }
    )
  end)

  it('spaces binders and operators', function()
    assert.equal(
      text { 'Definition f (n : nat) (m : nat) : nat := n + m.' },
      format { 'Definition f (n:nat) (m:nat):nat:=n+m.' }
    )
  end)

  it('lays out a match vertically under its definition', function()
    assert.equal(
      text {
        'Definition negb (b : bool) : bool :=',
        '  match b with',
        '  | true => false',
        '  | false => true',
        '  end.',
      },
      format { 'Definition negb (b:bool) : bool := match b with | true => false | false => true end.' }
    )
  end)

  it('puts one constructor on each line', function()
    assert.equal(
      text { 'Inductive color : Type :=', '  | red', '  | green.' },
      format { 'Inductive color : Type := | red | green.' }
    )
  end)

  it('indents bullets with their tactics after the bullet', function()
    assert.equal(
      text {
        'Theorem t : True /\\ True.',
        'Proof.',
        '  split.',
        '    - exact I.',
        '    - exact I.',
        'Qed.',
      },
      format { 'Theorem t : True /\\ True.', 'Proof. split. - exact I. - exact I. Qed.' }
    )
  end)

  it('gives the same result when run again', function()
    local once = format {
      'Fixpoint add (n m:nat) : nat := match n with | O => m | S p => S (add p m) end.',
      'Theorem add_0 : forall n, add n 0 = n. Proof. intros n. induction n as [|n IH].',
      '- reflexivity. - simpl. rewrite IH. reflexivity. Qed.',
    }
    assert.equal(once, format(vim.split(once, '\n', { plain = true })))
  end)

  it('changes only the lines that need it', function()
    local edits = fmt.edits(
      { 'Definition a := 1.', 'Definition b:=2.' },
      { 'Definition a := 1.', 'Definition b := 2.' }
    )
    assert.equal(1, #edits)
    assert.equal(1, edits[1].range.start.line)
  end)
end)
