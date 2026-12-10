# packview.nvim

[![Neovim](https://img.shields.io/badge/Neovim-0.12%2B-57A143?logo=neovim&logoColor=white)](https://neovim.io)
[![Lua](https://img.shields.io/badge/Lua-pure-2C2D72?logo=lua&logoColor=white)](./lua)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](./LICENSE)

![packview](./doc/screenshot.png)

A floating window for the plugins [`vim.pack`](https://neovim.io/doc/user/pack.html#vim.pack) installed.

It reads plugin state with `vim.pack.get()` and applies changes with `vim.pack.update()` and `vim.pack.del()`. It never clones a repository, checks out a commit, or writes the lockfile itself.

It does not depend on a particular Neovim configuration. Any setup that installs plugins with `vim.pack` on Neovim 0.12 or newer can use it. A loader can optionally say why each plugin was loaded.

## ✨ Install

`vim.pack`:

```lua
vim.pack.add({ "https://github.com/a1401358759/packview.nvim" })
```

[lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ "a1401358759/packview.nvim", cmd = { "PackView", "PackViewUpdate" } }
```

`git` must be on `PATH`. The plugins it lists are the ones `vim.pack` manages, from `nvim-pack-lock.json` and the current session.

## 📘 Commands

| Command | What it does |
|---|---|
| `:PackView` | Open the list and check for updates |
| `:PackViewUpdate` | Update every installed plugin with `vim.pack.update(nil, { force = true })` |

`:PackViewUpdate` does not open the window. Inside the window, `U` only updates plugins that are behind.

## ⌨️ Keys

These are set when the plugin loads:

| Key | Action |
|---|---|
| `<leader>ps` | `:PackView` |
| `<leader>pU` | `:PackViewUpdate` |

These work only while the window is open:

| Key | Action |
|---|---|
| `<Space>` | Mark or unmark the row under the cursor |
| `u` | Update the marked rows, or the row under the cursor |
| `U` | Update every row that has new commits |
| `r` | Fetch and check again |
| `x` | Delete the marked rows, or the row under the cursor, after confirmation |
| `X` | Delete every plugin this session did not add, after confirmation |
| `<CR>` | Open the repository, or the compare page when it is behind |
| `q`, `<Esc>` | Close |

`u` and `U` call `vim.pack.update(names, { force = true })`. `x` and `X` call `vim.pack.del()`. `X` also deletes the old directory left behind when a plugin is renamed, which the list does not show.

## ➕ Installing

`require("packview").install(specs)` installs plugins that are not on disk yet. It opens this window and clones one repository at a time, so each row goes from `queued` to `installing` to `installed`. `specs` is the list `vim.pack.add()` accepts. `opts.load` receives each plugin as it is added. `opts.on_done` runs after the last one, including when a clone fails. The window stays open.

## 🖼️ The window

The header is the plugin name and version, centered, with the repository address under it. The buttons sit on the next row, aligned to the left. There is one blank row between the buttons and the counts.

The count line is `Total: N plugins`, plus one of:

| Text | When |
|---|---|
| `Checking: N` | Still fetching. `N` is how many are left |
| `Updating: N` | `N` plugins are being updated |
| `Queued: N` | Waiting for the current batch |
| `Updates: N` | `N` plugins have commits that are not checked out |

Plugins are grouped. A group is hidden when it is empty, and the list does not end with a blank row.

| Group | What is in it |
|---|---|
| Updating | The batch running now |
| Queued | Selected, not started yet |
| Updates | Behind the branch, tag, or commit `vim.pack` would check out |
| Failed | The last update did not reach the expected commit |
| Updated | Reached that commit, until the next check |
| Loaded | Added to this session, or reported loaded by the provider |
| Not loaded | Installed, but not added to this session |

A row shows a dot, the plugin name, an optional load reason, and a badge such as `updates available`. Under a plugin that is behind, up to four commit subjects are listed. The window has no line numbers.

`u` and `U` update five plugins at a time, because `vim.pack.update()` runs that batch in parallel and the window redraws between batches. A check fetches up to sixteen repositories at once. Plugins that track a branch are fetched without tags. A version range still fetches tags, because the target is the newest matching tag.

## 🔌 Load reasons

`vim.pack` only knows whether it added a plugin. The dot uses that. The word after the name, such as `start` or `event`, comes from an optional provider:

```lua
require("packview").setup({
  provider = function()
    return {
      { name = "snacks.nvim", loaded = true, why = "start" },
    }
  end,
})
```

Each row is `{ name, loaded, why }`. `name` is the directory name `vim.pack` uses, not a short alias. Rows for plugins that are not installed are ignored. Without a provider the reasons are blank and everything else still works.

`setup` also accepts `width` and `height`, as a fraction of the editor, and `border`. The defaults are `0.8`, `0.8`, and `"rounded"`.

## 📂 Layout

```
lua/packview/init.lua      setup() and open()
lua/packview/state.lua     read vim.pack.get() and the provider
lua/packview/git.lua       fetch and compare, read only
lua/packview/view.lua      the floating window
lua/packview/actions.lua   update and delete through vim.pack
lua/packview/keys.lua      keys inside the window
lua/packview/version.lua   the version shown in the header
plugin/packview.lua        :PackView and :PackViewUpdate
```
