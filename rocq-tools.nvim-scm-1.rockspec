rockspec_format = '3.0'
package = 'rocq-tools.nvim'
version = 'scm-1'

description = {
  summary = '🐓 Supercharge your Rocq experience in Neovim. Goals panel, stepping, queries, builds and tests on top of vsrocqtop.',
  license = 'MIT',
  labels = { 'neovim', 'nvim', 'plugin', 'rocq', 'coq', 'proof-assistant', 'lsp', 'vsrocq' },
}

dependencies = {
  'lua == 5.1',
}

test_dependencies = {
  'nlua',
}

source = {
  url = 'git://github.com/Daniel-Brai/' .. package,
}

build = {
  type = 'builtin',
  copy_directories = {
    'doc',
    'ftplugin',
    'plugin',
    'syntax',
  },
}
