if vim.g.loaded_rocq_tools then
  return
end
vim.g.loaded_rocq_tools = true

if vim.fn.has('nvim-0.12') ~= 1 then
  vim.notify_once('rocq-tools needs Neovim 0.12 or newer', vim.log.levels.ERROR)
  return
end

local ROCQ_WORDS = {
  'Require',
  'Theorem',
  'Lemma',
  'Definition',
  'Fixpoint',
  'Inductive',
  'Proof.',
  'Qed.',
  'Admitted.',
  'Notation',
  'Section',
}

---@param path string
---@param buf integer
---@return string|nil
local function detect_v(path, buf)
  if vim.fs.root(path, { '_RocqProject', '_CoqProject' }) then
    return 'rocq'
  end

  local lines = vim.api.nvim_buf_get_lines(buf, 0, 200, false)

  for _, line in ipairs(lines) do
    for _, word in ipairs(ROCQ_WORDS) do
      if line:find(word, 1, true) == 1 then
        return 'rocq'
      end
    end
  end

  -- Neovim's own guess tells Verilog, V and Coq apart.
  local ft = require('vim.filetype.detect').v(path, buf)

  if ft == 'coq' then
    return 'rocq'
  end

  return ft
end

vim.filetype.add {
  extension = { v = detect_v },
  filename = {
    _RocqProject = 'rocqproject',
    _CoqProject = 'rocqproject',
  },
}

local group = vim.api.nvim_create_augroup('rocq-tools', { clear = true })

vim.api.nvim_create_autocmd('ColorScheme', {
  group = group,
  callback = function()
    require('rocq-tools.highlights').define_colors()
    require('rocq-tools.highlights').reapply_all()
  end,
})

vim.api.nvim_create_autocmd('WinResized', {
  group = group,
  callback = function()
    for _, win in ipairs(vim.v.event.windows) do
      local ok, buf = pcall(vim.api.nvim_win_get_buf, win)
      if ok and vim.bo[buf].filetype == 'rocqgoals' then
        require('rocq-tools.goals').render()
      end
    end
  end,
})

vim.api.nvim_create_autocmd('BufWinEnter', {
  group = group,
  callback = function()
    if package.loaded['rocq-tools.winbar'] then
      require('rocq-tools.winbar').refresh_win(vim.api.nvim_get_current_win())
    end
  end,
})

-- Closing the last real window also closes the panels, so `:q` leaves Neovim as usual.
vim.api.nvim_create_autocmd('QuitPre', {
  group = group,
  callback = function()
    local panels = { rocqgoals = true }
    local others = 0
    local ours = {}

    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      if panels[vim.bo[buf].filetype] then
        table.insert(ours, win)
      elseif vim.api.nvim_win_get_config(win).relative == '' then
        others = others + 1
      end
    end

    if others == 1 then
      for _, win in ipairs(ours) do
        pcall(vim.api.nvim_win_close, win, true)
      end
    end
  end,
})

vim.api.nvim_create_autocmd('MenuPopup', {
  group = group,
  callback = function()
    require('rocq-tools.commands').popup_menu(vim.bo.filetype == 'rocq')
  end,
})

require('rocq-tools.commands').define_plugs()

vim.api.nvim_create_user_command('Rocq', function(opts)
  require('rocq-tools.commands').run(opts)
end, {
  nargs = '*',
  range = true,
  desc = 'Rocq',
  complete = function(arg_lead, cmdline)
    return require('rocq-tools.commands').complete(arg_lead, cmdline)
  end,
})
