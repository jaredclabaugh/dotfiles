-- Do not write to a REPL before it can receive.
--
-- A freshly spawned REPL's pty is still in canonical mode until the child
-- process (ipython, or any prompt_toolkit REPL) switches it to
-- raw mode and renders its prompt. Bytes written before that are swallowed:
-- they never reach the prompt buffer, so the send silently does nothing and
-- the REPL looks broken.
--
-- Measured against a prompt_toolkit REPL driven over a pty with the exact
-- bytes chansend puts on the wire: a send 0.3s after spawn is lost, a send at
-- 1.0s lands. A REPL that blocks on login at startup (browser SSO, say) widens
-- that window to seconds. That is why the *first* send of a session was the
-- one that appeared to do nothing.
--
-- iron ships a Windows-only version of this workaround in core.send, which
-- blindly re-sends a carriage return after 150ms. A fixed delay cannot cover
-- an SSO round trip, so this waits for the prompt itself.
--
-- The wait is blocking, on purpose. vim.wait still processes events, so the
-- terminal keeps drawing, and Ctrl-C interrupts it. Blocking also keeps the
-- cursor position and the visual marks valid, which a deferred send would not:
-- during a 30-second SSO the cursor could move and send_line would then ship
-- the wrong line.
local M = {}

-- What each REPL prints once it is actually accepting keystrokes. An overlay
-- adds its own REPLs' prompts through config.ext.
M.prompts = vim.tbl_extend("force", {
  python = "In %[%d+%]:", -- ipython
}, require("config.ext").repl_prompts)

local TIMEOUT_MS = 180000 -- long enough for a person to finish a browser login
local POLL_MS = 100
local SETTLE_MS = 300 -- 0.3s after spawn measured as lost, 1.0s as fine

local function prompt_visible(bufnr, ft)
  local pattern = M.prompts[ft]
  if not pattern then
    return true -- unknown REPL: do not gate it at all
  end
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false
  end
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  for i = #lines, math.max(1, #lines - 60), -1 do
    if lines[i]:match(pattern) then
      return true
    end
  end
  return false
end

--- Put the REPL back on screen if its window was closed.
---
--- Closing the REPL window does not kill the process: ll.repl_exists() only
--- checks nvim_buf_is_loaded, so the buffer stays loaded and iron happily
--- writes to a REPL with no window. The statement really does execute, the
--- output just goes somewhere invisible, which looks exactly like a send that
--- did nothing.
---
--- iron.repl_for() would reopen it, but it cannot be called unconditionally:
--- iron's default visibility is `toggle`, so calling it while the REPL *is*
--- visible hides it instead. Hence opening the window directly, and only when
--- there is not one already.
---
--- A REPL whose process has exited needs nothing here: close_window_on_exit
--- wipes the buffer, so repl_exists() goes false and a fresh one is created.
local function ensure_window(meta)
  local ll = require("iron.lowlevel")
  if vim.fn.bufwinid(meta.bufnr) ~= -1 then
    return
  end
  local currwin = vim.api.nvim_get_current_win()
  local winid = ll.new_window(meta.bufnr)
  if winid and winid ~= -1 and vim.api.nvim_win_is_valid(winid) then
    vim.api.nvim_win_set_buf(winid, meta.bufnr)
  end
  -- Sending should never steal focus from the buffer being written in.
  if vim.api.nvim_win_is_valid(currwin) then
    vim.api.nvim_set_current_win(currwin)
  end
end

--- Make sure the REPL for `ft` exists, is on screen, and is showing a prompt.
--- Creates it if absent. Returns once it is ready, or on timeout.
function M.ensure(ft)
  local iron = require("iron.core")
  local state = require("iron.state")
  local ll = require("iron.lowlevel")

  local meta = state.get_repl(ft)
  if not ll.repl_exists(meta) then
    meta = iron.repl_for(ft)
  else
    ensure_window(meta)
  end
  if not meta or not meta.bufnr then
    return -- nothing to gate on; let iron report it
  end
  if prompt_visible(meta.bufnr, ft) then
    return
  end

  vim.notify(("waiting for the %s REPL prompt"):format(ft))
  local ready = vim.wait(TIMEOUT_MS, function()
    return prompt_visible(meta.bufnr, ft)
  end, POLL_MS)

  if not ready then
    vim.notify(
      ("%s REPL showed no prompt after %ds, sending anyway"):format(ft, TIMEOUT_MS / 1000),
      vim.log.levels.WARN
    )
    return
  end
  vim.wait(SETTLE_MS)
end

--- Wrap a send so it waits for the prompt first.
---@param fn function
---@return function
function M.gated(fn)
  return function()
    M.ensure(vim.bo.filetype)
    fn()
  end
end

return M
