---@mod rocq-tools.health health checks
---
---@brief [[
---`:checkhealth rocq-tools` checks Neovim, the config, vsrocqtop, rocq, the build tools and optional plugins.
---@brief ]]

local health = {}

local h = vim.health

---@param name string
---@param required boolean
---@param hint string
local function check_executable(name, required, hint)
  if vim.fn.executable(name) == 1 then
    local out = vim.system({ name, '--version' }, { text = true }):wait()
    local version = vim.split(vim.trim(out.stdout or ''), '\n')[1] or ''
    h.ok(name .. ' ' .. version)
    return
  end

  if required then
    h.error(name .. ' not found', { hint })
  else
    h.warn(name .. ' not found', { hint })
  end
end

function health.check()
  h.start('rocq-tools')

  if vim.fn.has('nvim-0.12') == 1 then
    h.ok('Neovim ' .. tostring(vim.version()))
  else
    h.error('rocq-tools needs Neovim 0.12 or newer')
  end

  local err = require('rocq-tools.config.check').validate(require('rocq-tools.config.internal'))

  if err then
    h.error(err)
  else
    h.ok('vim.g.rocq_tools is valid')
  end

  h.start('Executables')
  local cmd = require('rocq-tools.config.internal').cmd[1]
  check_executable(cmd, true, 'opam install vsrocq-language-server')
  check_executable('rocq', true, 'opam install rocq-prover')
  check_executable('dune', false, 'Needed for dune projects. opam install dune')
  check_executable('make', false, 'Needed for _RocqProject projects')

  h.start('Optional plugins')

  if pcall(require, 'telescope') then
    h.ok('telescope.nvim, for the live search')
  else
    h.warn('telescope.nvim not found. Search results show in a float instead.')
  end

  if pcall(require, 'cmp_nvim_lsp') then
    h.ok('cmp-nvim-lsp, for completion capabilities')
  else
    h.info('cmp-nvim-lsp not found. Completion uses the built-in client capabilities.')
  end

  h.start('Server')
  local client = require('rocq-tools.lsp').any_client()

  if client then
    h.ok('vsrocqtop is running in ' .. (client.root_dir or 'single file mode'))
  else
    h.info('vsrocqtop is not running. It starts with the first .v buffer.')
  end
end

return health
