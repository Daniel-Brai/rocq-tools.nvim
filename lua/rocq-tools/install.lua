---@mod rocq-tools.install installing vsrocqtop and rocq
---
---@brief [[
---`:Rocq install` installs vsrocqtop and rocq with opam in a terminal split.
---When opam finishes, the server starts or restarts.
---
---It installs into your active opam switch.
---Set `install.switch` to use another one, see |rocq-tools.config|.
---A name that opam already knows picks that switch.
---Any other name makes a switch of that name under `stdpath("data")/rocq-tools/`.
---
---When vsrocqtop isn't found, the plugin asks before installing anything.
---Pick "Never ask again" to stop the question. `:Rocq install` still works and asks again later.
---
---opam itself isn't installed for you. See https://opam.ocaml.org/doc/Install.html
---@brief ]]

local config = require('rocq-tools.config.internal')
local util = require('rocq-tools.util')

local M = {}

M.OPAM_PAGE = 'https://opam.ocaml.org/doc/Install.html'

local NEVER_FILE = vim.fn.stdpath('state') .. '/rocq-tools-no-install-prompt'

---The switch whose environment was applied, if any.
---@type string|nil
M.active = nil

---@param cmd string[]
---@return vim.SystemCompleted
local function run(cmd)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true }):wait()
  end)

  if not ok then
    return { code = -1, signal = 0, stdout = '', stderr = tostring(res) }
  end

  return res
end

---@return boolean
function M.has_opam()
  return vim.fn.executable('opam') == 1
end

---@return boolean
local function server_found()
  return vim.fn.executable(config.cmd[1]) == 1
end

---Reads the `NAME='value'; export NAME;` lines that `opam env` prints.
---@param output string
---@return table<string, string>
function M.parse_env(output)
  local env = {}

  for line in vim.gsplit(output, '\n', { plain = true }) do
    local name, value = line:match("^([%w_]+)='(.*)'; export [%w_]+;?$")

    if name then
      env[name] = value:gsub("'\\''", "'")
    end
  end

  return env
end

---@return string[]|nil names nil when opam isn't set up
local function switches()
  local res = run { 'opam', 'switch', 'list', '--short', '--safe' }

  if res.code ~= 0 then
    return nil
  end

  return vim.split(vim.trim(res.stdout), '\n', { trimempty = true })
end

---Where opam should install, from `install.switch`.
---A switch this plugin made is found without asking opam.
---@return string|nil target `--switch` value, or nil for the active switch
---@return boolean exists
function M.target()
  local name = config.install.switch

  if not name then
    return nil, true
  end

  if name:find('[/\\]') then
    local dir = vim.fs.normalize(vim.fn.fnamemodify(name, ':p'))
    return dir, util.exists(vim.fs.joinpath(dir, '_opam'))
  end

  local dir = vim.fs.joinpath(vim.fn.stdpath('data'), 'rocq-tools', name)

  if util.exists(vim.fs.joinpath(dir, '_opam')) then
    return dir, true
  end

  if vim.list_contains(switches() or {}, name) then
    return name, true
  end

  return dir, false
end

---Puts a switch's environment in Neovim's, so vsrocqtop, rocq and dune come from it.
---@param switch string|nil nil for the active switch
---@return boolean ok
local function apply_env(switch)
  local cmd = { 'opam', 'env', '--set-switch', '--shell=sh' }

  if switch then
    table.insert(cmd, '--switch=' .. switch)
  end

  local res = run(cmd)

  if res.code ~= 0 then
    return false
  end

  for name, value in pairs(M.parse_env(res.stdout)) do
    vim.env[name] = value
  end

  M.active = vim.env.OPAMSWITCH or switch
  return true
end

---Applies the switch from `install.switch`.
---Without one, applies the active switch when vsrocqtop isn't on PATH,
---like when Neovim started outside a shell that ran `opam env`.
---@param force? boolean apply it again, after an install
function M.activate(force)
  if (M.activated and not force) or not M.has_opam() then
    return
  end

  M.activated = true

  local switch, exists = M.target()

  if switch then
    if exists then
      apply_env(switch)
    end
  elseif force or not server_found() then
    apply_env(nil)
  end
end

