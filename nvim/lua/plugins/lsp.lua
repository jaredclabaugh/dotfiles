-- Neovim 0.12 configures LSP natively, through vim.lsp.config() and
-- vim.lsp.enable(). nvim-lspconfig is on the runtimepath only to supply the
-- per-server config data those functions read off it; this file never calls
-- require("lspconfig"), and there is no mason-lspconfig bridge because on 0.12
-- it would only re-implement vim.lsp.enable.

return {
  {
    "mason-org/mason.nvim",
    -- Not lazy: mason prepends its bin directory to PATH during setup, and the
    -- servers below are found on PATH. Lazy-loading it would enable servers
    -- that are not yet reachable.
    lazy = false,
    priority = 900,
    opts = { ui = { border = "rounded" } },
  },

  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "mason-org/mason.nvim" },
    config = function()
      local py = require("config.python")

      vim.diagnostic.config({
        virtual_text = { prefix = "●", spacing = 2 },
        severity_sort = true,
        float = { border = "rounded", source = true },
        signs = true,
      })

      -- Let nvim-cmp advertise the completion capabilities it supports.
      local ok, cmp_lsp = pcall(require, "cmp_nvim_lsp")
      if ok then
        vim.lsp.config("*", { capabilities = cmp_lsp.default_capabilities() })
      end

      -- A lone .py outside any project matches none of lspconfig's root
      -- markers, so basedpyright would simply not attach -- which reads as
      -- "completion is broken" rather than "there is no project here". Any
      -- repo qualifies via .git, so this only covers scratch files.
      local function python_root(bufnr, on_dir)
        local markers = {
          "pyrightconfig.json", "pyproject.toml", "setup.py",
          "setup.cfg", "requirements.txt", "Pipfile", ".git",
        }
        local name = vim.api.nvim_buf_get_name(bufnr)
        on_dir(
          vim.fs.root(bufnr, markers)
            or (name ~= "" and vim.fs.dirname(name))
            or vim.uv.cwd()
        )
      end

      vim.lsp.config("basedpyright", {
        root_dir = python_root,
        settings = {
          python = { pythonPath = py.python() },
          basedpyright = {
            analysis = {
              -- "standard", not "all". "all" flags every untyped pandas call in
              -- an analysis script, which trains you to ignore the gutter and
              -- defeats the point of having diagnostics.
              typeCheckingMode = "standard",
              diagnosticMode = "openFilesOnly",
              autoSearchPaths = true,
              useLibraryCodeForTypes = true,
            },
          },
        },
      })

      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            workspace = { checkThirdParty = false },
            diagnostics = { globals = { "vim" } },
            telemetry = { enable = false },
          },
        },
      })

      -- No SQL language server: sqls is effectively unmaintained. SQL gets
      -- treesitter for syntax, plus whatever linter and REPL an overlay adds.
      -- rust-analyzer comes from rustup (`-c rust-analyzer`), not mason, so it
      -- always matches the project's toolchain. Machines without Rust simply
      -- have no binary and the server never starts. Clippy is the on-save check.
      vim.lsp.config("rust_analyzer", {
        settings = { ["rust-analyzer"] = { check = { command = "clippy" } } },
      })

      vim.lsp.enable({ "basedpyright", "ruff", "lua_ls", "yamlls", "jsonls", "rust_analyzer" })

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local function map(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
          end
          map("gd", vim.lsp.buf.definition, "Go to definition")
          map("gr", vim.lsp.buf.references, "References")
          map("gI", vim.lsp.buf.implementation, "Implementation")
          map("K", vim.lsp.buf.hover, "Hover")
          map("<leader>cr", vim.lsp.buf.rename, "Rename")
          map("<leader>ca", vim.lsp.buf.code_action, "Code action")
          map("<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
          map("]d", function() vim.diagnostic.jump({ count = 1 }) end, "Next diagnostic")
          map("[d", function() vim.diagnostic.jump({ count = -1 }) end, "Previous diagnostic")
        end,
      })
    end,
  },

  {
    "hrsh7th/nvim-cmp",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
      { "L3MON4D3/LuaSnip", build = "make install_jsregexp" },
      "saadparwaiz1/cmp_luasnip",
    },
    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")
      local ext = require("config.ext")

      for _, fn in ipairs(ext.on_cmp_setup) do
        fn(cmp)
      end

      cmp.setup({
        snippet = {
          expand = function(args) luasnip.lsp_expand(args.body) end,
        },
        window = {
          completion = cmp.config.window.bordered(),
          documentation = cmp.config.window.bordered(),
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-n>"] = cmp.mapping.select_next_item(),
          ["<C-p>"] = cmp.mapping.select_prev_item(),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"] = cmp.mapping.abort(),
          ["<CR>"] = cmp.mapping.confirm({ select = false }),
          ["<C-f>"] = cmp.mapping.scroll_docs(4),
          ["<C-b>"] = cmp.mapping.scroll_docs(-4),
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp" },
          { name = "luasnip" },
          { name = "path" },
          { name = "buffer", keyword_length = 3 },
        }),
      })

      -- SQL buffers: any overlay sources (e.g. schema completion) ahead of
      -- buffer words.
      local sql_sources = vim.list_extend({}, ext.sql_cmp_sources)
      vim.list_extend(sql_sources, {
        { name = "buffer", keyword_length = 3 },
        { name = "path" },
      })
      cmp.setup.filetype("sql", { sources = cmp.config.sources(sql_sources) })
    end,
  },
}
