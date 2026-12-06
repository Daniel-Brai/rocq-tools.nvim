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

https://github.com/user-attachments/assets/e733afec-4ce3-4fd0-b554-c94bb9951f59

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
- [`vsrocqtop`](https://github.com/rocq-prover/vsrocq) 2.4 or newer, installed with `opam install vsrocq-language-server`
- [`rocq`](https://rocq-prover.org/install) 9.0 or newer, installed with `opam install rocq-prover`

> [!TIP]
>
> With [opam](https://opam.ocaml.org/doc/Install.html) set up, `:Rocq install` installs both for you.
> The plugin also offers to do it when it can't find vsrocqtop.

### Supported versions

rocq-tools supports a window of versions, not every release.

| Tool | Supported | Tested up to |
| --- | --- | --- |
| Neovim | 0.12 and newer | 0.12.6 |
| vsrocq | the two newest minor lines, now 2.4 and 2.5 | 2.5.1 |
| Rocq | 9.0 and newer | 9.3.0 |

- Older versions get one warning that says how to upgrade. The plugin doesn't work around them.
- Coq 8.x and the older vscoq server aren't supported.
- Newer versions than the tested ones run as usual. `:checkhealth rocq-tools` says when you're past the tested ones.
- Inside the window, a few features need a newer vsrocq. `:Rocq interrupt` needs 2.5.0. From 2.5.1 a step waits until the server has read your last edit, since 2.5.1 drops a step that comes while it reads one.
- When vsrocq ships a new minor line, the oldest one leaves the window in the next minor release of rocq-tools, with a note in the [changelog](./CHANGELOG.md).

### Getting opam

Pick whichever fits your setup, then run `opam init` once.

<details>
<summary>macOS</summary>

```bash
brew install opam gmp
```

</details>

<details>
<summary>Debian or Ubuntu</summary>

```bash
sudo apt install opam build-essential libgmp-dev
```

</details>

<details>
<summary>Fedora</summary>

```bash
sudo dnf install opam gcc make gmp-devel
```

</details>

<details>
<summary>Arch</summary>

```bash
sudo pacman -S opam base-devel gmp
```

</details>

<details>
<summary>Windows (WSL)</summary>

Use Neovim and opam inside WSL. Install WSL with Ubuntu from PowerShell, then restart.

```powershell
wsl --install
```

Then, in the Ubuntu shell.

```bash
sudo apt install opam build-essential libgmp-dev
```

</details>

<details>
<summary>asdf</summary>

```bash
asdf plugin add opam https://github.com/asdf-community/asdf-opam.git
asdf install opam latest
asdf set -u opam latest
```

</details>

<details>
<summary>mise</summary>

```bash
mise use -g opam@latest
```

</details>

<details>
<summary>The official install script</summary>

```bash
bash -c "sh <(curl -fsSL https://opam.ocaml.org/install.sh)"
```

</details>

Then set it up.

```bash
opam init
```

opam builds Rocq from source, so it needs a C compiler, `make` and GMP.
The system package lines above install them. With asdf, mise or the script, install those from your package manager too.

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

<img src="media/goals-panel.png" alt="The goals panel beside a proof, with two goals after induction" />

The panel opens next to your code as soon as Rocq has a proof state to show.
Main, Shelved and Given up goals sit in tabs and whatever Rocq printed sits underneath.

`<CR>` folds a goal. `c` hides its hypotheses and `C` hides them all.
`]g` and `[g` jump between goals and `<Tab>` switches tabs.

Finish a subproof and the panel tells you, along with the goals still waiting for a bullet.
Deep terms show up as `[...]`. Press `E` to see them in full or `+` and `-` to change the depth.

Change a sentence the goals came from and the panel clears until you step again, so it never shows goals that are out of date.

Set `server.goals.display = 'Tabs'` if you'd rather see one goal at a time.
</details>

<details>
  <summary>
    <b>Stepping and checking</b>
  </summary>

<img src="media/stepping-error.png" alt="A failed rewrite underlined in red, with the error chip in the winbar" />

Step forward or back one sentence, check up to the cursor or check the whole file.
Checking up to the cursor includes the sentence it sits on, so with the cursor on a `Qed.` the proof gets closed.
Checked code gets a green background and a bar in the sign column.
An error stops checking right there, and the sentence flashes red with the cursor on it.

`:Rocq mode` turns on continuous checking, which follows the cursor once it rests for a moment.
`:Rocq interrupt` stops a proof search that's taking too long and `:Rocq reset` starts the file over.

The winbar shows how far checking got and how many errors there are, with buttons for all of the above.
The status line shows the mode and a spinner while Rocq works.
</details>

<details>
  <summary>
    <b>Keyword docs</b>
  </summary>

<img src="media/keyword-docs.png" alt="K on induction shows its syntax, an explanation and an example" />

`K` on a tactic, command or keyword tells you what it does.
You get the syntax, a short explanation, an example that compiles and a link to the reference manual.
Two-word commands like `Print Assumptions` work too, and so do bullets and tacticals like `;` and `||`.

`K` on a name you defined still shows its type from vsrocqtop in the same window.
</details>

<details>
  <summary>
    <b>Hover on names and notations</b>
  </summary>

`K` on a notation like `=?`, `::` or `++` shows what it stands for and the type of the function behind it.
When a symbol has several notations, only the ones that fit the code around it show up.

`K` on a name bound in a statement, a definition or a `fun` shows its type, like `n : nat` in `forall n : nat, ...`.
It's read from the source, and when the source leaves the type out Rocq works it out.

Inside a proof, `K` on a hypothesis shows its type in the state where it's used.
A name that an `intros` or an `as [| k]` pattern introduces shows the type it gets in its goal.

Notations and hypotheses need the file checked that far, and the hover says so when it isn't.
</details>

<details>
  <summary>
    <b>Queries</b>
  </summary>

<img src="media/search.png" alt="The live search picker with results for (_ ++ [])" />
<img src="media/query-check.png" alt="Check app_nil_r answered in a float" />

`:Rocq search` opens a live Telescope picker.
Type a pattern like `(_ + 0)` and results come in as you type, each statement in the preview.
`<CR>` copies a name, `<C-y>` inserts it and `<C-p>` prints its definition.
Search sees everything Rocq has checked up to the end of the cursor's line, so check that far first.
When nothing matches the picker tells you why.

`:Rocq check`, `about`, `locate` and `print` answer in a float in the middle of the screen.
They take the word under the cursor or your selection in visual mode.
`:Rocq queries` brings back earlier answers.
</details>

<details>
  <summary>
    <b>Building and testing</b>
  </summary>

<img src="media/test-admitted.png" alt=":Rocq test listing an admitted lemma in the quickfix list" />

`:Rocq build` works out how your project builds and runs it. Errors go to the quickfix list.

- A `dune-project` that uses Rocq runs `dune build`.
- A `_RocqProject` or `_CoqProject` uses your Makefile or writes one with `rocq makefile`.
- A file on its own runs `rocq compile`.

`:Rocq test` runs `dune test` or `make test` and then lists anything still admitted.
`:Rocq admitted` lists every `Admitted`, `admit` and axiom in the project and skips comments.
`:Rocq compile` builds the current file and whatever it needs.
</details>

<details>
  <summary>
    <b>New projects</b>
  </summary>

<img src="media/new-project.png" alt="A new project opened on its theory file" />

`:Rocq new Demo` writes a project with a theory, a test file and a Makefile.
`:Rocq new Demo dune` does the same for dune.
The tests are Rocq examples whose proofs have to check, so `:Rocq test` passes from the start.
</details>

<details>
  <summary>
    <b>Quick fixes</b>
  </summary>

vsrocqtop suggests fixes for some errors, and they show up in `vim.lsp.buf.code_action()` like any other code action.
`:Rocq fix` works too.
</details>

<details>
  <summary>
    <b>Proof outline</b>
  </summary>

<img src="media/proof-outline.png" alt=":Rocq proofs listing the proofs in the file" />

`:Rocq proofs` lists the proofs in the file so you can jump to one. `:Rocq steps` lists every tactic as well.
</details>

<details>
  <summary>
    <b>Language server features</b>
  </summary>

<img src="media/references.png" alt="References to rev from the build's .glob files" />

Hover shows the type and docs of a name once the file is checked up to it.
Document symbols, highlights of the name under the cursor, folding and diagnostics come from vsrocqtop.

rocq-tools fills in what vsrocqtop leaves out with a small language server that runs inside Neovim.

- Go to definition works for names defined in the open file too.
- Find references and workspace symbols read the `.glob` files your build writes. A file that changed since its last build gets searched by name instead.
- Rename uses the same `.glob` files and changes every use across the project. It won't guess, so when a file it would touch changed since the last build it asks you to run `:Rocq build` first.
- Hover on a keyword or tactic shows its docs, and hover on a notation, binder or hypothesis shows what it is.

Completion is off in the server by default. Turn it on with `server.completion.enable = true`.
</details>

<details>
  <summary>
    <b>Formatting</b>
  </summary>

<img src="media/format-before.png" alt="Code before :Rocq format" />
<img src="media/format-after.png" alt="The same code after :Rocq format" />

`:Rocq format`, `vim.lsp.buf.format()` and format on save all use the rocq-tools formatter, which is written in Lua.
It puts one sentence on each line and indents proofs, bullets and `{ }` blocks.
`match` and `Inductive` get laid out vertically, `:` `:=` and operators get spaces and long lines wrap at 80 columns.

It only ever touches whitespace and line breaks, and tokens and comments stay as they are.
Every result gets checked against the original before it reaches your buffer.

Sentences that hold a comment keep the layout you gave them, and so do multi-line Hoare triples and `<{ ... }>` programs.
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

### Installing with opam

`:Rocq install` runs `opam install rocq-prover vsrocq-language-server` in a terminal split and starts the server when it's done.
It uses your active switch. To keep Rocq in its own switch, name one.

```lua
vim.g.rocq_tools = {
  install = {
    switch = 'rocq-tools', -- a switch opam knows, or a new one under stdpath('data')
    packages = { 'rocq-prover', 'vsrocq-language-server', 'dune' },
  },
}
```

The plugin then runs vsrocqtop, rocq and dune from that switch. It doesn't install opam itself.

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
