<!-- markdownlint-disable -->
<br />
<div align="center">
  <h1>rocq-tools.nvim</h1>
  <p align="center">
    <a href="./doc/rocq-tools.txt"><strong>Explore the docs »</strong></a>
    <br />
    <br />
    <a href="https://github.com/Daniel-Brai/rocq-tools.nvim/issues/new?labels=bug">Report Bug</a>
    ·
    <a href="https://github.com/Daniel-Brai/rocq-tools.nvim/issues/new?labels=enhancement">Request Feature</a>
  </p>
  <p>
    <strong>
      Supercharge your Rocq experience in <a href="https://neovim.io/">Neovim</a>
    </strong>
  </p>
  <p>🐓</p>

[![Neovim][neovim-shield]][neovim-url]
[![Lua][lua-shield]][lua-url]
[![Rocq][rocq-shield]][rocq-url]

[![MIT License][license-shield]][license-url]
[![Issues][issues-shield]][issues-url]
[![Build Status][ci-shield]][ci-url]
[![LuaRocks][luarocks-shield]][luarocks-url]
</div>
<!-- markdownlint-restore -->

> [!NOTE]
>
> - Just works. No need to call `setup`.
> - No dependency on `nvim-lspconfig`. Uses `vim.lsp.config()` from Neovim 0.12.
> - Lazy loads by itself on the first `.v` buffer.

## :link: Quick Links

