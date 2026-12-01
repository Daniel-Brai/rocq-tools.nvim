---@toc rocq-tools.contents

---@mod rocq-tools.intro Introduction
---@brief [[
---rocq-tools brings the Rocq Prover to Neovim with vsrocqtop.
---
---You get the goals panel, step by step checking, queries, quick fixes, building and testing.
---
---It's a filetype plugin and needs no `setup` call.
---
---See |rocq-tools.config| to change how it works.
---@brief ]]

---@mod rocq-tools
---
---@brief [[
---
---Commands:
---
---                                                                       *:Rocq*
--- ':Rocq' with no argument opens a picker with every subcommand.
---
--- Checking
--- 'stepForward'       Check the next sentence.
--- 'stepBackward'      Undo the last checked sentence.
--- 'interpretToPoint'  Check up to the cursor.
--- 'interpretToEnd'    Check the whole file.
--- 'interrupt'         Stop checking.
--- 'reset'             Reset Rocq for this file.
--- 'mode'              Switch between manual and continuous checking.
--- 'goals'             Show or hide the goals panel.
---
--- Queries
--- 'search {pattern}?'  Live search in Telescope.
--- 'about {name}?'      About a name.
--- 'check {term}?'      Type of a term.
--- 'locate {name}?'     Where a name comes from.
--- 'print {name}?'      Definition of a name.
--- 'query'              Pick the kind of query.
--- 'queries'            Earlier queries and their answers.
---                      Without an argument a query asks for one.
---                      The word under the cursor is the default.
---
--- Navigation and fixes
--- 'proofs'   Jump to a proof.
--- 'steps'    Jump to a proof step.
--- 'fix'      Quick fixes vsrocqtop suggests on this line.
---            They also show up in |vim.lsp.buf.code_action()|.
---
--- Projects
--- 'build'            Build the project. Errors go to the quickfix list.
--- 'compile'          Compile this file.
--- 'test'             Run the tests and list what's still admitted.
--- 'clean'            Remove build output.
--- 'admitted'         List Admitted, admit and axioms in the quickfix list.
--- 'buildLog'         Output of the last build.
--- 'new {name} {kind}?'  Create a project. `kind` is `make` or `dune`, `make` by default.
---
--- Troubleshooting
--- 'settings'       Change settings. Changes are kept across sessions.
--- 'setup'          Versions and paths.
--- 'log'            Debug messages from vsrocqtop.
--- 'lspLog'         The Neovim LSP log.
--- 'documentState'  What vsrocqtop knows about this file.
--- 'start' 'stop' 'restart'  Control vsrocqtop.
--- 'manual' 'help'  Rocq reference manual and this help.
---
---@brief ]]

local M = {}

---Check the next sentence.
M.step_forward = function()
  require('rocq-tools.lsp').step_forward()
end

---Undo the last checked sentence.
M.step_backward = function()
  require('rocq-tools.lsp').step_backward()
end

---Check up to the cursor.
M.interpret_to_point = function()
  require('rocq-tools.lsp').interpret_to_point()
end

---Check the whole file.
M.interpret_to_end = function()
  require('rocq-tools.lsp').interpret_to_end()
end

---Show or hide the goals panel.
M.toggle_goals = function()
  require('rocq-tools.goals').toggle()
end

---Run a query.
---@param kind rocq-tools.QueryKind
---@param pattern string
M.query = function(kind, pattern)
  require('rocq-tools.query').run(kind, pattern)
end

---Text for a status line.
---
---It's empty outside .v buffers.
---@return string
M.statusline = function()
  return require('rocq-tools.status').statusline()
end

return M
