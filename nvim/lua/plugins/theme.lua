-- GitHub Dark Default, matching ~/.config/ghostty/config exactly. Both are
-- generated from the same GitHub Primer palette, so this is a true match
-- rather than an approximation.
--
-- Transparency is the whole point. Ghostty runs a translucent background-opacity with
-- background-blur 40, and an opaque colorscheme would paint over the frosted
-- glass -- which is exactly the seam this config exists to remove.

-- Primer ramp, for the surfaces deliberately left opaque.
local RAISED = "#161b22" -- canvas.overlay
local BORDER = "#30363d" -- border.default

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

local function groups()
  local g = {}
  for _, name in ipairs(CLEAR) do
    g[name] = { bg = "NONE" }
  end
  for _, name in ipairs(RAISED_GROUPS) do
    g[name] = { bg = RAISED }
  end
  for _, name in ipairs(BORDERED_GROUPS) do
    g[name] = { bg = RAISED, fg = BORDER }
  end
  g.PmenuSel = { bg = BORDER }
  return g
end

return {
  "projekt0n/github-nvim-theme",
  name = "github-theme",
  lazy = false,
  priority = 1000, -- must load before anything else sets a highlight
  config = function()
    require("github-theme").setup({
      options = {
        transparent = true,
        -- Ghostty owns the 16-colour palette. If nvim pushed its own, a
        -- :terminal buffer would stop matching the shell outside nvim.
        terminal_colors = false,
        dim_inactive = false, -- dimming NormalNC re-introduces a seam
        styles = { comments = "italic", keywords = "NONE", functions = "NONE" },
      },
      groups = { all = groups() },
    })
    vim.cmd.colorscheme("github_dark_default")
  end,
}
