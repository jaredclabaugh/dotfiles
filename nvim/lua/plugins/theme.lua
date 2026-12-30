-- Tokyo Night (night), matching the "TokyoNight Night" theme in
-- ~/.config/ghostty/config.
--
-- Transparency is the whole point. Ghostty runs a translucent background-opacity with
-- background-blur 40, and an opaque colorscheme would paint over the frosted
-- glass -- which is exactly the seam this config exists to remove.

-- Cleared, so the terminal background shows through.
local CLEAR = {
  "Normal", "NormalNC", "EndOfBuffer", "SignColumn", "FoldColumn",
  "MsgArea", "StatusLine", "StatusLineNC", "TabLine", "TabLineFill",
  "WinBar", "WinBarNC", "WinSeparator", "LineNr", "CursorLineNr",
}

-- Floats stay opaque on purpose. A transparent float over translucent glass shows the
-- buffer text AND the desktop through it, which is unreadable. A raised surface
-- reads as a deliberate layer instead.
local RAISED_GROUPS = {
  "NormalFloat", "FloatTitle", "Pmenu", "PmenuSel",
  "TelescopeNormal", "TelescopePromptNormal", "TelescopeResultsNormal",
  "TelescopePreviewNormal", "WhichKeyFloat",
}
local BORDERED_GROUPS = {
  "FloatBorder", "TelescopeBorder", "TelescopePromptBorder",
  "TelescopeResultsBorder", "TelescopePreviewBorder",
}

-- `c` is the plugin's own palette.
local function groups(g, c)
  for _, name in ipairs(CLEAR) do
    -- A group may be a link (a string): follow it so its colors are kept.
    local hl = g[name]
    while type(hl) == "string" do
      hl = g[hl]
    end
    g[name] = vim.tbl_extend("force", hl or {}, { bg = "NONE" })
  end
  for _, name in ipairs(RAISED_GROUPS) do
    g[name] = { bg = c.bg_float }
  end
  for _, name in ipairs(BORDERED_GROUPS) do
    g[name] = { bg = c.bg_float, fg = c.border_highlight }
  end
  g.PmenuSel = { bg = c.bg_highlight }
end

return {
  "folke/tokyonight.nvim",
  lazy = false,
  priority = 1000, -- must load before anything else sets a highlight
  config = function()
    require("tokyonight").setup({
      style = "night",
      transparent = true,
      -- Ghostty owns the 16-colour palette. If nvim pushed its own, a
      -- :terminal buffer would stop matching the shell outside nvim.
      terminal_colors = false,
      dim_inactive = false, -- dimming NormalNC re-introduces a seam
      styles = { comments = { italic = true }, keywords = {}, functions = {} },
      on_highlights = groups,
    })
    vim.cmd.colorscheme("tokyonight-night")
  end,
}
