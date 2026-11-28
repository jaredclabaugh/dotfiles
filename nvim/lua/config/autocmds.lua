local aug = vim.api.nvim_create_augroup("UserConfig", { clear = true })

-- Ghostty draws a non-blinking block cursor. Neovim hands the terminal back
-- holding whatever the last mode set, so without this the shell inherits a bar
-- cursor after :q -- the one cursor seam that actually shows.
vim.api.nvim_create_autocmd("VimLeave", {
  group = aug,
  callback = function()
    vim.opt.guicursor = "a:block-blinkon0"
  end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
  group = aug,
  callback = function()
    vim.hl.on_yank({ higroup = "IncSearch", timeout = 120 })
  end,
})

-- 2-space languages. 4 is the global default, for SQL and Python.
vim.api.nvim_create_autocmd("FileType", {
  group = aug,
  pattern = { "lua", "yaml", "json", "jsonc", "markdown" },
  callback = function()
    vim.bo.shiftwidth = 2
    vim.bo.tabstop = 2
    vim.bo.softtabstop = 2
  end,
})

-- A terminal buffer has no use for line numbers, and the REPL split is a
-- terminal buffer.
vim.api.nvim_create_autocmd("TermOpen", {
  group = aug,
  callback = function()
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
    vim.opt_local.signcolumn = "no"
  end,
})
