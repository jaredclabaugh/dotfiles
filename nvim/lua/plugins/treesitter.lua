return {
  "nvim-treesitter/nvim-treesitter",
  -- Pinned to master: the `main` branch rewrite has a different setup API, and
  -- master is the version this config is written against.
  branch = "master",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    require("nvim-treesitter.configs").setup({
      ensure_installed = {
        "sql", "python", "lua", "rust", "yaml", "json", "toml",
        "markdown", "markdown_inline", "bash", "diff",
        "vim", "vimdoc", "query",
      },
      highlight = { enable = true },
      -- Treesitter's SQL indent is worse than no indent on CTE-heavy queries,
      -- so SQL keeps Vim's own indenting.
      indent = { enable = true, disable = { "sql" } },
    })
  end,
}
