-- Which Python this machine should use.
--
-- Both the iron REPL and basedpyright read this, so they cannot disagree about
-- which interpreter is in play -- a mismatch shows up as "works in the REPL,
-- red squiggles in the buffer" and is miserable to track down.
--
-- Order:
--   1. an activated virtualenv ($VIRTUAL_ENV), always a deliberate choice
--   2. an activated conda env other than the auto-activated `base`
--   3. a project .venv above the current directory (what `uv` creates)
--   4. ext.python_fallback_prefix, if an overlay set one
--   5. whatever python3 is on PATH
--
-- Resolution is eager, at startup. Switching envs needs an nvim restart.
local ext = require("config.ext")

local M = {}

local function usable(prefix)
  return prefix and vim.fn.executable(prefix .. "/bin/python") == 1
end

--- The chosen env prefix, or nil to mean "python3 on PATH".
function M.prefix()
  local venv = os.getenv("VIRTUAL_ENV")
  if usable(venv) then
    return venv
  end

  -- conda's shell init activates `base` in every interactive shell, so base is
  -- treated as no selection rather than a choice.
  local conda = os.getenv("CONDA_PREFIX")
  local name = os.getenv("CONDA_DEFAULT_ENV")
  if usable(conda) and name and name ~= "base" then
    return conda
  end

  local project = vim.fs.find(".venv", { upward = true, type = "directory" })[1]
  if usable(project) then
    return project
  end

  if usable(ext.python_fallback_prefix) then
    return ext.python_fallback_prefix
  end
  return nil
end

function M.python()
  local prefix = M.prefix()
  return prefix and (prefix .. "/bin/python") or vim.fn.exepath("python3")
end

--- The ipython command, as an argv list, from the same interpreter M.python()
--- chose.
---
--- Never falls back to another env's ipython: running code in a different
--- interpreter than the one reporting your errors is the exact disagreement
--- this module exists to prevent. If the chosen env has no ipython,
--- `python -m IPython` fails in the REPL split with a plain
--- ModuleNotFoundError, which tells you to install it there.
function M.ipython_cmd()
  local prefix = M.prefix()
  if prefix and vim.fn.executable(prefix .. "/bin/ipython") == 1 then
    return { prefix .. "/bin/ipython", "--no-autoindent" }
  end
  return { M.python(), "-m", "IPython", "--no-autoindent" }
end

return M
