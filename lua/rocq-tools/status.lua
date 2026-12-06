---@mod rocq-tools.status status line
---
---@brief [[
---Shows the server and Rocq versions and the proof mode.
---
---A spinner turns while the server checks.
---@brief ]]

local config = require('rocq-tools.config.internal')

local M = {}

M.server = nil -- { name, version }
M.rocq_version = nil
M.rocq_full = nil

local SPINNER = { '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏' }
local frame = 1
local timer

function M.load_rocq_version()
  if M.rocq_version or vim.fn.executable('rocq') == 0 then
    return
  end

  vim.system({ 'rocq', '--print-version' }, { text = true }, function(out)
    if out.code == 0 then
      M.rocq_version = vim.split(vim.trim(out.stdout), ' ')[1]
      vim.schedule(function()
        require('rocq-tools.compat').check_rocq(M.rocq_version)
      end)
    end
  end)

  vim.system({ 'rocq', '--version' }, { text = true }, function(out)
    if out.code == 0 then
      M.rocq_full = vim.trim(out.stdout)
    end
  end)
end

function M.on_init(client)
  M.server = client.server_info
  M.load_rocq_version()
end

---The spinner frame shown while the server checks.
---@return string
function M.spinner()
  return SPINNER[frame]
end

local function busy()
  return require('rocq-tools.highlights').busy(vim.api.nvim_get_current_buf())
end

-- Keeps the spinner turning while the server checks
function M.refresh()
  vim.schedule(function()
    if busy() and not timer then
      timer = assert(vim.uv.new_timer())
      timer:start(
        0,
        100,
        vim.schedule_wrap(function()
          frame = frame % #SPINNER + 1
          if not busy() and timer then
            timer:stop()
            timer:close()
            timer = nil
          end
          vim.cmd.redrawstatus { bang = true }
        end)
      )
    end
    vim.cmd.redrawstatus { bang = true }
  end)
end

---Text for a status line, empty outside .v buffers.
---@return string
function M.statusline()
  if vim.bo.filetype ~= 'rocq' then
    return ''
  end

  local parts = {}

  if busy() then
    table.insert(parts, SPINNER[frame])
  end

  if not require('rocq-tools.lsp').client(0) then
    table.insert(parts, 'vsrocq: off')
    return table.concat(parts, ' ')
  end

  local server = 'vsrocq'

  if M.server then
    server = (M.server.name or 'vsrocq') .. ' ' .. (M.server.version or '')
  end

  if M.rocq_version then
    server = server .. ', rocq ' .. M.rocq_version
  end

  table.insert(parts, server)

  if config.server.proof.mode == 0 then
    table.insert(parts, '[Manual]')
  else
    table.insert(parts, '[Continuous]')
  end

  return table.concat(parts, ' ')
end

---Lines for `:Rocq setup`.
function M.setup_info()
  local client = require('rocq-tools.lsp').any_client()
  local root = '-'

  if client and client.root_dir then
    root = client.root_dir
  end

  local server_version = 'not running'

  if M.server and M.server.version then
    server_version = M.server.version
  end

  local uname = vim.uv.os_uname()

  return {
    '| Debug Information | Value |',
    '| ----------------- | ----- |',
    '| Rocq Installation | ' .. (M.rocq_full or '?'):gsub('\n', ' ') .. ' |',
    '| Rocq Path | ' .. vim.fn.exepath('rocq') .. ' |',
    '| VsRocqTop Version | ' .. server_version .. ' |',
    '| VsRocqTop Path | ' .. vim.fn.exepath(config.cmd[1]) .. ' |',
    '| Root | ' .. root .. ' |',
    '| Neovim Version | ' .. tostring(vim.version()) .. ' |',
    '| OS | ' .. uname.sysname .. ' ' .. uname.machine .. ' |',
  }
end

return M
