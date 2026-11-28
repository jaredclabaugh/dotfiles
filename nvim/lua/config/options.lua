local o = vim.opt

o.number = true
o.relativenumber = true   -- both, matching home/vimrc

o.termguicolors = true    -- 24-bit colour; the Ghostty palette match needs it

-- 4 spaces is the default because SQL and Python both want it. The 2-space
-- languages are set per filetype in autocmds.lua.
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = 4
o.smartindent = true

o.ignorecase = true
o.smartcase = true
o.hlsearch = false
o.incsearch = true

o.signcolumn = "yes"      -- always reserved, so gitsigns never shifts the text
o.cursorline = true
-- Highlight only the line number, not the whole row. A full-width cursorline
-- over 0.88-opacity glass washes out the text on the line you are reading,
-- which is the one line that has to stay legible.
o.cursorlineopt = "number"
o.scrolloff = 8
o.wrap = false

o.splitright = true
o.splitbelow = true       -- new splits go where the REPL does

o.undofile = true         -- persistent undo across sessions
o.swapfile = false
o.backup = false

o.clipboard = "unnamedplus"   -- system clipboard; Linux needs wl-clipboard or xclip

o.updatetime = 250        -- gitsigns blame and CursorHold responsiveness
o.timeoutlen = 400        -- how long which-key waits before popping up

o.completeopt = { "menu", "menuone", "noselect" }
o.mouse = "a"
o.laststatus = 3          -- one global statusline, not one per split

-- Remote-plugin providers, all unused: every plugin here is pure Lua. Turning
-- them off removes six permanent :checkhealth warnings, so the next real
-- warning is visible instead of buried, and skips the interpreter probes at
-- startup. Re-enable one only if a plugin actually needs it.
vim.g.loaded_python3_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_node_provider = 0
