-- Lualine theme to go with the phosphor colorscheme: no section
-- backgrounds, just the mode name tinted per mode, like the bar.
local p = require("phosphor.palette")

local function mode(color)
  return {
    a = { fg = color, gui = "bold" },
    b = { fg = p.fg },
    c = { fg = p.fg_dim },
  }
end

return {
  normal = mode(p.accent),
  insert = mode(p.blue),
  visual = mode(p.magenta),
  replace = mode(p.red),
  command = mode(p.yellow),
  terminal = mode(p.cyan),
  inactive = {
    a = { fg = p.overlay },
    b = { fg = p.overlay },
    c = { fg = p.overlay },
  },
}
