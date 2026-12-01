---@mod rocq-tools.glob compiled cross-reference files
---
---@brief [[
---Compiling `A.v` also writes `A.glob`.
---
---It lists every definition in the file and every use of a global name, with byte offsets.
---
---Its first line holds the MD5 of the source it was made from, which tells a current glob from a stale one.
---@brief ]]

local M = {}

---@class rocq-tools.GlobEntry
---@field s integer first byte, 0-based
---@field e integer last byte, 0-based and inclusive
---@field lib string logical name of the library the name lives in
---@field secpath string module path inside the library, `<>` for none
---@field name string
---@field kind string `def`, `prf`, `ind`, `constr` and so on

---@class rocq-tools.Glob
---@field digest string
---@field lib string logical name of this file, like `LF.Basics`
---@field defs rocq-tools.GlobEntry[]
---@field refs rocq-tools.GlobEntry[]

local cache = {} ---@type table<string, { mtime: integer, size: integer, glob: rocq-tools.Glob }>
local digests = {} ---@type table<string, { mtime: integer, size: integer, md5: string }>

---@param path string
---@return uv.fs_stat.result|nil
local function stat(path)
  return vim.uv.fs_stat(path)
end

---Reads a `.glob` file.
---@param path string
---@return rocq-tools.Glob|nil
function M.read(path)
  local st = stat(path)

  if not st then
    return nil
  end

  local hit = cache[path]

  if hit and hit.mtime == st.mtime.sec and hit.size == st.size then
    return hit.glob
  end

  local ok, lines = pcall(vim.fn.readfile, path)

  if not ok then
    return nil
  end

  ---@type rocq-tools.Glob
  local glob = { digest = '', lib = '', defs = {}, refs = {} }

  for _, line in ipairs(lines) do
    if vim.startswith(line, 'DIGEST ') then
      glob.digest = line:sub(8)
    elseif line:sub(1, 1) == 'F' then
      glob.lib = line:sub(2)
    elseif line:sub(1, 1) == 'R' then
      local s, e, lib, secpath, name, kind = line:match('^R(%d+):(%d+) (%S+) (%S+) (%S+) (%S+)$')

      if s then
        table.insert(glob.refs, {
          s = tonumber(s),
          e = tonumber(e),
          lib = lib,
          secpath = secpath,
          name = name,
          kind = kind,
        })
      end
    else
      local kind, s, e, secpath, name = line:match('^(%S+) (%d+):(%d+) (%S+) (%S+)$')

      if kind then
        table.insert(glob.defs, {
          s = tonumber(s),
          e = tonumber(e),
          lib = glob.lib,
          secpath = secpath,
          name = name,
          kind = kind,
        })
      end
    end
  end

  cache[path] = { mtime = st.mtime.sec, size = st.size, glob = glob }

  return glob
end

---MD5 of each file, cached until the file changes.
---@param paths string[]
---@return table<string, string>
function M.md5(paths)
  local out = {}
  local missing = {}

  for _, path in ipairs(paths) do
    local st = stat(path)
    local hit = digests[path]

    if st and hit and hit.mtime == st.mtime.sec and hit.size == st.size then
      out[path] = hit.md5
    elseif st then
      table.insert(missing, path)
    end
  end

  if #missing == 0 then
    return out
  end

  local cmd = { 'md5sum' }

  if vim.fn.executable('md5sum') == 0 then
    cmd = { 'md5', '-r' }
  end

  local res = vim.system(vim.list_extend(cmd, missing), { text = true }):wait()

  for _, line in ipairs(vim.split(res.stdout or '', '\n', { trimempty = true })) do
    local md5, path = line:match('^(%x+)%s+%*?(.+)$')

    if md5 then
      local st = stat(path)

      if st then
        digests[path] = { mtime = st.mtime.sec, size = st.size, md5 = md5 }
      end

      out[path] = md5
    end
  end

  return out
end

---Where the glob of a source file is, for plain and dune builds.
---@param vfile string
---@param root string project root
---@return string|nil
function M.path_for(vfile, root)
  local beside = vfile:gsub('%.v$', '.glob')

  if stat(beside) then
    return beside
  end

  local rel = vim.fs.relpath(root, vfile)

  if rel then
    local built = vim.fs.joinpath(root, '_build', 'default', (rel:gsub('%.v$', '.glob')))
    if stat(built) then
      return built
    end
  end
end

return M
