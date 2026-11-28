-- iron.nvim: a persistent REPL in a split, fed from the buffer by keymap.
--
-- Built in: ipython for Python. An overlay adds REPLs for other filetypes
-- through config.ext.repl_definitions (and their prompts through
-- config.ext.repl_prompts), and extra keys through its own iron.nvim spec,
-- which lazy merges with this one.

return {
  "Vigemus/iron.nvim",
  keys = {
    { "<leader>ss", desc = "Send statement" },
    { "<leader>sr", desc = "Open REPL" },
    { "<leader>sj", desc = "Jump into the REPL" },
    { "<leader>sl", desc = "Send line" },
    { "<leader>sp", desc = "Send paragraph" },
    { "<leader>sf", desc = "Send file" },
    { "<leader>sc", mode = "v", desc = "Send selection" },
  },
  config = function()
    local iron = require("iron.core")
    local view = require("iron.view")
    local common = require("iron.fts.common")
    local py = require("config.python")
    local gate = require("config.repl_gate")
    local ext = require("config.ext")

    local function configure()
      iron.setup({
        config = {
          scratch_repl = true,
          repl_definition = vim.tbl_extend("force", {
            python = {
              command = py.ipython_cmd(),
              -- Bracketed paste, not just --no-autoindent. Without it ipython
              -- re-indents a pasted block, and every function or for-loop you
              -- send comes back as IndentationError.
              format = common.bracketed_paste_python,
            },
          }, ext.repl_definitions),
          -- A real split, NOT view.bottom(). view.bottom() builds a
          -- floating window (view.offset -> nvim_open_win(buf, false, cfg)),
          -- and floats are outside the <C-w> directional order, so <C-w>j
          -- cannot reach the REPL and clicking is the only way in. The `false`
          -- there also means the float never takes focus when it opens.
          -- view.split.botright runs `botright 15 split`, which joins the
          -- window layout properly and resizes rather than overlaying.
          -- A proportion, not a fixed line count: ghostty/config opens at
          -- window-height = 25, where a fixed 15 would leave about 9 lines for
          -- the query you are writing. 0.35 gives the REPL a third of whatever
          -- the window actually is, so it stays sane at 25 lines and still
          -- shows a useful result set when the window is maximised.
          repl_open_cmd = view.split.botright(0.35),
        },
        -- Only the keys that act on an already-running REPL are left to
        -- iron. Every *send* is mapped below through config.repl_gate, because
        -- iron writes immediately and a REPL that has not rendered its prompt
        -- yet silently swallows the bytes.
        keymaps = {
          interrupt = "<leader>si",
          exit = "<leader>sq",
          clear = "<leader>sx",
        },
        ignore_blank_lines = true,
      })
    end

    configure()

    -- Send the ;-terminated statement under the cursor.
    --
    -- The highest-value mapping for SQL. Statements are ;-terminated and
    -- routinely span 40 lines of CTEs, so send_line ships a fragment, and
    -- send_paragraph breaks at the first blank line inside a CTE chain. Walking
    -- out to the enclosing ; boundaries sends exactly one statement.
    --
    -- A ; scan beats treesitter here: nvim's SQL parser is weak on
    -- dialect-specific syntax, and ; is the delimiter SQL REPLs themselves use.
    local function send_statement()
      local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
      if #lines == 0 then
        return
      end
      local cursor = vim.api.nvim_win_get_cursor(0)[1]
      local first, last = cursor, cursor

      while first > 1 and not lines[first - 1]:match(";%s*$") do
        first = first - 1
      end
      while last < #lines and not lines[last]:match(";%s*$") do
        last = last + 1
      end

      -- Skip blank lines the backward scan walked over.
      while first < last and lines[first]:match("^%s*$") do
        first = first + 1
      end

      iron.send(vim.bo.filetype, vim.list_slice(lines, first, last))
    end

    local map = vim.keymap.set

    -- Every send goes through the gate. See config/repl_gate.lua for why the
    -- wait is blocking rather than deferred.
    map("n", "<leader>ss", gate.gated(send_statement), { desc = "Send statement" })
    map("n", "<leader>sl", gate.gated(iron.send_line), { desc = "Send line" })
    map("n", "<leader>sp", gate.gated(iron.send_paragraph), { desc = "Send paragraph" })
    map("n", "<leader>sf", gate.gated(function() iron.send_file() end), { desc = "Send file" })
    map("v", "<leader>sc", gate.gated(iron.visual_send), { desc = "Send selection" })
    map("n", "<leader>sr", function() iron.repl_for(vim.bo.filetype) end,
      { desc = "Open REPL for this filetype" })

    -- Jump into the REPL ready to type. A terminal buffer only forwards keys
    -- to the process in terminal mode, so landing there in normal mode looks
    -- like a REPL that ignores input. Get out again with <Esc><Esc>, then the
    -- usual <C-w>k or <C-k>.
    map("n", "<leader>sj", function()
      iron.focus_on(vim.bo.filetype)
      vim.cmd("startinsert")
    end, { desc = "Jump into the REPL (terminal mode)" })
  end,
}
