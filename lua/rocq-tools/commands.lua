---@mod rocq-tools.commands the :Rocq command and keys
---
---@brief [[
---`:Rocq {subcommand}` runs every action, and `:Rocq` alone picks one from a list.
---
---Each action has a `<Plug>` mapping, and the `keymaps` config binds keys to them in .v buffers.
---
---The right-click menu gets the common actions in .v buffers.
---@brief ]]

local util = require('rocq-tools.util')

local M = {}

local function lsp()
  return require('rocq-tools.lsp')
end

local function query(kind)
  return function(args)
    local q = require('rocq-tools.query')
    local pattern = table.concat(args, ' ')

    if pattern ~= '' then
      q.run(kind, pattern)
    else
      q.prompt(kind)
    end
  end
end

local function scratch(name, lines, filetype)
  vim.cmd('botright new')

  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].swapfile = false
  pcall(vim.api.nvim_buf_set_name, buf, name)

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  if filetype then
    vim.bo[buf].filetype = filetype
  end
end

---@class rocq-tools.Subcommand
---@field impl fun(args: string[])
---@field complete? fun(arg_lead: string): string[]
---@field desc string

---@type table<string, rocq-tools.Subcommand>
M.subcommands = {
  stepForward = {
    desc = 'Check the next sentence',
    impl = function()
      lsp().step_forward()
    end,
  },
  stepBackward = {
    desc = 'Undo the last checked sentence',
    impl = function()
      lsp().step_backward()
    end,
  },
  interpretToPoint = {
    desc = 'Check up to the cursor',
    impl = function()
      lsp().interpret_to_point()
    end,
  },
  interpretToEnd = {
    desc = 'Check the whole file',
    impl = function()
      lsp().interpret_to_end()
    end,
  },
  interrupt = {
    desc = 'Stop checking',
    impl = function()
      lsp().interrupt()
    end,
  },
  reset = {
    desc = 'Reset Rocq for this file',
    impl = function()
      lsp().reset()
    end,
  },

  goals = {
    desc = 'Show or hide the goals panel',
    impl = function()
      require('rocq-tools.goals').toggle()
    end,
  },

  search = { desc = 'Search for a pattern', impl = query('search') },
  about = { desc = 'About a name', impl = query('about') },
  check = { desc = 'Type of a term', impl = query('check') },
  locate = { desc = 'Where a name comes from', impl = query('locate') },
  print = { desc = 'Definition of a name', impl = query('print') },
  query = {
    desc = 'Pick a query',
    impl = function()
      require('rocq-tools.query').prompt_any()
    end,
  },
  queries = {
    desc = 'Earlier queries',
    impl = function()
      require('rocq-tools.query').pick_history()
    end,
  },

  format = {
    desc = 'Format this file',
    impl = function()
      vim.lsp.buf.format { name = require('rocq-tools.helper').NAME }
    end,
  },
  proofs = {
    desc = 'Jump to a proof',
    impl = function()
      require('rocq-tools.proofs').pick(false)
    end,
  },
  steps = {
    desc = 'Jump to a proof step',
    impl = function()
      require('rocq-tools.proofs').pick(true)
    end,
  },
  fix = {
    desc = 'Quick fixes on this line',
    impl = function()
      require('rocq-tools.fix').pick()
    end,
  },

  mode = {
    desc = 'Switch between manual and continuous checking',
    impl = function()
      require('rocq-tools.settings').toggle_mode()
    end,
  },
  settings = {
    desc = 'Change settings',
    impl = function()
      require('rocq-tools.settings').menu()
    end,
  },

  build = {
    desc = 'Build the project',
    impl = function()
      require('rocq-tools.build').build()
    end,
  },
  compile = {
    desc = 'Compile this file',
    impl = function()
      require('rocq-tools.build').compile()
    end,
  },
  test = {
    desc = 'Run the tests',
    impl = function()
      require('rocq-tools.build').test()
    end,
  },
  clean = {
    desc = 'Remove build output',
    impl = function()
      require('rocq-tools.build').clean()
    end,
  },
  admitted = {
    desc = 'List what is admitted or assumed',
    impl = function()
      require('rocq-tools.build').admitted()
    end,
  },
  buildLog = {
    desc = 'Output of the last build',
    impl = function()
      local last = require('rocq-tools.build').last
      local lines = { '$ ' .. table.concat(last.cmd, ' '), '' }
      vim.list_extend(lines, vim.split(last.output, '\n', { plain = true }))
      scratch('Rocq build log', lines)
    end,
  },
  new = {
    desc = 'Create a project',
    impl = function(args)
      require('rocq-tools.project').new(args[1], args[2])
    end,
    complete = function(arg_lead)
      return vim.tbl_filter(function(k)
        return vim.startswith(k, arg_lead)
      end, { 'make', 'dune' })
    end,
  },

  documentState = {
    desc = 'Document state, for troubleshooting',
    impl = function()
      lsp().document_state(function(err, result)
        vim.schedule(function()
          if err or not result then
            util.notify(err and err.message or 'No document state', vim.log.levels.ERROR)
            return
          end
          scratch('Rocq document state', vim.split(result.document, '\n', { plain = true }))
        end)
      end)
    end,
  },
  log = {
    desc = 'Debug messages from vsrocqtop',
    impl = function()
      scratch('Rocq log', vim.list_extend({}, lsp().log))
    end,
  },
  lspLog = {
    desc = 'Neovim LSP log',
    impl = function()
      vim.cmd.edit(vim.lsp.log.get_filename())
    end,
  },
  setup = {
    desc = 'Versions and paths, for bug reports',
    impl = function()
      scratch('Rocq setup', require('rocq-tools.status').setup_info(), 'markdown')
    end,
  },
  manual = {
    desc = 'Open the Rocq reference manual',
    impl = function()
      vim.ui.open('https://rocq-prover.org/doc/master/refman/index.html')
    end,
  },
  help = {
    desc = 'Open the rocq-tools help',
    impl = function()
      vim.cmd.help('rocq-tools')
    end,
  },

  install = {
    desc = 'Install vsrocqtop and rocq with opam',
    impl = function()
      require('rocq-tools.install').install()
    end,
  },
  start = {
    desc = 'Start vsrocqtop',
    impl = function()
      lsp().start()
    end,
  },
  stop = {
    desc = 'Stop vsrocqtop',
    impl = function()
      lsp().stop()
    end,
  },
  restart = {
    desc = 'Restart vsrocqtop',
    impl = function()
      lsp().restart()
    end,
  },
}

