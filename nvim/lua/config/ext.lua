-- Slots an optional overlay fills (see init.lua). Each is empty by default, so
-- this config runs as-is without one.
--
-- The overlay's lua/overlay/init.lua runs before any plugin loads, so writing
-- into these tables there is enough; the plugin specs read them when they load.
return {
  -- ft -> iron REPL definition, merged over the built-in python one.
  repl_definitions = {},
  -- ft -> pattern for the REPL's prompt, merged into config.repl_gate.
  repl_prompts = {},
  -- Interpreter prefix to use when no virtualenv or conda env is active.
  python_fallback_prefix = nil,
  -- Extra conform formatters_by_ft and formatter overrides.
  formatters_by_ft = {},
  formatters = {},
  -- Extra nvim-lint linters_by_ft, and functions(lint) run after setup.
  linters_by_ft = {},
  on_lint_setup = {},
  -- Functions(cmp) run before cmp.setup, e.g. to register a source, and cmp
  -- sources placed ahead of buffer words in SQL buffers.
  on_cmp_setup = {},
  sql_cmp_sources = {},
}
