---@mod rocq-tools.compat supported versions
---
---@brief [[
---rocq-tools supports a window of versions, not every release.
---
---  vsrocq   the two newest minor lines, now 2.4 and 2.5
---  Rocq     9.0 and newer
---  Neovim   0.12 and newer
---
---Older versions get one warning that says how to upgrade.
---The plugin doesn't work around them.
---Newer versions than the tested ones run as usual.
---
---Inside the window, some features need a newer vsrocq:
---
---  interrupt   2.5.0  `:Rocq interrupt`
---  edit_wait   2.5.1  steps wait until the server has read an edit
---
---When vsrocq ships a new minor line, the oldest one leaves the window
---in the next minor release of rocq-tools.
---@brief ]]

local util = require('rocq-tools.util')

local M = {}

M.SUPPORT = {
  vsrocq = { min = '2.4.0', tested = '2.5.1' },
  rocq = { min = '9.0.0', tested = '9.3.0' },
}

---The first vsrocq version with each feature.
M.FEATURES = {
  interrupt = '2.5.0',
  edit_wait = '2.5.1',
}

---The running server's version, set when it starts.
---@type vim.Version|nil
M.server = nil

local warned = {}

local function warn_once(key, msg)
  if warned[key] then
    return
  end

  warned[key] = true
  util.notify(msg, vim.log.levels.WARN)
end

---@param s string|nil
---@return vim.Version|nil
function M.parse(s)
  if type(s) ~= 'string' then
    return nil
  end

  return vim.version.parse(s, { strict = false })
end

---Whether the running server has `feature`. Assumes it does while the version is unknown.
---@param feature string a key of |M.FEATURES|
---@return boolean
function M.has(feature)
  local since = assert(M.FEATURES[feature], 'unknown feature ' .. feature)

  if not M.server then
    return true
  end

  return vim.version.ge(M.server, since)
end

---Where `version` sits in the window for `tool`.
---@param tool 'vsrocq'|'rocq'
---@param version vim.Version|nil
---@return 'unknown'|'old'|'supported'|'newer'
function M.status(tool, version)
  if not version then
    return 'unknown'
  end

  local range = M.SUPPORT[tool]

  if vim.version.lt(version, range.min) then
    return 'old'
  end

  local tested = assert(M.parse(range.tested))

  if version.major > tested.major or (version.major == tested.major and version.minor > tested.minor) then
    return 'newer'
  end

  return 'supported'
end

---Records the server's version from its `serverInfo` and warns once when it's too old.
---@param info { name?: string, version?: string }|nil
function M.set_server(info)
  info = info or {}
  M.server = M.parse(info.version)

  if info.name and info.name:find('vscoq', 1, true) then
    warn_once(
      'vscoq',
      'vscoq is not supported. Install vsrocq ' .. M.SUPPORT.vsrocq.min .. ' or newer with `:Rocq install`.'
    )
    return
  end

  if M.status('vsrocq', M.server) == 'old' then
    warn_once(
      'vsrocq',
      ('vsrocq %s is older than %s, the oldest supported. Upgrade with `opam upgrade vsrocq-language-server`.'):format(
        info.version,
        M.SUPPORT.vsrocq.min
      )
    )
  end
end

---Warns once when the Rocq in use is too old.
---@param version string|nil the first word of `rocq --print-version`
function M.check_rocq(version)
  if M.status('rocq', M.parse(version)) == 'old' then
    warn_once(
      'rocq',
      ('Rocq %s is older than %s, the oldest supported. Upgrade with `opam upgrade rocq-prover`.'):format(
        version,
        M.SUPPORT.rocq.min
      )
    )
  end
end

---A warning when only Coq is installed. Coq 8.x has no `rocq` binary.
function M.check_coq_only()
  if vim.fn.executable('rocq') == 0 and vim.fn.executable('coqc') == 1 then
    warn_once('coq', 'Coq 8.x is not supported. rocq-tools needs Rocq ' .. M.SUPPORT.rocq.min .. ' or newer.')
  end
end

return M
