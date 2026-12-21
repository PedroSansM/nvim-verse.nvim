<p align="center">
	This plugin is not supported by Epic Games
</p>

## Showcase
<img width="604" height="881" alt="image" src="https://github.com/user-attachments/assets/016f190f-a3e5-45a4-b2c2-de5216d9abb8" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/0aac8959-130d-42f9-b83a-bf61953accdf" />


## Features
- LSP (and text based) autocompletion.
- Diagnostic messages.
- Go to definition.
- Syntax highlighting with Tree-sitter.
- Attach the Verse debugger to a UEFN play session on Windows (opt-in).

## Dependencies
- Lsp-zero (https://github.com/VonHeikemen/lsp-zero.nvim) (autocompletion).
- Trouble (https://github.com/folke/trouble.nvim) (visualization of diagnostic messages).

## Installation
With lazy.nvim (remove dependencies if already added elsewhere):

```
{
    {
        'PedroSansM/nvim-verse.nvim',
        dependencies = {
            {'VonHeikemen/lsp-zero.nvim', branch = 'v3.x'},
            {'neovim/nvim-lspconfig'},
            {'hrsh7th/cmp-nvim-lsp'},
            {'hrsh7th/nvim-cmp'},
            {'L3MON4D3/LuaSnip'},
            {'hrsh7th/cmp-buffer'},
            {'vim-denops/denops.vim'},
            {
               'folke/trouble.nvim',
                cmd = 'Trouble',
                keys = {
                    {
                      "<leader>xx",
                      "<cmd>Trouble diagnostics toggle<cr>",
                      desc = "Diagnostics (Trouble)",
                    },
                    {
                      "<leader>xX",
                      "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
                      desc = "Buffer Diagnostics (Trouble)",
                    },
                    {
                      "<leader>cs",
                      "<cmd>Trouble symbols toggle focus=false<cr>",
                      desc = "Symbols (Trouble)",
                    },
                    {
                      "<leader>cl",
                      "<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
                      desc = "LSP Definitions / references / ... (Trouble)",
                    },
                    {
                      "<leader>xL",
                      "<cmd>Trouble loclist toggle<cr>",
                      desc = "Location List (Trouble)",
                    },
                    {
                      "<leader>xQ",
                      "<cmd>Trouble qflist toggle<cr>",
                      desc = "Quickfix List (Trouble)",
                    },
                }
            }
        },
        config = function()
            require('nvim_verse').setup({
                lspPath = 'full/path/to/epics/verse/lsp/executable', -- e.g. 'C:/Users/username/.vscode/extensions/epicgames.verse-<version>/bin/Win64/verse-lsp'
                verseProjectPath = 'full/path/to/saved/verseproject', -- e.g. 'C:/Users/username/AppData/Local/UnrealEditorFortnite/Saved/VerseProject'
            })
        end
    }
}
```

Lsp-zero setup example (doesn't show mappings setup):

```
local cmp = require('cmp')
local cmp_action = require('lsp-zero').cmp_action()

cmp.setup({
	sources = {
		{name = 'nvim_lsp'},
		{name = 'buffer'} -- Text based autocompletion is strongly recommended
	},
	preselect = 'item',
	completion = {
		completeopt = 'menu,menuone,noinsert'
	},
	mapping = cmp.mapping.preset.insert({
		['<TAB>'] = cmp.mapping.confirm({select = false}),
  })
})
```

## Debugging Verse in UEFN

The optional debugger attaches to the server of a running UEFN play session. Run Neovim and UEFN on the same Windows machine. You can keep using the LSP without enabling the debugger.

### Setup

The debugger can attach only when **the new Verse VM is enabled** and **a UEFN client session is running**. Before launching a session in UEFN, open **Launch Options** from the three-dot menu next to **Launch Session** and enable **Use Verse VM**.

1. Install [Node.js](https://nodejs.org/) and check that `:echo executable('node')` returns `1` in Neovim.
2. Add [nvim-dap](https://github.com/mfussenegger/nvim-dap) to the `dependencies` list in the lazy.nvim example above.

   ```lua
   {'mfussenegger/nvim-dap'},
   ```

3. Add the following block alongside `lspPath` and `verseProjectPath` in your existing `require('nvim_verse').setup({ ... })` call. Replace the example path with your Epic Verse extension folder.

   ```lua
   debugger = {
       enabled = true,
       extensionPath = 'C:/Users/username/.vscode/extensions/epicgames.verse-<version>',
   },
   ```

   You can also use the `extension` folder inside an extracted Epic Verse VSIX. Keep the full extension together. The plugin runs `out/debugger/main.js` from that folder with Node.js over stdio.

### Attach and hit a breakpoint

1. Open a saved `.verse` file from your project. Move to an executable line and run `:DapToggleBreakpoint` to set a breakpoint. Run it again to remove the breakpoint.
2. In UEFN, choose **Launch Session**. When the play session is ready, run `:VerseDebugAttach` in Neovim. The adapter connects through UEFN's relay on port `1963`.
3. Trigger the code in the game. Once paused, use the commands below to inspect or step through it.
4. Run `:VerseDebugDetach` to disconnect the Verse debugger. Your breakpoints stay in Neovim for the next attach.

| While paused | Neovim command |
| --- | --- |
| Resume execution | `:DapContinue` |
| Step over the current line | `:DapStepOver` |
| Step into a call | `:DapStepInto` |
| Step out of the current function | `:DapStepOut` |
| Inspect variables | `:lua local w = require('dap.ui.widgets') w.centered_float(w.scopes)` |
| Inspect the call stack | `:lua local w = require('dap.ui.widgets') w.centered_float(w.frames)` |

The plugin adds no default key mappings. For example, to bind the breakpoint command, add `vim.keymap.set('n', '<leader>b', '<cmd>DapToggleBreakpoint<CR>')` to your Neovim config.

With no debug session active, `:DapContinue` from a Verse buffer also starts **Attach to UEFN**. Select it if nvim-dap offers multiple configurations.

If the adapter fails to start after a UEFN update, check that `extensionPath` still contains `out/debugger/main.js`. If the adapter starts but cannot connect, wait for the UEFN play session to be ready and retry `:VerseDebugAttach`. Use `:DapShowLog` to inspect the debug log.

## Tree-sitter
<p align="center">
	MADE WITH AI!
</p>
