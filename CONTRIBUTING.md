# Contributing to rocq-tools.nvim

Thanks for helping out. Bug reports, ideas and pull requests are all welcome.

## Reporting a bug

Open a [bug report](https://github.com/Daniel-Brai/rocq-tools.nvim/issues/new?labels=bug) and paste the output of `:Rocq setup`.
It lists the Neovim, Rocq and vsrocq versions and the paths the plugin uses.
The output of `:checkhealth rocq-tools` helps too.

A small `.v` file that shows the problem saves a lot of guessing.
A screenshot or a short screen recording of the error helps a lot too, especially for anything in the goals panel, the winbar or the highlights.
GitHub takes images and videos dropped straight into the issue.

## Asking for a feature

Open a [feature request](https://github.com/Daniel-Brai/rocq-tools.nvim/issues/new?labels=enhancement) first if the change is big.
That way we can agree on the shape before you write the code.

## Setting up

You need Neovim 0.12 or newer.
The integration tests also need Rocq and vsrocqtop. The [README](./README.md#getting-opam) shows how to get opam, then run this.

```bash
opam install rocq-prover vsrocq-language-server
```

Clone the repo and point Neovim at your copy, for example with `vim.opt.rtp:prepend('~/path/to/rocq-tools.nvim')`.

## Running the tests

CI runs the tests with [Lux](https://github.com/lumen-oss/lux).

```bash
lx --nvim test
```

You can also run them with busted and nlua from LuaRocks.

```bash
luarocks --local --lua-version=5.1 install busted
```

```bash
luarocks --local --lua-version=5.1 install nlua
```

Your own `:Rocq settings` live in `stdpath('state')` and the tests pick them up.
Run the tests with an empty state folder so continuous mode or other saved choices don't change the results.

```bash
eval "$(luarocks --lua-version=5.1 path)" && XDG_STATE_HOME=$(mktemp -d) busted
```

The specs in `spec/integration` start a real vsrocqtop. They skip themselves when it isn't installed.
To run only those, pass the folder.

```bash
XDG_STATE_HOME=$(mktemp -d) busted spec/integration
```

## Formatting and linting

CI checks formatting with [StyLua](https://github.com/JohnnyMorganz/StyLua) and linting with [luacheck](https://github.com/lunarmodules/luacheck).
Run both before you push.

```bash
stylua --check .
```

```bash
luacheck lua spec
```

## Where things live

| Path | What's there |
| --- | --- |
| `plugin/rocq-tools.lua` | Filetype detection and the `:Rocq` command. It loads before any `.v` file opens, so keep it small. |
| `ftplugin/` | Runs for each `.v` buffer and starts the server. |
| `lua/rocq-tools/lsp.lua` | The vsrocqtop client and its `prover/*` messages. |
| `lua/rocq-tools/compat.lua` | The supported versions and the features that need a newer vsrocq. |
| `lua/rocq-tools/install.lua` | `:Rocq install`. |
| `lua/rocq-tools/config/` | Defaults, the option types and the config check. |
| `doc/rocq-tools.txt` | The help file. It's written by hand. |
| `spec/` | Unit specs, with the ones that need vsrocqtop in `spec/integration`. |

## Supported versions

rocq-tools supports a window of versions, listed in the [README](./README.md#supported-versions) and in `lua/rocq-tools/compat.lua`.
Please don't add workarounds for versions below it.

A feature that needs a newer vsrocq goes in `compat.FEATURES` with the first version that has it.
Check it with `compat.has()` and tell the user what they need when it's missing.

## Docs

Update the README and `doc/rocq-tools.txt` when you add or change a command, a key or an option.
The help file isn't generated, so keep its table of contents and tags in line.
Run `:helptags doc` to check the tags.

Messages and docs use short sentences in plain words.

## Commits

Commit messages follow [Conventional Commits](https://www.conventionalcommits.org).
release-please builds the changelog and the version from them.

| Prefix | Use it for | Release |
| --- | --- | --- |
| `feat:` | something new for users | minor |
| `fix:` | a bug fix | patch |
| `docs:` | docs only | none |
| `style:` | formatting only | none |
| `refactor:` | code changes that don't change behaviour | none |
| `test:` | specs only | none |
| `chore:` | tooling and CI | none |

Add `!` after the prefix, as in `feat!:`, for a breaking change, and say what breaks in the body.

Leave `CHANGELOG.md` and `version.txt` alone. release-please writes them.

## Pull requests

Keep a pull request to one change.
The template asks what changed, how you tested it and which versions you ran it on.
Add a screenshot or a short video when the change shows up on screen, or to show the bug it fixes.
CI runs the tests on Neovim stable and nightly and checks formatting and lint.
