# rex-hop.nvim

[Demo and installation guide](https://lostcycle.github.io/rex-hop.nvim/)

Use Ctrl-h/j/k/l to move left, down, up and right. In Neovim normal mode,
the keys visit splits first. At an edge, Rex takes over. In a shell, Rex
moves directly between panes. No setup call or dependencies beyond Neovim
0.10+ and Rex with its CLI on PATH.

![Illustrated demo of Ctrl-l moving from Neo-tree through rex.lua into Rex and Ctrl-h moving back](.github/rex-hop-neotree.gif)

## Install

Add this spec to your lazy.nvim plugin list.

```lua
{ "lostcycle/rex-hop.nvim", lazy = false },
```

Run `:Lazy sync`. To find the Rex companion file, run this in Neovim.

```vim
:lua print(vim.fn.stdpath("data") .. "/lazy/rex-hop.nvim/rex.lua")
```

If you use vim-tmux-navigator, add `cond = function() return not vim.env.REX_BLOCK end`
to its spec to keep its mappings outside Rex. Give rex-hop exclusive use of
these four normal-mode keys inside Rex.

Remove conflicting Ctrl-h/j/k/l shortcuts in Rex settings and config, then
add this line to `~/.config/rex/init.lua`. Adjust the path for custom installations.

```lua
dofile(os.getenv("HOME") .. "/.local/share/nvim/lazy/rex-hop.nvim/rex.lua")
```

Run `rex config check && rex config reload` and restart Neovim.
Rex passes the keys through when the foreground process is named `nvim`.
Insert mode and other modes keep their usual Neovim bindings. In other
programs these keys replace shortcuts such as Ctrl-l to clear the screen.
Nested multiplexers and SSH aren't covered.

## Development

Run `mise install` to install the pinned development tools. With mise
activated, run `just` for the default checks. You can also run
`mise exec -- just` without shell activation. Install the Rex CLI separately.

- `just fmt` formats Lua with StyLua and checks syntax tree equivalence.
- `just lint` checks formatting, lints Lua with Selene, runs LuaLS diagnostics
  and checks the integration script with ShellCheck.
- `just check` runs linting and the headless Neovim tests.

GitHub Actions runs the same recipes on pushes and pull requests, followed
by the Rex integration test. Plugin users only need Neovim and Rex.

## Test

Run `just test` from the repository root. Headless Neovim exercises real
splits and keypresses with a recording CLI stub. Lua tests simulate Rex
callbacks and the installed Rex CLI checks the config.

Run `just integration` with Bash, jq, Neovim and Rex installed. It starts
a temporary Rex server and sends each of the four keys directly to a Neovim
terminal. It checks the focused pane ID after each move and stops the server
on exit. This bypasses GUI shortcuts, so check those separately.

For a live check of the app shortcuts, open two Rex panes side by side. In the left pane run
`nvim -O file1 file2`. From the first split, Ctrl-l should enter the second
split, then another Ctrl-l should enter the right Rex pane. Press Ctrl-h
twice to retrace the route. Repeat with stacked panes, `nvim -o file1 file2`,
Ctrl-j and Ctrl-k. At the outermost edge focus should stay put.
