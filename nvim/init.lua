-- Neovim entry point. See ../README.md for how this is linked into place.
--
-- Leader is set before lazy.nvim loads because plugin `keys` specs are
-- resolved at load time, and a leader set afterwards would not apply to them.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("config.options")

-- Optional overlay: machine-specific additions that live in another repo and
-- are linked to ~/.config/nvim-overlay. When present, its lua/overlay/init.lua
-- runs first and fills the slots in config/ext.lua, and its
-- lua/overlay/plugins/ specs are imported after this config's own. Without it,
-- nothing here changes.
local overlay = vim.fn.expand("~/.config/nvim-overlay")
local has_overlay = vim.uv.fs_stat(overlay .. "/lua/overlay") ~= nil
if has_overlay then
  -- Prepended for the require below. lazy resets the runtimepath during setup,
  -- so it is also listed in performance.rtp.paths to survive that.
  vim.opt.rtp:prepend(overlay)
  require("overlay")
end

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local out = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
  if vim.v.shell_error ~= 0 then
    error("lazy.nvim clone failed:\n" .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    { import = "plugins" },
    has_overlay and { import = "overlay.plugins" } or nil,
  },
  install = { colorscheme = { "github_dark_default" } },
  checker = { enabled = false },          -- no background update chatter
  change_detection = { notify = false },
  -- No plugin here is a luarocks package, and leaving this on makes
  -- :checkhealth report a permanent ERROR about a missing hererocks install.
  rocks = { enabled = false },
  performance = { rtp = { paths = has_overlay and { overlay } or {} } },
})

require("config.keymaps")
require("config.autocmds")
