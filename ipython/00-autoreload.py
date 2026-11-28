"""Re-import edited modules on every cell.

Linked to ~/.ipython/profile_default/startup/00-autoreload.py, so it applies to
every ipython session, not only the one inside Neovim.

Without this, editing a function in nvim and re-sending it leaves the old
definition bound in the running interpreter, and you debug stale code. With it,
you can edit a helper module and call it again without rebuilding session
state.
"""

ip = get_ipython()  # noqa: F821  (injected by ipython at startup)
if ip is not None:
    ip.run_line_magic("load_ext", "autoreload")
    ip.run_line_magic("autoreload", "2")
