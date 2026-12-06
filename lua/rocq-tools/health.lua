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

  h.start('opam')
  local install = require('rocq-tools.install')
  local wanted = require('rocq-tools.config.internal').install.switch

  if install.has_opam() then
    check_executable('opam', false, '')
    install.activate()

    local switch, exists = install.target()

    if switch and not exists then
      h.warn('Switch ' .. switch .. ' from install.switch does not exist yet', { 'Run :Rocq install to create it' })
    elseif install.active then
      h.ok('Using switch ' .. install.active .. (wanted and ' from install.switch' or ''))
    else
      local out = vim.system({ 'opam', 'switch', 'show', '--safe' }, { text = true }):wait()

      if out.code == 0 then
        h.ok('Active switch ' .. vim.trim(out.stdout))
      else
        h.warn('opam has no active switch', { 'Run opam init, or set install.switch and run :Rocq install' })
      end
    end
  else
    h.warn('opam not found. :Rocq install needs it.', { install.OPAM_PAGE })
  end

  h.start('Executables')
  local cmd = require('rocq-tools.config.internal').cmd[1]
  check_executable(cmd, true, 'Run :Rocq install, or opam install vsrocq-language-server')
  check_executable('rocq', true, 'Run :Rocq install, or opam install rocq-prover')
  check_executable('dune', false, "Needed for dune projects. Add 'dune' to install.packages and run :Rocq install")
  check_executable('make', false, 'Needed for _RocqProject projects')

  h.start('Versions')
  local compat = require('rocq-tools.compat')
  local function report(tool, label, version, upgrade)
    local range = compat.SUPPORT[tool]
    local state = compat.status(tool, compat.parse(version))
    local window = ('supported from %s, tested to %s'):format(range.min, range.tested)

    if state == 'supported' then
      h.ok(('%s %s (%s)'):format(label, version, window))
    elseif state == 'newer' then
      h.info(('%s %s is newer than the tested %s. Report anything that breaks.'):format(label, version, range.tested))
    elseif state == 'old' then
      h.warn(('%s %s is too old (%s)'):format(label, version, window), { upgrade })
    else
      h.info(label .. ' version unknown until it runs')
    end
  end

  local server = compat.server and tostring(compat.server)
  report('vsrocq', 'vsrocq', server, 'opam upgrade vsrocq-language-server')

  local rocq_version
  if vim.fn.executable('rocq') == 1 then
    local out = vim.system({ 'rocq', '--print-version' }, { text = true }):wait()
    rocq_version = out.code == 0 and vim.split(vim.trim(out.stdout), ' ')[1] or nil
  end

  if not rocq_version and vim.fn.executable('coqc') == 1 then
    h.warn('Only Coq 8.x was found. rocq-tools needs Rocq ' .. compat.SUPPORT.rocq.min .. ' or newer.', {
      'Run :Rocq install, or opam install rocq-prover',
    })
  else
    report('rocq', 'Rocq', rocq_version, 'opam upgrade rocq-prover')
  end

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