- [:pencil: Prerequisites](#pencil-prerequisites)
- [:inbox_tray: Installation](#inbox_tray-installation)
- [:zap: Quick Setup](#zap-quick-setup)
- [:books: Usage / Features](#books-usage--features)
- [:gear: Configuration](#gear-configuration)
- [:stethoscope: Troubleshooting](#stethoscope-troubleshooting)
- [:link: Related Projects](#link-related-projects)

## :grey_question: Do I need rocq-tools.nvim

You want it if you write Rocq or Coq in Neovim and miss stepping through proofs with the goals beside you.
It talks to `vsrocqtop`, the same language server the official Rocq editor tooling uses.
So you get the same proof states, queries and diagnostics, laid out in Neovim windows.
It also builds and tests your project, which the server doesn't do.

## :pencil: Prerequisites

### Required

- `neovim >= 0.12`
- [`vsrocqtop`](https://github.com/rocq-prover/vsrocq), installed with `opam install vsrocq-language-server`
- [`rocq`](https://rocq-prover.org/install), installed with `opam install rocq-prover`

### Optional

- [`telescope.nvim`](https://github.com/nvim-telescope/telescope.nvim) for the live search picker
- [`dune`](https://dune.build) or `make` to build and test projects
- [`nvim-cmp`](https://github.com/hrsh7th/nvim-cmp) with `cmp-nvim-lsp` for completion from the server

## :inbox_tray: Installation

### Using Neovim's built-in plugin manager

Add it with `vim.pack` from Neovim 0.12.

```lua
vim.pack.add {
  'https://github.com/Daniel-Brai/rocq-tools.nvim',
}
```

### [`lazy.nvim`](https://github.com/folke/lazy.nvim)

Add this spec to your plugins.

```lua
{
  'Daniel-Brai/rocq-tools.nvim',
  version = '^0.1',
  lazy = false, -- This plugin is already lazy
}
```

> [!TIP]
>
> It's best to pin a version.
> Releases follow [SemVer](https://semver.org) and breaking changes only land in major versions.

### LuaRocks

Install it with [rocks.nvim](https://github.com/nvim-neorocks/rocks.nvim).

```vim
:Rocks install rocq-tools.nvim
```

## :zap: Quick Setup

There's nothing to set up.
Open a `.v` file and vsrocqtop starts for its project.

`.v` files get the `rocq` filetype inside a `_RocqProject` or `_CoqProject` project, or when they start like Rocq source.
Verilog and V files keep their filetypes.

The defaults are the keys most people expect.

| Key | Action |
| --- | --- |
| `<M-Down>` | Step forward |
| `<M-Up>` | Step backward |
| `<M-Right>` | Check up to the cursor |
| `<M-End>` | Check the whole file |
| `<C-M-k>` | Search |
| `<C-M-c>` | Check |
| `<C-M-p>` | Print |
| `<C-M-a>` | About |
| `<C-M-l>` | Locate |
| `<leader>rg` | Show or hide the goals panel |
| `<leader>rb` | Build |
| `<leader>rt` | Test |

See `:h rocq-tools.keys` for the rest, and the `keymaps` table to change them.

## :books: Usage / Features

<details>
  <summary>
    <b>Goals panel</b>
  </summary>

The panel opens beside your code the first time Rocq shows a proof state.
It has the Main, Shelved and Given up goals in tabs, and the messages Rocq printed below.

Each goal folds with `<CR>`. `c` hides its hypotheses and `C` hides them all.
`]g` and `[g` move between goals and `<Tab>` switches tabs.

When a subproof is done the panel says so and lists the unfocused goals you can bullet into next.
Deep terms show as `[...]`. `E` shows them in full and `+` or `-` changes the depth.

Set `server.goals.display = 'Tabs'` to see one goal at a time.
</details>

<details>
  <summary>
    <b>Stepping and checking</b>
  </summary>

Step forward and back a sentence at a time, check up to the cursor or check the whole file.
The checked part of the buffer is shaded green with a bar in the sign column.
When checking stops at an error, the failing sentence flashes red and the cursor moves to it.

`:Rocq mode` switches to continuous checking, which follows your cursor as it moves.
`:Rocq interrupt` stops a long proof search and `:Rocq reset` starts the file over.

The winbar has buttons for all of it, and the status line shows the mode and a spinner while Rocq works.
</details>

<details>
  <summary>
    <b>Queries</b>
  </summary>

`:Rocq search` opens a live Telescope picker.
Type a pattern like `(_ + 0)` and results stream in, with each statement in the preview.
`<CR>` copies a name, `<C-y>` inserts it and `<C-p>` prints its definition.

`:Rocq check`, `about`, `locate` and `print` answer in a float in the middle of the screen.
Each one takes the word under the cursor, or your selection in visual mode.
`:Rocq queries` brings back earlier answers.
</details>

<details>
  <summary>
    <b>Building and testing</b>
  </summary>

`:Rocq build` works out how your project builds and runs it. Errors land in the quickfix list.

- A `dune-project` that uses rocq runs `dune build`.
- A `_RocqProject` or `_CoqProject` uses your Makefile, or writes one with `rocq makefile`.
- A file on its own runs `rocq compile`.

`:Rocq test` runs `dune test` or `make test`, then lists anything still admitted.
`:Rocq admitted` lists every `Admitted`, `admit` and axiom in the project, skipping comments.
`:Rocq compile` builds the current file and what it needs.
</details>

<details>
  <summary>
    <b>New projects</b>
  </summary>

`:Rocq new Demo` writes a project with a theory, a test file and a Makefile.
`:Rocq new Demo dune` does the same for dune.
The tests are Rocq examples whose proofs must check, so `:Rocq test` passes from the start.
</details>

<details>
  <summary>
    <b>Quick fixes</b>
  </summary>

vsrocqtop suggests fixes for some errors.
They show up in `vim.lsp.buf.code_action()` like any other code action, or with `:Rocq fix`.
</details>

<details>
  <summary>
    <b>Proof outline</b>
  </summary>

`:Rocq proofs` lists the proofs in the file to jump to. `:Rocq steps` lists every tactic too.
</details>

<details>
  <summary>
    <b>Language server features</b>
  </summary>

Hover shows the type and docs of a name once the file is checked up to it.
Document symbols, highlights of a name under the cursor, folding and diagnostics come from vsrocqtop.

rocq-tools adds what vsrocqtop leaves out, through a small language server that runs inside Neovim.

- Go to definition also works for names defined in the open file.
- Find references and workspace symbols read the `.glob` files your build writes. A file changed since its last build is searched by name instead.
- Rename uses the same `.glob` files and changes every use across the project. If a file it would touch changed since the last build, it asks you to run `:Rocq build` first rather than guess.

Completion is off in the server by default. Turn it on with `server.completion.enable = true`.
</details>

<details>
  <summary>
    <b>Formatting</b>
  </summary>

`:Rocq format`, `vim.lsp.buf.format()` and format on save all use the rocq-tools formatter, written in Lua.
It puts one sentence on each line and indents proofs, bullets and `{ }` blocks.
It lays out `match` and `Inductive` vertically, spaces `:`, `:=` and operators, and wraps long lines at 80 columns.

It only ever changes whitespace and line breaks, never a token, and it keeps every comment.
Each result is checked against the original before it touches your buffer.
Formatting all of Logical Foundations and Programming Language Foundations, the books still compile file for file.

Sentences that hold a comment, and multi-line Hoare triples or `<{ ... }>` programs, keep the layout you gave them.
Set the width with `format = { width = 100 }`.
</details>

## :gear: Configuration

Set `vim.g.rocq_tools` before the first `.v` file opens.
It can also be a function that returns the table, like this one.

```lua
---@type rocq-tools.Opts
vim.g.rocq_tools = {
  server = {
    proof = { mode = 1 }, -- Continuous checking
    goals = { display = 'Tabs' },
  },
  ui = {
    position = 'right',
    size = 0.4,
  },
  keymaps = {
    admitted = false,
  },
}
```

The `server` table goes to vsrocqtop as it is.
Client fields the plugin doesn't set, like `on_attach`, can go in `vim.lsp.config('vsrocq', { ... })`.
The plugin's own fields win, so nvim-lspconfig's `vsrocq` config doesn't get in the way.

`:Rocq settings` changes most options while you work and keeps them for the next session.
See `:h rocq-tools.config` for every option.

### Key bindings

Every default key comes from the `keymaps` table, so you can change any of them.
Give a key a new value, set it to `false` to drop it, or set `keymaps = false` to bind none.

```lua
vim.g.rocq_tools = {
  keymaps = {
    step_forward = '<C-j>',
    step_backward = '<C-k>',
    interpret_to_point = '<C-l>',
    admitted = false,
  },
}
```

Each action also has a `<Plug>` mapping, so you can bind it yourself in any mode it supports.
The query mappings work in visual mode too and use the selected text.

```lua
vim.g.rocq_tools = { keymaps = false }

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'rocq',
  callback = function(ev)
    vim.keymap.set({ 'n', 'i' }, '<C-j>', '<Plug>(RocqStepForward)', { buf = ev.buf })
    vim.keymap.set({ 'n', 'i' }, '<C-k>', '<Plug>(RocqStepBackward)', { buf = ev.buf })
    vim.keymap.set('n', '<leader>cc', '<Plug>(RocqCheck)', { buf = ev.buf })
  end,
})
```

| `keymaps` key | Default | `<Plug>` mapping |
| --- | --- | --- |
| `step_forward` | `<M-Down>` | `<Plug>(RocqStepForward)` |
| `step_backward` | `<M-Up>` | `<Plug>(RocqStepBackward)` |
| `interpret_to_point` | `<M-Right>` | `<Plug>(RocqInterpretToPoint)` |
| `interpret_to_end` | `<M-End>` | `<Plug>(RocqInterpretToEnd)` |
| `about` | `<C-M-a>` | `<Plug>(RocqAbout)` |
| `search` | `<C-M-k>` | `<Plug>(RocqSearch)` |
| `check` | `<C-M-c>` | `<Plug>(RocqCheck)` |
| `locate` | `<C-M-l>` | `<Plug>(RocqLocate)` |
| `print` | `<C-M-p>` | `<Plug>(RocqPrint)` |
| `goals` | `<leader>rg` | `<Plug>(RocqGoals)` |
| `query` | `<leader>rq` | `<Plug>(RocqQuery)` |
| `queries` | `<leader>rh` | `<Plug>(RocqQueries)` |
| `interrupt` | `<leader>ri` | `<Plug>(RocqInterrupt)` |
| `reset` | `<leader>rr` | `<Plug>(RocqReset)` |
| `mode` | `<leader>rm` | `<Plug>(RocqMode)` |
| `proofs` | `<leader>ro` | `<Plug>(RocqProofs)` |
| `fix` | `<leader>rf` | `<Plug>(RocqFix)` |
| `settings` | `<leader>rs` | `<Plug>(RocqSettings)` |
| `build` | `<leader>rb` | `<Plug>(RocqBuild)` |
| `compile` | `<leader>rc` | `<Plug>(RocqCompile)` |
| `test` | `<leader>rt` | `<Plug>(RocqTest)` |
| `admitted` | `<leader>ra` | `<Plug>(RocqAdmitted)` |

The keys inside the goals panel are listed with `?` in the panel.
To change one, map it in a `FileType rocqgoals` autocmd. Your mapping replaces the default.

### Status line

Put the status text in lualine like this.

```lua
require('lualine').setup {
  sections = {
    lualine_x = {
      { function() return require('rocq-tools').statusline() end },
    },
  },
}
```

## :stethoscope: Troubleshooting

### Health checks

Run the health check to see what's missing.

```vim
:checkhealth rocq-tools
```

### Logs

`:Rocq log` shows the debug messages vsrocqtop sends. `:Rocq lspLog` opens the Neovim LSP log.
`:Rocq setup` prints the versions and paths, ready to paste into a bug report.

### FAQ

#### Stepping right after opening a file does nothing

vsrocqtop needs a moment to read the file first. Steps sent before that are dropped, so try again.

#### `Require` can't find a file of my project

vsrocqtop loads the compiled `.vo` files of other files.
Run `:Rocq build` after changing a file that others import.

#### Go to definition does nothing on a name from the standard library

vsrocqtop jumps only when the `.v` source sits next to the compiled `.vo`.
An opam install of Rocq ships the `.vo` files without most sources.

#### My `.v` file opened as Verilog

The file isn't in a `_RocqProject` project and doesn't start like Rocq.
Add a `_RocqProject` or set the filetype with `vim.filetype.add { extension = { v = 'rocq' } }`.

## :link: Related Projects

- [`vsrocq`](https://github.com/rocq-prover/vsrocq). The language server this plugin uses.
- [`coq-lsp`](https://github.com/ejgallego/coq-lsp). Another Rocq language server.
- [`Coqtail`](https://github.com/whonore/Coqtail). Interactive Rocq in Vim with its own backend.

## :page_facing_up: License

[MIT](./LICENSE)

<!-- MARKDOWN LINKS & IMAGES -->
[neovim-shield]: https://img.shields.io/badge/NeoVim-%2357A143.svg?&style=for-the-badge&logo=neovim&logoColor=white
[neovim-url]: https://neovim.io/
[lua-shield]: https://img.shields.io/badge/lua-%232C2D72.svg?style=for-the-badge&logo=lua&logoColor=white
[lua-url]: https://www.lua.org/
[rocq-shield]: https://img.shields.io/badge/rocq-%23260B5E.svg?style=for-the-badge&logoColor=white
[rocq-url]: https://rocq-prover.org/
[license-shield]: https://img.shields.io/github/license/Daniel-Brai/rocq-tools.nvim.svg?style=for-the-badge
[license-url]: https://github.com/Daniel-Brai/rocq-tools.nvim/blob/main/LICENSE
[issues-shield]: https://img.shields.io/github/issues/Daniel-Brai/rocq-tools.nvim.svg?style=for-the-badge
[issues-url]: https://github.com/Daniel-Brai/rocq-tools.nvim/issues
[ci-shield]: https://img.shields.io/github/actions/workflow/status/Daniel-Brai/rocq-tools.nvim/tests.yml?style=for-the-badge&label=tests
[ci-url]: https://github.com/Daniel-Brai/rocq-tools.nvim/actions/workflows/tests.yml
[luarocks-shield]: https://img.shields.io/luarocks/v/daniel-brai/rocq-tools.nvim?logo=lua&color=purple&style=for-the-badge
[luarocks-url]: https://luarocks.org/modules/daniel-brai/rocq-tools.nvim
