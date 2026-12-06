-- The config in use: the defaults with `vim.g.rocq_tools` merged over them.
-- An invalid `vim.g.rocq_tools` is reported and the defaults are used instead.

---@class rocq-tools.Config
---@field cmd string[]
---@field root_markers string[]
---@field server rocq-tools.internal.Server
---@field ui rocq-tools.internal.Ui
---@field format { width: integer }
---@field keymaps table<string, string|false>|false
---@field install { switch: string|false, packages: string[] }

---@class rocq-tools.internal.Server
---@field memory { limit: number }
---@field interrupt { preempt: boolean }
---@field goals rocq-tools.internal.Goals
---@field proof rocq-tools.internal.Proof
---@field completion { enable: boolean, unificationLimit: integer, algorithm: 0|1 }
---@field diagnostics { full: boolean }

---@class rocq-tools.internal.Goals
---@field auto boolean
---@field display 'List'|'Tabs'
---@field ppmode 'Pp'
---@field messages { full: boolean }
---@field maxDepth integer

---@class rocq-tools.internal.Proof
---@field mode 0|1
---@field pointInterpretationMode 0|1
---@field cursor { sticky: boolean }
---@field delegation 'None'|'Skip'|'Delegate'
---@field workers integer
---@field block boolean
---@field ['display-buttons'] boolean

---@class rocq-tools.internal.Ui
---@field position 'right'|'left'|'top'|'bottom'
---@field size number
---@field focus boolean
---@field goals_open 'all'|'first'
---@field highlight_processed 'auto'|boolean
---@field signs boolean
---@field sign_text string
---@field error_flash boolean
---@field lsp_folding boolean

---@type rocq-tools.Config
local default_config = {
  cmd = { 'vsrocqtop' },
  root_markers = { '_RocqProject', '_CoqProject', 'dune-project', '.git' },

  server = {
    memory = { limit = 4 },
    interrupt = { preempt = false },
    goals = {
      auto = true,
      display = 'List',
      ppmode = 'Pp',
      messages = { full = true },
      maxDepth = 17,
    },
    proof = {
      mode = 0,
      pointInterpretationMode = 0,
      cursor = { sticky = true },
      delegation = 'None',
      workers = 1,
      block = true,
      ['display-buttons'] = true,
    },
    completion = { enable = false, unificationLimit = 100, algorithm = 1 },
    diagnostics = { full = false },
  },

  format = {
    width = 80,
  },

  install = {
    switch = false,
    packages = { 'rocq-prover', 'vsrocq-language-server' },
  },

  ui = {
    position = 'right',
    size = 0.4,
    focus = false,
    goals_open = 'all',
    highlight_processed = 'auto',
    signs = true,
    sign_text = '▎',
    error_flash = true,
    lsp_folding = true,
  },

  keymaps = {
    step_forward = '<M-Down>',
    step_backward = '<M-Up>',
    interpret_to_point = '<M-Right>',
    interpret_to_end = '<M-End>',
    about = '<C-M-a>',
    search = '<C-M-k>',
    check = '<C-M-c>',
    locate = '<C-M-l>',
    print = '<C-M-p>',
    goals = '<leader>rg',
    query = '<leader>rq',
    queries = '<leader>rh',
    interrupt = '<leader>ri',
    reset = '<leader>rr',
    mode = '<leader>rm',
    proofs = '<leader>ro',
    fix = '<leader>rf',
    settings = '<leader>rs',
    build = '<leader>rb',
    compile = '<leader>rc',
    test = '<leader>rt',
    admitted = '<leader>ra',
  },
}

local opts = vim.g.rocq_tools or {}
if type(opts) == 'function' then
  opts = opts()
end

---@type rocq-tools.Config
local config = vim.tbl_deep_extend('force', default_config, opts)

local err = require('rocq-tools.config.check').validate(config)
if err then
  vim.notify(err, vim.log.levels.ERROR)
  config = default_config
end

return config
