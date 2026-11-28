return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  event = "VeryLazy",
  opts = function()
    -- Blank the section backgrounds so the statusline stays as transparent as
    -- the buffer above it. Guarded: if the theme module is not shipped under
    -- this name, fall back to lualine's own derivation from the colorscheme.
    local ok, theme = pcall(require, "lualine.themes.github_dark_default")
    if ok then
      for _, mode in pairs(theme) do
        if type(mode) == "table" then
          for _, section in pairs(mode) do
            if type(section) == "table" then
              section.bg = "NONE"
            end
          end
        end
      end
    end

    return {
      options = {
        theme = ok and theme or "auto",
        component_separators = "",
        section_separators = "",
        globalstatus = true,
      },
      sections = {
        lualine_a = { "mode" },
        lualine_b = { "branch", "diff", "diagnostics" },
        lualine_c = { { "filename", path = 1 } },
        lualine_x = { "filetype" },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
    }
  end,
}
