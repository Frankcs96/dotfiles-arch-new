-- Phosphor for Neovim, to match the desktop. Colours come from
-- phosphor.palette, which ~/.config/theme/apply.sh generates from
-- phosphor.conf; this file only maps palette roles onto highlight groups.
-- Set vim.g.phosphor_transparent = true to let the terminal show through.
local M = {}

local function rgb(hex)
  return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
end

-- `amount` of colour a laid over colour b (1 = all a, 0 = all b)
local function blend(a, b, amount)
  local ar, ag, ab = rgb(a)
  local br, bgr, bb = rgb(b)
  local function mix(x, y)
    return math.floor(x * amount + y * (1 - amount) + 0.5)
  end
  return string.format("#%02x%02x%02x", mix(ar, br), mix(ag, bgr), mix(ab, bb))
end

function M.load()
  package.loaded["phosphor.palette"] = nil -- re-read after apply.sh regenerates it
  local pal = require("phosphor.palette")
  -- The desktop is green + neutrals: the bar, prompt and window borders never
  -- use blue, cyan or magenta (those only live in the terminal's ANSI slots).
  -- So nvim folds the three roles back into that look; the raw palette still
  -- feeds the terminal colours at the bottom.
  local p = setmetatable({
    blue = pal.ansi[15], -- bright neutral: functions, directories
    cyan = blend(pal.cyan, pal.accent, 0.65), -- teal, the wallpaper's mist: types, builtins
    magenta = pal.ansi[10], -- pale "hot" phosphor green: constants, numbers
  }, { __index = pal })

  vim.cmd("highlight clear")
  if vim.fn.exists("syntax_on") == 1 then
    vim.cmd("syntax reset")
  end
  vim.o.background = "dark"
  vim.g.colors_name = "phosphor"

  local bg = vim.g.phosphor_transparent and "NONE" or p.bg

  -- tones derived from the palette, so they follow it when it changes
  local comment = blend(p.fg_dim, p.bg, 0.8)
  local selection = blend(p.accent, p.bg, 0.18)
  local search = blend(p.yellow, p.bg, 0.25)
  local orange = blend(p.red, p.yellow, 0.5)
  local member = blend(p.fg, p.cyan, 0.75)
  local inlay = blend(p.fg_dim, p.bg, 0.55)
  -- floats sit a step above the editor; bg_alt is darker than bg and made them look like holes
  local float = p.surface
  local float_well = p.surface2
  local float_sel = blend(p.accent, float, 0.15)
  local border = p.accent_dim
  local module = blend(p.cyan, p.fg, 0.5)
  local builtin_var = p.accent_dim
  local function tint(color, amount)
    return blend(color, p.bg, amount or 0.1)
  end

  local hl = {
    -- ---- editor ----
    Normal = { fg = p.fg, bg = bg },
    NormalNC = { link = "Normal" },
    NormalFloat = { fg = p.fg, bg = float },
    FloatBorder = { fg = border, bg = float },
    FloatTitle = { fg = p.accent, bg = float, bold = true },
    FloatFooter = { fg = p.fg_dim, bg = float },
    Cursor = { fg = p.bg, bg = p.accent },
    lCursor = { link = "Cursor" },
    CursorIM = { link = "Cursor" },
    TermCursor = { link = "Cursor" },
    CursorLine = { bg = p.surface },
    CursorColumn = { bg = p.surface },
    ColorColumn = { bg = p.surface },
    CursorLineNr = { fg = p.accent, bold = true },
    LineNr = { fg = p.fg_faint },
    SignColumn = { fg = p.fg_faint },
    FoldColumn = { fg = p.fg_faint },
    Folded = { fg = p.fg_dim, bg = p.surface },
    WinSeparator = { fg = p.surface2 },
    VertSplit = { link = "WinSeparator" },
    StatusLine = { fg = p.fg_dim, bg = p.bg_alt },
    StatusLineNC = { fg = p.fg_faint, bg = p.bg_alt },
    WinBar = { fg = p.fg_dim },
    WinBarNC = { fg = p.fg_faint },
    TabLine = { fg = p.fg_dim, bg = p.bg_alt },
    TabLineFill = { bg = p.bg_alt },
    TabLineSel = { fg = p.accent, bg = p.bg, bold = true },
    Pmenu = { fg = p.fg, bg = float },
    PmenuSel = { bg = p.surface2, bold = true },
    PmenuSbar = { bg = float },
    PmenuThumb = { bg = p.overlay },
    PmenuKind = { fg = p.cyan, bg = float },
    PmenuKindSel = { fg = p.cyan, bg = p.surface2 },
    PmenuExtra = { fg = p.fg_dim, bg = float },
    PmenuExtraSel = { fg = p.fg_dim, bg = p.surface2 },
    PmenuMatch = { fg = p.accent, bg = float, bold = true },
    PmenuMatchSel = { fg = p.accent, bg = p.surface2, bold = true },
    WildMenu = { link = "PmenuSel" },
    Visual = { bg = selection },
    VisualNOS = { link = "Visual" },
    Search = { fg = p.fg, bg = search },
    IncSearch = { fg = p.bg, bg = p.accent, bold = true },
    CurSearch = { link = "IncSearch" },
    Substitute = { fg = p.bg, bg = p.red },
    MatchParen = { fg = p.accent, bg = p.surface2, bold = true },
    NonText = { fg = p.overlay },
    EndOfBuffer = { fg = p.overlay },
    Whitespace = { fg = p.surface2 },
    SpecialKey = { fg = p.overlay },
    Conceal = { fg = p.fg_dim },
    Directory = { fg = p.blue },
    Title = { fg = p.accent, bold = true },
    ErrorMsg = { fg = p.red, bold = true },
    WarningMsg = { fg = p.yellow },
    MoreMsg = { fg = p.accent },
    ModeMsg = { fg = p.fg_dim },
    Question = { fg = p.accent },
    MsgSeparator = { fg = p.surface2 },
    QuickFixLine = { bg = p.surface2, bold = true },
    SpellBad = { undercurl = true, sp = p.red },
    SpellCap = { undercurl = true, sp = p.yellow },
    SpellLocal = { undercurl = true, sp = p.cyan },
    SpellRare = { undercurl = true, sp = p.magenta },

    -- ---- diff / git ----
    DiffAdd = { bg = tint(p.accent, 0.12) },
    DiffDelete = { fg = tint(p.red, 0.5), bg = tint(p.red, 0.12) },
    DiffChange = { bg = tint(p.blue, 0.1) },
    DiffText = { bg = tint(p.blue, 0.25) },
    Added = { fg = p.accent },
    Changed = { fg = p.blue },
    Removed = { fg = p.red },
    diffAdded = { link = "Added" },
    diffChanged = { link = "Changed" },
    diffRemoved = { link = "Removed" },
    diffFile = { fg = p.blue },
    diffLine = { fg = p.magenta },

    -- ---- syntax ----
    Comment = { fg = comment, italic = true },
    Constant = { fg = p.magenta },
    String = { fg = p.yellow },
    Character = { fg = p.yellow },
    Number = { fg = p.magenta },
    Boolean = { fg = p.magenta },
    Float = { link = "Number" },
    Identifier = { fg = p.fg },
    Function = { fg = p.blue },
    Statement = { fg = p.accent },
    Conditional = { fg = p.accent },
    Repeat = { fg = p.accent },
    Label = { fg = p.magenta },
    Operator = { fg = p.fg_dim },
    Keyword = { fg = p.accent },
    Exception = { fg = p.accent },
    PreProc = { fg = p.accent },
    Include = { fg = p.accent },
    Define = { fg = p.accent },
    Macro = { fg = p.magenta },
    PreCondit = { fg = p.accent },
    Type = { fg = p.cyan },
    StorageClass = { fg = p.accent },
    Structure = { fg = p.cyan },
    Typedef = { fg = p.cyan },
    Special = { fg = p.cyan },
    SpecialChar = { fg = p.magenta },
    Tag = { fg = p.accent },
    Delimiter = { fg = p.fg_dim },
    SpecialComment = { fg = p.fg_dim, italic = true },
    Debug = { fg = p.red },
    Underlined = { underline = true },
    Ignore = { fg = p.overlay },
    Error = { fg = p.red },
    Todo = { fg = p.bg, bg = p.yellow, bold = true },
    Bold = { bold = true },
    Italic = { italic = true },

    -- ---- treesitter (unlisted captures fall back to their parent) ----
    ["@variable"] = { fg = p.fg },
    ["@variable.builtin"] = { fg = builtin_var, italic = true },
    ["@variable.parameter"] = { fg = orange },
    ["@variable.member"] = { fg = member },
    ["@property"] = { fg = member },
    ["@constant.builtin"] = { fg = p.magenta },
    ["@module"] = { fg = module },
    ["@module.builtin"] = { fg = module, italic = true },
    ["@label"] = { fg = p.magenta },
    ["@string.regexp"] = { fg = p.ansi[11] },
    ["@string.escape"] = { fg = p.magenta },
    ["@string.special"] = { fg = p.cyan },
    ["@string.special.symbol"] = { fg = p.magenta },
    ["@string.special.url"] = { fg = p.cyan, underline = true },
    ["@character.special"] = { fg = p.magenta },
    ["@type.builtin"] = { fg = p.cyan, italic = true },
    ["@attribute"] = { fg = p.magenta },
    ["@function.builtin"] = { fg = p.cyan },
    ["@function.macro"] = { fg = p.magenta },
    ["@constructor"] = { fg = p.cyan },
    ["@operator"] = { fg = p.fg_dim },
    ["@keyword.directive"] = { fg = p.magenta },
    ["@keyword.debug"] = { fg = p.red },
    ["@punctuation.delimiter"] = { fg = p.fg_dim },
    ["@punctuation.bracket"] = { fg = p.fg_dim },
    ["@punctuation.special"] = { fg = p.cyan },
    ["@comment.error"] = { fg = p.bg, bg = p.red, bold = true },
    ["@comment.warning"] = { fg = p.bg, bg = p.yellow, bold = true },
    ["@comment.todo"] = { fg = p.bg, bg = p.yellow, bold = true },
    ["@comment.note"] = { fg = p.bg, bg = p.blue, bold = true },
    ["@tag"] = { fg = p.accent },
    ["@tag.builtin"] = { fg = p.accent },
    ["@tag.attribute"] = { fg = p.blue, italic = true },
    ["@tag.delimiter"] = { fg = p.fg_dim },
    ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@markup.underline"] = { underline = true },
    ["@markup.heading"] = { fg = p.accent, bold = true },
    ["@markup.heading.1"] = { fg = p.accent, bold = true },
    ["@markup.heading.2"] = { fg = p.cyan, bold = true },
    ["@markup.heading.3"] = { fg = p.blue, bold = true },
    ["@markup.heading.4"] = { fg = p.magenta, bold = true },
    ["@markup.heading.5"] = { fg = p.yellow, bold = true },
    ["@markup.heading.6"] = { fg = p.fg_dim, bold = true },
    ["@markup.quote"] = { fg = p.fg_dim, italic = true },
    ["@markup.math"] = { fg = p.cyan },
    ["@markup.link"] = { fg = p.cyan },
    ["@markup.link.label"] = { fg = p.blue },
    ["@markup.link.url"] = { fg = p.cyan, underline = true },
    ["@markup.raw"] = { fg = p.yellow },
    ["@markup.raw.block"] = { fg = p.fg },
    ["@markup.list"] = { fg = p.accent },
    ["@markup.list.checked"] = { fg = p.accent },
    ["@markup.list.unchecked"] = { fg = p.fg_dim },
    ["@diff.plus"] = { link = "Added" },
    ["@diff.minus"] = { link = "Removed" },
    ["@diff.delta"] = { link = "Changed" },

    -- ---- LSP semantic tokens ----
    ["@lsp.type.namespace"] = { link = "@module" },
    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
    ["@lsp.type.property"] = { link = "@property" },
    ["@lsp.type.enumMember"] = { link = "@constant" },
    ["@lsp.type.interface"] = { fg = p.cyan },
    ["@lsp.type.builtinType"] = { link = "@type.builtin" },
    ["@lsp.typemod.function.defaultLibrary"] = { link = "@function.builtin" },
    ["@lsp.typemod.variable.defaultLibrary"] = { link = "@variable.builtin" },
    ["@lsp.mod.deprecated"] = { strikethrough = true },

    -- ---- LSP / diagnostics ----
    LspReferenceText = { bg = p.surface2 },
    LspReferenceRead = { bg = p.surface2 },
    LspReferenceWrite = { bg = p.surface2, bold = true },
    LspInlayHint = { fg = inlay, italic = true },
    LspCodeLens = { fg = comment },
    LspSignatureActiveParameter = { fg = p.accent, bold = true, underline = true },
    DiagnosticError = { fg = p.red },
    DiagnosticWarn = { fg = p.yellow },
    DiagnosticInfo = { fg = p.blue },
    DiagnosticHint = { fg = p.cyan },
    DiagnosticOk = { fg = p.accent },
    DiagnosticVirtualTextError = { fg = p.red, bg = tint(p.red) },
    DiagnosticVirtualTextWarn = { fg = p.yellow, bg = tint(p.yellow) },
    DiagnosticVirtualTextInfo = { fg = p.blue, bg = tint(p.blue) },
    DiagnosticVirtualTextHint = { fg = p.cyan, bg = tint(p.cyan) },
    DiagnosticVirtualTextOk = { fg = p.accent, bg = tint(p.accent) },
    DiagnosticUnderlineError = { undercurl = true, sp = p.red },
    DiagnosticUnderlineWarn = { undercurl = true, sp = p.yellow },
    DiagnosticUnderlineInfo = { undercurl = true, sp = p.blue },
    DiagnosticUnderlineHint = { undercurl = true, sp = p.cyan },
    DiagnosticUnderlineOk = { undercurl = true, sp = p.accent },
    DiagnosticUnnecessary = { fg = comment },
    DiagnosticDeprecated = { strikethrough = true, sp = p.fg_dim },

    -- ---- plugins ----
    IlluminatedWordText = { link = "LspReferenceText" },
    IlluminatedWordRead = { link = "LspReferenceRead" },
    IlluminatedWordWrite = { link = "LspReferenceWrite" },

    -- telescope: accent-bordered blocks, prompt sunk into a well like the bar's inputs
    TelescopeNormal = { fg = p.fg, bg = float },
    TelescopeBorder = { fg = border, bg = float },
    TelescopePromptNormal = { fg = p.fg, bg = float_well },
    TelescopePromptBorder = { fg = border, bg = float_well },
    TelescopePromptTitle = { fg = p.bg, bg = border, bold = true },
    TelescopePromptPrefix = { fg = p.accent, bg = float_well },
    TelescopePromptCounter = { fg = p.fg_dim, bg = float_well },
    TelescopeResultsTitle = { fg = p.bg, bg = border, bold = true },
    TelescopePreviewTitle = { fg = p.bg, bg = border, bold = true },
    TelescopeSelection = { fg = p.fg, bg = float_sel, bold = true },
    TelescopeSelectionCaret = { fg = p.accent, bg = float_sel },
    TelescopeMultiSelection = { fg = p.magenta },
    TelescopeMatching = { fg = p.accent, bold = true },
    TelescopePreviewLine = { bg = p.surface },

    CmpItemAbbr = { fg = p.fg },
    CmpItemAbbrMatch = { fg = p.accent, bold = true },
    CmpItemAbbrMatchFuzzy = { fg = p.accent },
    CmpItemAbbrDeprecated = { fg = p.fg_faint, strikethrough = true },
    CmpItemMenu = { fg = p.fg_dim },
    CmpItemKind = { fg = p.cyan },

    WhichKey = { fg = p.accent },
    WhichKeyGroup = { fg = p.blue },
    WhichKeyDesc = { fg = p.fg },
    WhichKeySeparator = { fg = p.fg_faint },
    WhichKeyValue = { fg = p.fg_dim },
    WhichKeyNormal = { link = "NormalFloat" },
    WhichKeyBorder = { link = "FloatBorder" },
    WhichKeyTitle = { link = "FloatTitle" },

    OilDir = { fg = p.blue, bold = true },
    OilDirIcon = { fg = p.blue },
    OilLink = { fg = p.cyan },
    OilLinkTarget = { fg = p.fg_dim },
    OilCreate = { fg = p.accent },
    OilDelete = { fg = p.red },
    OilMove = { fg = p.yellow },
    OilCopy = { fg = p.cyan },
    OilChange = { fg = p.yellow },

    FidgetTitle = { fg = p.accent, bold = true },
    FidgetTask = { fg = p.fg_dim },

    LazyNormal = { link = "NormalFloat" },
    LazyH1 = { fg = p.bg, bg = p.accent, bold = true },
    LazyH2 = { fg = p.accent, bold = true },
    LazyButton = { fg = p.fg_dim, bg = p.surface },
    LazyButtonActive = { fg = p.bg, bg = p.accent, bold = true },
    LazySpecial = { fg = p.accent },
    LazyProgressDone = { fg = p.accent },
    LazyProgressTodo = { fg = p.overlay },

    MasonNormal = { link = "NormalFloat" },
    MasonHeader = { fg = p.bg, bg = p.accent, bold = true },
    MasonHeaderSecondary = { fg = p.bg, bg = p.blue, bold = true },
    MasonHighlight = { fg = p.accent },
    MasonHighlightBlock = { fg = p.bg, bg = p.accent },
    MasonHighlightBlockBold = { fg = p.bg, bg = p.accent, bold = true },
    MasonHighlightSecondary = { fg = p.blue },
    MasonHighlightBlockSecondary = { fg = p.bg, bg = p.blue },
    MasonHighlightBlockBoldSecondary = { fg = p.bg, bg = p.blue, bold = true },
    MasonMuted = { fg = p.fg_dim },
    MasonMutedBlock = { fg = p.fg_dim, bg = p.surface },
    MasonMutedBlockBold = { fg = p.fg, bg = p.surface2, bold = true },
    MasonError = { fg = p.red },
    MasonWarning = { fg = p.yellow },
  }

  local kinds = {
    Text = p.fg_dim,
    Method = p.blue,
    Function = p.blue,
    Constructor = p.cyan,
    Field = member,
    Variable = p.fg,
    Class = p.cyan,
    Interface = p.cyan,
    Module = module,
    Property = member,
    Unit = p.magenta,
    Value = p.magenta,
    Enum = p.cyan,
    Keyword = p.accent,
    Snippet = p.magenta,
    Color = p.yellow,
    File = p.blue,
    Reference = p.cyan,
    Folder = p.blue,
    EnumMember = p.magenta,
    Constant = p.magenta,
    Struct = p.cyan,
    Event = p.yellow,
    Operator = p.fg_dim,
    TypeParameter = p.cyan,
  }
  for kind, color in pairs(kinds) do
    hl["CmpItemKind" .. kind] = { fg = color }
  end

  for group, spec in pairs(hl) do
    vim.api.nvim_set_hl(0, group, spec)
  end

  for i = 0, 15 do
    vim.g["terminal_color_" .. i] = p.ansi[i]
  end
end

return M