---The opam commands that install the packages, run one after another.
---Each is an argument list, so no shell sees the switch or package names.
---@param switch string|nil
---@param exists boolean
---@return string[][]
function M.commands(switch, exists)
  local steps = {}

  if switch and not exists then
    table.insert(steps, { 'opam', 'switch', 'create', switch, 'ocaml-base-compiler' })
  end

  local install = { 'opam', 'install' }

  if switch then
    table.insert(install, '--switch=' .. switch)
  end

  table.insert(install, '--')
  vim.list_extend(install, config.install.packages)
  table.insert(steps, install)

  return steps
end

local function open_opam_page()
  vim.ui.select({ 'Open the opam install page', 'Cancel' }, {
    prompt = 'opam is needed to install vsrocqtop and rocq',
  }, function(choice)
    if choice == 'Open the opam install page' then
      vim.ui.open(M.OPAM_PAGE)
    end
  end)
end

local function finished(code)
  if code ~= 0 then
    util.notify('opam stopped with code ' .. code .. '. Its output is in the terminal.', vim.log.levels.ERROR)
    return
  end

  M.activate(true)

  if not server_found() then
    util.notify(
      'opam finished, but ' .. config.cmd[1] .. ' still is not on PATH. Check `:checkhealth rocq-tools`.',
      vim.log.levels.WARN
    )
    return
  end

  util.notify('Installed ' .. table.concat(config.install.packages, ', ') .. '.')

  local lsp = require('rocq-tools.lsp')

  if lsp.any_client() then
    lsp.restart()
  else
    lsp.start()
  end
end

---Runs the steps in a terminal split, each after the one before succeeds.
---@param steps string[][]
---@param i integer
---@param win? integer
local function run_steps(steps, i, win)
  if win and vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_set_current_win(win)
    vim.cmd.enew()
  else
    vim.cmd('botright 15new')
    win = vim.api.nvim_get_current_win()
  end

  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].bufhidden = 'wipe'

  local ok, job = pcall(vim.fn.jobstart, steps[i], {
    term = true,
    on_exit = function(_, code)
      vim.schedule(function()
        if code == 0 and i < #steps then
          run_steps(steps, i + 1, win)
        else
          finished(code)
        end
      end)
    end,
  })

  if not ok or job <= 0 then
    util.notify('Could not run ' .. table.concat(steps[i], ' '), vim.log.levels.ERROR)
    return
  end

  pcall(vim.api.nvim_buf_set_name, buf, 'Rocq install ' .. i .. '/' .. #steps)
  vim.cmd.startinsert()
end

---Installs the packages from `install.packages` with opam in a terminal split.
function M.install()
  os.remove(NEVER_FILE)

  if not M.has_opam() then
    open_opam_page()
    return
  end

  if not switches() then
    util.notify('opam is not set up yet. Run `opam init` in a shell first.', vim.log.levels.ERROR)
    return
  end

  local switch, exists = M.target()

  if not switch and run({ 'opam', 'switch', 'show', '--safe' }).code ~= 0 then
    util.notify(
      'opam has no active switch. Create one with `opam switch create`, or set `install.switch`.',
      vim.log.levels.ERROR
    )
    return
  end

  if switch and not exists then
    vim.fn.mkdir(switch, 'p')
  end

  run_steps(M.commands(switch, exists), 1)
end

---Asks to install when vsrocqtop isn't found. Asks once per session.
function M.offer()
  if M.offered or util.exists(NEVER_FILE) then
    return
  end

  M.offered = true

  local name = config.cmd[1]
  local install = M.has_opam() and 'Install with opam' or 'Open the opam install page'

  vim.schedule(function()
    vim.ui.select({ install, 'Not now', 'Never ask again' }, {
      prompt = name .. ' was not found',
    }, function(choice)
      if choice == 'Install with opam' then
        M.install()
      elseif choice == 'Open the opam install page' then
        vim.ui.open(M.OPAM_PAGE)
      elseif choice == 'Never ask again' then
        vim.fn.mkdir(vim.fs.dirname(NEVER_FILE), 'p')
        pcall(vim.fn.writefile, {}, NEVER_FILE)
        util.notify(name .. ' is not on PATH. Run `:Rocq install` to install it.', vim.log.levels.WARN)
      end
    end)
  end)
end

return M
