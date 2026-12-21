# ── fastfetch ─────────────────────────────────────────────────
# Keys are Nerd Font glyphs, so this follows $mono_font: on a machine
# without the patched font they degrade to boxes, which is the same
# trade the bar makes.
mkdir -p ~/.config/fastfetch
render fastfetch \
  accent="$(ansi "$accent")" \
  accent_dim="$(ansi "$accent_dim")" \
  fg="$(ansi "$fg")" \
  fg_faint="$(ansi "$fg_faint")" \
  overlay="$(ansi "$overlay")" |
  write ~/.config/fastfetch/config.jsonc
