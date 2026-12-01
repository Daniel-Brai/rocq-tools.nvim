---@mod rocq-tools.build building and testing projects
---
---@brief [[
---Finds how the project builds and runs it, with errors in the quickfix list.
---
---  dune         a `dune-project` that uses rocq or coq. Runs `dune build` and `dune test`.
---  make         a `_RocqProject` or `_CoqProject`. Uses the project's Makefile if there is one.
---               Otherwise it writes `Makefile.rocq` with `rocq makefile` first.
---  file         a lone file. Runs `rocq compile` on it.
---@brief ]]

local util = require('rocq-tools.util')

local M = {}

---@class rocq-tools.Project
---@field kind 'dune'|'make'|'file'
---@field root string
---@field project_file? string Path of `_RocqProject` or `_CoqProject`.
---@field makefile? string The Makefile to use, if the project has one.

local PROJECT_FILES = { '_RocqProject', '_CoqProject' }

---@param path string
---@return boolean
local function dune_uses_rocq(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return false
  end

  local text = table.concat(lines, '\n')
  return text:find('(using rocq', 1, true) ~= nil or text:find('(using coq', 1, true) ~= nil
end

---Works out how the project of `path` builds.
---@param path string A file or directory in the project.
---@return rocq-tools.Project
function M.project(path)
  local dune_root = vim.fs.root(path, 'dune-project')
  if dune_root and dune_uses_rocq(vim.fs.joinpath(dune_root, 'dune-project')) then
    return { kind = 'dune', root = dune_root }
  end

  local root = vim.fs.root(path, PROJECT_FILES)
  if root then
    local project_file
    for _, name in ipairs(PROJECT_FILES) do
      if util.exists(vim.fs.joinpath(root, name)) then
        project_file = vim.fs.joinpath(root, name)
        break
      end
    end

    local makefile
    if util.exists(vim.fs.joinpath(root, 'Makefile')) then
      makefile = 'Makefile'
    end

    return { kind = 'make', root = root, project_file = project_file, makefile = makefile }
  end

  local dir = path
  if vim.fn.isdirectory(path) == 0 then
    dir = vim.fs.dirname(path)
  end
  return { kind = 'file', root = dir }
end

---Turns rocq's error output into quickfix items.
---
---Each message starts with a line like `File "a.v", line 3, characters 19-25:`.
---@param output string
---@param cwd string Directory the file names are relative to.
---@return vim.quickfix.entry[]
function M.parse_errors(output, cwd)
  local items = {}
  local current

  local function finish()
    if current then
      current.text = vim.trim(table.concat(current.lines, '\n'))
      current.lines = nil
      table.insert(items, current)
      current = nil
    end
  end

  for _, line in ipairs(vim.split(output, '\n', { plain = true })) do
    local file, lnum, rest = line:match('^File "([^"]+)", lines? (%d+)[%-%d]*, (.*):$')

    if file then
      finish()

      local from, to = rest:match('characters (%d+)%-(%d+)')
      if not vim.startswith(file, '/') then
        file = vim.fs.normalize(vim.fs.joinpath(cwd, file))
      end

      current = {
        filename = file,
        lnum = tonumber(lnum),
        col = from and tonumber(from) + 1 or 1,
        end_col = to and tonumber(to) + 1 or nil,
        type = 'E',
        lines = {},
      }
    elseif current then
      if
        line == ''
        or line:match('^%S+:%s') and not line:match('^Error:') and not line:match('^Warning:') and #current.lines > 0
      then
        finish()
      else
        if line:match('^Warning:') then
          current.type = 'W'
        end

        local text = line:gsub('^Error:%s*', ''):gsub('^Warning:%s*', '')
        table.insert(current.lines, text)
      end
    end
  end
  finish()

  return items
end

---Output of the last build, for `:Rocq buildLog`.
M.last = { cmd = {}, output = '' }

---@param cmds string[][] Commands to run one after another.
---@param cwd string
---@param title string
---@param on_done? fun(ok: boolean)
function M.run(cmds, cwd, title, on_done)
  local output = {}
  util.notify(title .. ' …')

  local function step(i)
    local cmd = cmds[i]
    if not cmd then
      M.finish(title, cwd, table.concat(output, '\n'), true, on_done)
      return
    end

    M.last.cmd = cmd
    vim.system(cmd, { cwd = cwd, text = true }, function(out)
      table.insert(output, out.stdout or '')
      table.insert(output, out.stderr or '')

      vim.schedule(function()
        if out.code ~= 0 then
          M.finish(title, cwd, table.concat(output, '\n'), false, on_done)
        else
          step(i + 1)
        end
      end)
    end)
  end

  step(1)
end

---@param title string
---@param cwd string
---@param output string
---@param ok boolean
---@param on_done? fun(ok: boolean)
function M.finish(title, cwd, output, ok, on_done)
  M.last.output = output

  local items = M.parse_errors(output, cwd)
  vim.fn.setqflist({}, ' ', { title = 'Rocq: ' .. title, items = items })

  local errors = 0
  for _, item in ipairs(items) do
    if item.type == 'E' then
      errors = errors + 1
    end
  end

  if ok and errors == 0 then
    local msg = title .. ' passed'
    if #items > 0 then
      msg = msg .. ' with ' .. #items .. ' warnings'
    end
    util.notify(msg)
  else
    util.notify(title .. ' failed. ' .. errors .. ' errors.', vim.log.levels.ERROR)
    if #items > 0 then
      vim.cmd('botright copen')
    end
  end

  if on_done then
    on_done(ok and errors == 0)
  end
end

local function current_path()
  local buf = require('rocq-tools.lsp').target_buf() or vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(buf)
  if name == '' then
    return vim.fn.getcwd(), nil
  end
  return name, buf
end

---@param project rocq-tools.Project
---@return string[][] cmds
---@return string[] make Make invocation without a target.
local function make_cmds(project)
  if project.makefile then
    return {}, { 'make' }
  end

  local generate = { 'rocq', 'makefile', '-f', vim.fs.basename(project.project_file), '-o', 'Makefile.rocq' }
  return { generate }, { 'make', '-f', 'Makefile.rocq' }
end

local function save_all()
  vim.cmd('silent! wall')
end

---Builds the whole project.
function M.build()
  save_all()

  local path, buf = current_path()
  local project = M.project(path)

  if project.kind == 'dune' then
    M.run({ { 'dune', 'build' } }, project.root, 'Build')
  elseif project.kind == 'make' then
    local cmds, make = make_cmds(project)
    table.insert(cmds, make)
    M.run(cmds, project.root, 'Build')
  elseif buf then
    M.compile()
  else
    util.notify('No Rocq project here', vim.log.levels.WARN)
  end
end

---Compiles the current file and what it needs.
function M.compile()
  save_all()

  local path, buf = current_path()
  if not buf then
    util.notify('No Rocq file to compile', vim.log.levels.WARN)
    return
  end

  local project = M.project(path)
  local rel = vim.fs.relpath(project.root, path) or path
  local vo = rel:gsub('%.v$', '.vo')

  if project.kind == 'dune' then
    M.run({ { 'dune', 'build', vo } }, project.root, 'Compile ' .. vim.fs.basename(path))
  elseif project.kind == 'make' then
    local cmds, make = make_cmds(project)
    table.insert(cmds, vim.list_extend(vim.deepcopy(make), { vo }))
    M.run(cmds, project.root, 'Compile ' .. vim.fs.basename(path))
  else
    local cmd = { 'rocq', 'compile', vim.fs.basename(path) }
    M.run({ cmd }, project.root, 'Compile ' .. vim.fs.basename(path))
  end
end

---@param root string
---@return boolean
local function has_test_target(root, makefile)
  local ok, lines = pcall(vim.fn.readfile, vim.fs.joinpath(root, makefile))
  if not ok then
    return false
  end

  for _, line in ipairs(lines) do
    if line:match('^test%s*:') then
      return true
    end
  end
  return false
end

---Runs the project's tests.
---
---`dune test` for dune, `make test` when the Makefile has one, else a full build.
---
---A passing run also lists what's still admitted.
function M.test()
  save_all()

  local path, buf = current_path()
  local project = M.project(path)

  local function report(ok)
    if ok then
      M.admitted { quiet = true }
    end
  end

  if project.kind == 'dune' then
    M.run({ { 'dune', 'build' }, { 'dune', 'test' } }, project.root, 'Test', report)
  elseif project.kind == 'make' then
    local cmds, make = make_cmds(project)
    if project.makefile and has_test_target(project.root, project.makefile) then
      table.insert(cmds, { 'make', 'test' })
    else
      table.insert(cmds, make)
    end
    M.run(cmds, project.root, 'Test', report)
  elseif buf then
    M.run({ { 'rocq', 'compile', vim.fs.basename(path) } }, project.root, 'Test', report)
  end
end

---Removes build output.
function M.clean()
  local path = current_path()
  local project = M.project(path)

  if project.kind == 'dune' then
    M.run({ { 'dune', 'clean' } }, project.root, 'Clean')
  elseif project.kind == 'make' then
    local cmds, make = make_cmds(project)
    table.insert(cmds, vim.list_extend(vim.deepcopy(make), { 'clean' }))
    M.run(cmds, project.root, 'Clean')
  else
    local base = path:gsub('%.v$', '')
    for _, ext in ipairs { '.vo', '.vok', '.vos', '.glob' } do
      os.remove(base .. ext)
    end
    util.notify('Cleaned ' .. vim.fs.basename(base))
  end
end

---Removes comments from Rocq source and keeps line breaks, so line numbers still match.
---
---Comments nest and strings inside them can hold `*)`.
---@param text string
---@return string
function M.strip_comments(text)
  local out = {}
  local depth = 0
  local in_string = false
  local i = 1
  local n = #text

  while i <= n do
    local c = text:sub(i, i)
    local two = text:sub(i, i + 1)

    if in_string then
      if c == '"' then
        in_string = false
      end
      if depth == 0 or c == '\n' then
        table.insert(out, c)
      end
      i = i + 1
    elseif two == '(*' then
      depth = depth + 1
      i = i + 2
    elseif two == '*)' and depth > 0 then
      depth = depth - 1
      i = i + 2
    else
      if c == '"' then
        in_string = true
      end
      if depth == 0 or c == '\n' then
        table.insert(out, c)
      end
      i = i + 1
    end
  end

  return table.concat(out)
end

local UNFINISHED = { 'Admitted', 'admit', 'give_up', 'Axiom', 'Axioms', 'Parameter', 'Parameters', 'Conjecture' }

---Finds proofs and facts that aren't proved.
---@param text string
---@return { lnum: integer, col: integer, word: string }[]
function M.find_unfinished(text)
  local found = {}
  local lnum = 0

  for line in (M.strip_comments(text) .. '\n'):gmatch('(.-)\n') do
    lnum = lnum + 1

    for start, word in line:gmatch("()([%a_][%w_']*)") do
      local before = line:sub(start - 1, start - 1)
      if before ~= '.' and vim.list_contains(UNFINISHED, word) then
        table.insert(found, { lnum = lnum, col = start, word = word })
      end
    end
  end

  return found
end

---Lists Admitted, admit, Axiom and friends across the project in the quickfix list.
---@param opts? { quiet: boolean } Say nothing when there are none.
function M.admitted(opts)
  opts = opts or {}

  local path = current_path()
  local project = M.project(path)
  local files = vim.fs.find(function(name)
    return name:match('%.v$') ~= nil
  end, { path = project.root, type = 'file', limit = math.huge })

  local items = {}
  for _, file in ipairs(files) do
    if not file:find('/_build/', 1, true) then
      local ok, lines = pcall(vim.fn.readfile, file)
      if ok then
        for _, hit in ipairs(M.find_unfinished(table.concat(lines, '\n'))) do
          table.insert(items, {
            filename = file,
            lnum = hit.lnum,
            col = hit.col,
            text = hit.word,
            type = 'W',
          })
        end
      end
    end
  end

  if #items == 0 then
    if not opts.quiet then
      util.notify('Nothing admitted')
    end
    return
  end

  vim.fn.setqflist({}, ' ', { title = 'Rocq: admitted', items = items })
  util.notify(#items .. ' admitted or assumed', vim.log.levels.WARN)
  vim.cmd('botright copen')
end

return M
