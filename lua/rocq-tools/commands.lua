---@mod rocq-tools.commands the :Rocq command

local config = require('rocq-tools.config.internal')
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

local STEP_KEYS = {
  step_forward = 'stepForward',
  step_backward = 'stepBackward',
  interpret_to_point = 'interpretToPoint',
  interpret_to_end = 'interpretToEnd',
}

local BUFFER_KEYS = {
  about = 'about',
  search = 'search',
  check = 'check',
  locate = 'locate',
  print = 'print',
  goals = 'goals',
  query = 'query',
  queries = 'queries',
  interrupt = 'interrupt',
  reset = 'reset',
  mode = 'mode',
  proofs = 'proofs',
  fix = 'fix',
  settings = 'settings',
  build = 'build',
  compile = 'compile',
  test = 'test',
  admitted = 'admitted',
}

---@param buf integer
---@param keys table<string, string>
local function map_keys(buf, keys)
  for key, sub in pairs(keys) do
    local lhs = config.keymaps[key]

    if lhs then
      vim.keymap.set('n', lhs, function()
        M.subcommands[sub].impl {}
      end, { buffer = buf, desc = 'Rocq: ' .. M.subcommands[sub].desc })
    end
  end
end

---Stepping keys, for .v buffers and the panels.
---@param buf integer
function M.step_keymaps(buf)
  map_keys(buf, STEP_KEYS)

  for key, sub in pairs(STEP_KEYS) do
    local lhs = config.keymaps[key]
    if lhs then
      vim.keymap.set('i', lhs, function()
        M.subcommands[sub].impl {}
      end, { buffer = buf, desc = 'Rocq: ' .. M.subcommands[sub].desc })
    end
  end
end

---Every key for a .v buffer.
---
---Queries in visual mode use the selected text.
---@param buf integer
function M.buffer_keymaps(buf)
  M.step_keymaps(buf)
  map_keys(buf, BUFFER_KEYS)

  for _, kind in ipairs { 'about', 'search', 'check', 'locate', 'print' } do
    local lhs = config.keymaps[kind]

    if lhs then
      vim.keymap.set('x', lhs, function()
        vim.cmd('normal! \27')
        require('rocq-tools.query').prompt(kind, util.visual_text())
      end, { buffer = buf, desc = 'Rocq: ' .. M.subcommands[kind].desc })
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