---@param opts vim.api.keyset.create_user_command.command_args
function M.run(opts)
  local args = opts.fargs
  local name = args[1]

  if not name then
    M.menu()
    return
  end

  local sub = M.subcommands[name]

  if not sub then
    util.notify('Unknown command: ' .. name, vim.log.levels.ERROR)
    return
  end

  sub.impl(vim.list_slice(args, 2))
end

---@param arg_lead string
---@param cmdline string
---@return string[]
function M.complete(arg_lead, cmdline)
  local name, sub_lead = cmdline:match('Rocq!?%s+(%S+)%s+(.*)$')

  if name and M.subcommands[name] and M.subcommands[name].complete then
    return M.subcommands[name].complete(sub_lead)
  end

  if cmdline:match('Rocq!?%s+%S*$') then
    local names = vim.tbl_keys(M.subcommands)
    table.sort(names)

    return vim.tbl_filter(function(k)
      return vim.startswith(k, arg_lead)
    end, names)
  end

  return {}
end

---Every subcommand in a picker.
function M.menu()
  local names = vim.tbl_keys(M.subcommands)
  table.sort(names)

  vim.ui.select(names, {
    prompt = 'Rocq',
    format_item = function(name)
      return name .. '  ' .. M.subcommands[name].desc
    end,
  }, function(name)
    if name then
      M.subcommands[name].impl {}
    end
  end)
end

---@class rocq-tools.Action
---@field key string name in the `keymaps` config
---@field sub string the `:Rocq` subcommand it runs
---@field modes string[]
---@field step? boolean also works in the goals panel

