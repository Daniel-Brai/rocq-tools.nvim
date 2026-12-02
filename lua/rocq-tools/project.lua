---@mod rocq-tools.project new projects
---
---@brief [[
---`:Rocq new {name} [make|dune]` writes a project with a theory, a test file and a build.
---
---Tests are Rocq files whose proofs must check.
---
---`:Rocq test` builds them.
---@brief ]]

local util = require('rocq-tools.util')

local M = {}

---@param name string
---@return boolean
function M.valid_name(name)
  return name:match('^%a[%w_]*$') ~= nil
end

---@param name string
---@return string
local function module_name(name)
  return name:sub(1, 1):upper() .. name:sub(2)
end

---@param name string
---@return table<string, string> files relative path -> contents
local function common(name)
  local lib = module_name(name)

  return {
    ['.gitignore'] = table.concat({
      '*.vo',
      '*.vok',
      '*.vos',
      '*.glob',
      '*.aux',
      '.*.aux',
      '.lia.cache',
      '.nia.cache',
      'Makefile.rocq',
      'Makefile.rocq.conf',
      '.Makefile.rocq.d',
      '_build/',
      '',
    }, '\n'),

    ['theories/' .. lib .. '.v'] = table.concat({
      '(** * ' .. lib .. ' *)',
      '',
      'Fixpoint double (n : nat) : nat :=',
      '  match n with',
      '  | O => O',
      "  | S n' => S (S (double n'))",
      '  end.',
      '',
      'Theorem double_plus : forall n : nat, double n = n + n.',
      'Proof.',
      '  induction n as [| n IH].',
      '  - reflexivity.',
      '  - simpl. rewrite IH. rewrite <- plus_n_Sm. reflexivity.',
      'Qed.',
      '',
    }, '\n'),

    ['tests/Test' .. lib .. '.v'] = table.concat({
      'From ' .. lib .. ' Require Import ' .. lib .. '.',
      '',
      'Example double_two : double 2 = 4.',
      'Proof. reflexivity. Qed.',
      '',
    }, '\n'),
  }
end

---@param name string
---@return table<string, string>
local function make_files(name)
  local lib = module_name(name)
  local files = common(name)

  files['_RocqProject'] = table.concat({
    '-Q theories ' .. lib,
    '-Q tests ' .. lib .. 'Tests',
    '',
    'theories/' .. lib .. '.v',
    'tests/Test' .. lib .. '.v',
    '',
  }, '\n')

  files['Makefile'] = table.concat({
    'all: Makefile.rocq',
    '\t$(MAKE) -f Makefile.rocq',
    '',
    'test: all',
    '',
    'Makefile.rocq: _RocqProject',
    '\trocq makefile -f _RocqProject -o Makefile.rocq',
    '',
    'clean: Makefile.rocq',
    '\t$(MAKE) -f Makefile.rocq clean',
    '\trm -f Makefile.rocq Makefile.rocq.conf',
    '',
    '.PHONY: all test clean',
    '',
  }, '\n')

  return files
end

---@param name string
---@return table<string, string>
local function dune_files(name)
  local lib = module_name(name)
  local files = common(name)

  files['dune-project'] = '(lang dune 3.21)\n(using rocq 0.11)\n'

  files['theories/dune'] = '(rocq.theory\n (name ' .. lib .. '))\n'

  files['tests/dune'] = table.concat({
    '(rocq.theory',
    ' (name ' .. lib .. 'Tests)',
    ' (theories ' .. lib .. '))',
    '',
    '(rule',
    ' (alias runtest)',
    ' (deps (glob_files *.vo))',
    ' (action (progn)))',
    '',
  }, '\n')

  -- vsrocqtop finds the built theories through this file.
  files['_RocqProject'] = table.concat({
    '-Q _build/default/theories ' .. lib,
    '-Q _build/default/tests ' .. lib .. 'Tests',
    '',
  }, '\n')

  return files
end

---Writes a new project in `dir/name`.
---@param name string
---@param kind? 'make'|'dune' Default `make`.
---@param dir? string Default the working directory.
---@return string|nil root
function M.create(name, kind, dir)
  kind = kind or 'make'
  dir = dir or vim.fn.getcwd()

  if not M.valid_name(name) then
    util.notify('Project names start with a letter and hold letters, digits and _', vim.log.levels.ERROR)
    return nil
  end

  local root = vim.fs.joinpath(dir, name)

  if util.exists(root) then
    util.notify(root .. ' already exists', vim.log.levels.ERROR)
    return nil
  end

  local files

  if kind == 'dune' then
    files = dune_files(name)
  else
    files = make_files(name)
  end

  for rel, text in pairs(files) do
    local path = vim.fs.joinpath(root, rel)
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    local body = text:gsub('\n$', '')
    vim.fn.writefile(vim.split(body, '\n', { plain = true }), path)
  end

  return root
end

---`:Rocq new`, writes the project and opens its theory.
---@param name string|nil
---@param kind string|nil
function M.new(name, kind)
  local function go(n)
    local root = M.create(n, kind)

    if not root then
      return
    end

    -- `:cd` echoes the directory, which with the message below would ask to press ENTER
    vim.cmd.cd { root, mods = { silent = true } }
    vim.cmd.edit { vim.fs.joinpath(root, 'theories', module_name(n) .. '.v'), mods = { silent = true } }
    util.notify('Created ' .. root)
  end

  if name and name ~= '' then
    go(name)
    return
  end

  vim.ui.input({ prompt = 'Project name: ' }, function(input)
    if input and input ~= '' then
      go(input)
    end
  end)
end

return M
