---@mod rocq-tools.config plugin configuration
---
---@brief [[
---
---rocq-tools is a filetype plugin and needs no `setup` call.
---Set `vim.g.rocq_tools` to configure it.
---
---Example:
---
--->lua
------@type rocq-tools.Opts
---vim.g.rocq_tools = {
---  server = {
---    proof = { mode = 1 },
---  },
---  ui = {
---    position = 'right',
---  },
---}
---<
---
---`vim.g.rocq_tools` can also be a function that returns the table.
---
---The `server` table goes to vsrocqtop as is.
---
---Client fields this plugin doesn't set, like `on_attach`, can go in |vim.lsp.config()| under the name `vsrocq`.
---
---@brief ]]

local config = {}

---@type rocq-tools.Opts | fun():rocq-tools.Opts | nil
vim.g.rocq_tools = vim.g.rocq_tools

---@class rocq-tools.Opts
---@field cmd? string[] Command that starts the language server. Default `{ 'vsrocqtop' }`.
---@field root_markers? string[] Files that mark a project root.
---@field server? rocq-tools.server.Opts Settings sent to vsrocqtop.
---@field ui? rocq-tools.ui.Opts
---@field format? { width?: integer } The formatter's line width, 80 by default.
---@field keymaps? table<string, string|false>|false Buffer keys. Set one to `false` to drop it, or the whole table to `false` for none.
---@field install? rocq-tools.install.Opts How `:Rocq install` installs with opam.

---@class rocq-tools.install.Opts
---@field switch? string|false opam switch to install into and run from. `false` uses the active switch. A name opam doesn't know makes a switch under `stdpath("data")/rocq-tools/`.
---@field packages? string[] opam packages to install. Default `{ 'rocq-prover', 'vsrocq-language-server' }`. Add `'dune'` for dune projects.

---@class rocq-tools.server.Opts
---@field memory? { limit: integer } Memory limit in GB over which saved documents drop their state.
---@field interrupt? { preempt: boolean } Hover and queries interrupt checking.
---@field goals? rocq-tools.server.goals.Opts
---@field proof? rocq-tools.server.proof.Opts
---@field completion? { enable: boolean, unificationLimit: integer, algorithm: 0|1 }
---@field diagnostics? { full: boolean } Show info messages as diagnostics too.

---@class rocq-tools.server.goals.Opts
---@field auto? boolean Open the goals panel when a proof view arrives.
---@field display? 'List'|'Tabs' How several goals show up.
---@field messages? { full: boolean } Put errors and warnings in the panel's messages.
---@field maxDepth? integer Boxes this deep or deeper show as `[...]`.

---@class rocq-tools.server.proof.Opts
---@field mode? 0|1 0 is manual and 1 is continuous checking.
---@field pointInterpretationMode? 0|1 Interpret to point stops at the cursor (0) or at the next sentence (1).
---@field cursor? { sticky: boolean } Move the cursor when stepping.
---@field delegation? 'None'|'Skip'|'Delegate'
---@field workers? integer Workers for delegated proofs.
---@field block? boolean Stop checking at the first error.
---@field ['display-buttons']? boolean Show the buttons in the winbar.

---@class rocq-tools.ui.Opts
---@field position? 'right'|'left'|'top'|'bottom' Where the goals panel opens.
---@field size? number Panel size. A fraction of the editor, or columns or rows when above 1.
---@field focus? boolean Move into the panel when it opens.
---@field goals_open? 'all'|'first' Which goals start unfolded.
---@field highlight_processed? 'auto'|boolean Color checked text. `auto` does it in manual mode only.
---@field signs? boolean Mark checked lines in the sign column.
---@field sign_text? string
---@field error_flash? boolean Flash the sentence that stopped checking.
---@field lsp_folding? boolean Fold with the server's folding ranges.

return config