---Every action a key can run, in the order the help lists them.
---@type rocq-tools.Action[]
M.ACTIONS = {
  { key = 'step_forward', sub = 'stepForward', modes = { 'n', 'i' }, step = true },
  { key = 'step_backward', sub = 'stepBackward', modes = { 'n', 'i' }, step = true },
  { key = 'interpret_to_point', sub = 'interpretToPoint', modes = { 'n', 'i' }, step = true },
  { key = 'interpret_to_end', sub = 'interpretToEnd', modes = { 'n', 'i' }, step = true },
  { key = 'about', sub = 'about', modes = { 'n', 'x' } },
  { key = 'search', sub = 'search', modes = { 'n', 'x' } },
  { key = 'check', sub = 'check', modes = { 'n', 'x' } },
  { key = 'locate', sub = 'locate', modes = { 'n', 'x' } },
  { key = 'print', sub = 'print', modes = { 'n', 'x' } },
  { key = 'goals', sub = 'goals', modes = { 'n' } },
  { key = 'query', sub = 'query', modes = { 'n' } },
  { key = 'queries', sub = 'queries', modes = { 'n' } },
  { key = 'interrupt', sub = 'interrupt', modes = { 'n' } },
  { key = 'reset', sub = 'reset', modes = { 'n' } },
  { key = 'mode', sub = 'mode', modes = { 'n' } },
  { key = 'proofs', sub = 'proofs', modes = { 'n' } },
  { key = 'fix', sub = 'fix', modes = { 'n' } },
  { key = 'settings', sub = 'settings', modes = { 'n' } },
  { key = 'build', sub = 'build', modes = { 'n' } },
  { key = 'compile', sub = 'compile', modes = { 'n' } },
  { key = 'test', sub = 'test', modes = { 'n' } },
  { key = 'admitted', sub = 'admitted', modes = { 'n' } },
}

---`<Plug>(RocqStepForward)` for the subcommand `stepForward`.
---@param action rocq-tools.Action
---@return string
function M.plug(action)
  return '<Plug>(Rocq' .. action.sub:sub(1, 1):upper() .. action.sub:sub(2) .. ')'
end

---Defines a `<Plug>` mapping for every action, so any key can be bound to it.
---Queries in visual mode use the selected text.
function M.define_plugs()
  for _, action in ipairs(M.ACTIONS) do
    local desc = 'Rocq: ' .. M.subcommands[action.sub].desc

    for _, mode in ipairs(action.modes) do
      local rhs = function()
        M.subcommands[action.sub].impl {}
      end

      if mode == 'x' then
        rhs = function()
          vim.cmd('normal! \27')
          require('rocq-tools.query').prompt(action.sub, util.visual_text())
        end
      end

      vim.keymap.set(mode, M.plug(action), rhs, { desc = desc })
    end
  end
end

---Binds the keys from the `keymaps` config in `buf`.
---@param buf integer
---@param steps_only? boolean only the stepping keys, for the goals panel
function M.buffer_keymaps(buf, steps_only)
  local config = require('rocq-tools.config.internal')

  if not config.keymaps then
    return
  end

  for _, action in ipairs(M.ACTIONS) do
    local lhs = config.keymaps[action.key]

    if lhs and (action.step or not steps_only) then
      vim.keymap.set(action.modes, lhs, M.plug(action), {
        buf = buf,
        remap = true,
        desc = 'Rocq: ' .. M.subcommands[action.sub].desc,
      })
    end
  end
end

local POPUP = {
  { 'Interpret\\ to\\ point', 'interpretToPoint' },
  { 'Check', 'check' },
  { 'Print', 'print' },
  { 'Search', 'search' },
  { 'Locate', 'locate' },
  { 'About', 'about' },
}

---Puts the Rocq entries in the right-click menu, or takes them out.
---
---The plugin calls it on |MenuPopup| so they only show in .v buffers.
---@param show boolean
function M.popup_menu(show)
  for _, e in ipairs(POPUP) do
    pcall(vim.api.nvim_command, ('aunmenu PopUp.Rocq:\\ %s'):format(e[1]))

    if show then
      vim.cmd(('anoremenu PopUp.Rocq:\\ %s <Cmd>Rocq %s<CR>'):format(e[1], e[2]))
    end
  end
end

return M
