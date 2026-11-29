return {
  {
    "stevearc/conform.nvim",
    cmd = "ConformInfo",
    keys = {
      {
        "<leader>cf",
        function() require("conform").format({ async = true, lsp_format = "fallback" }) end,
        mode = { "n", "v" },
        desc = "Format buffer",
      },
    },
    opts = function()
      local ext = require("config.ext")
      return {
        -- No format_on_save, deliberately. Saving a file you only opened to
        -- read would otherwise hand you a diff that is not yours.
        formatters_by_ft = vim.tbl_extend("force", {
          python = { "ruff_organize_imports", "ruff_format" },
          lua = { "stylua" },
          rust = { "rustfmt" },
        }, ext.formatters_by_ft),
        formatters = ext.formatters,
      }
    end,
  },

  {
    "mfussenegger/nvim-lint",
    keys = {
      {
        "<leader>cl",
        function() require("lint").try_lint() end,
        desc = "Lint buffer",
      },
    },
    config = function()
      local lint = require("lint")
      local ext = require("config.ext")

      -- On demand only, never on BufWritePost, so a slow linter never runs on
      -- every write.
      lint.linters_by_ft = vim.tbl_extend("force", {
        python = { "ruff" },
      }, ext.linters_by_ft)

      for _, fn in ipairs(ext.on_lint_setup) do
        fn(lint)
      end
    end,
  },
}
