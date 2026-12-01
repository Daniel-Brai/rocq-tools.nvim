if vim.b.did_ftplugin then
  return
end
vim.b.did_ftplugin = true

if vim.fn.has('nvim-0.12') ~= 1 then
  return
end

local buf = vim.api.nvim_get_current_buf()
local config = require('rocq-tools.config.internal')
require('rocq-tools.settings').load()

vim.bo[buf].commentstring = '(* %s *)'
vim.bo[buf].comments = 's1:(*,mb:*,ex:*)'
vim.bo[buf].iskeyword = "@,48-57,_,192-255,'"
vim.bo[buf].shiftwidth = 2
vim.bo[buf].softtabstop = 2
vim.bo[buf].expandtab = true
vim.bo[buf].autoindent = true
vim.bo[buf].formatoptions = vim.bo[buf].formatoptions .. 'croql'

vim.b[buf].undo_ftplugin =
  'setlocal commentstring< comments< iskeyword< shiftwidth< softtabstop< expandtab< autoindent< formatoptions<'

if config.ui.lsp_folding then
  vim.wo[0][0].foldmethod = 'expr'
  vim.wo[0][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
  vim.wo[0][0].foldlevel = 99
end

local highlights = require('rocq-tools.highlights')
highlights.define_colors()

require('rocq-tools.lsp').enable()
require('rocq-tools.helper').enable()
require('rocq-tools.commands').buffer_keymaps(buf)
require('rocq-tools.winbar').attach(vim.api.nvim_get_current_win())

local group = vim.api.nvim_create_augroup('rocq-tools.buf.' .. buf, { clear = true })

vim.api.nvim_create_autocmd('CursorMoved', {
  group = group,
  buf = buf,
  callback = function()
    require('rocq-tools.lsp').cursor_moved(buf)
  end,
})

vim.api.nvim_create_autocmd('BufWinEnter', {
  group = group,
  buf = buf,
  callback = function()
    highlights.apply(buf)
  end,
})
