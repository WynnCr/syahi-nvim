-- "syahi": an ink colourscheme written for this config.
-- Dark = syahi (ink at night), light = kagaz (paper). Follows 'background'.
local M = {}

M.palettes = {
  dark = {
    bg = "#12141a",
    bg_dim = "#0d0f14",
    surface = "#191c24",
    overlay = "#232733",
    line = "#1a1d26",
    border = "#3a4052",
    muted = "#636a80",
    subtle = "#8d93a8",
    fg = "#d8d4c8",
    bright = "#f1ede2",
    vermilion = "#e8735c",
    ochre = "#dfae67",
    moss = "#9dbb7a",
    celadon = "#7fbfb0",
    indigo = "#7f9fd9",
    wisteria = "#b49bd6",
    sakura = "#d993a8",
    water = "#89c3d9",
    diff_add = "#1d2b24",
    diff_del = "#33201f",
    diff_chg = "#1c2536",
    diff_txt = "#2b3c5a",
    visual = "#2c3348",
    search = "#4a3d24",
  },
  light = {
    bg = "#f4efe4",
    bg_dim = "#ebe5d7",
    surface = "#ece6d8",
    overlay = "#e0d9c8",
    line = "#ebe5d6",
    border = "#b8af9b",
    muted = "#8b8474",
    subtle = "#6b6557",
    fg = "#33312c",
    bright = "#16150f",
    vermilion = "#b23f2b",
    ochre = "#8f5f0e",
    moss = "#4f6f2c",
    celadon = "#1f6f62",
    indigo = "#2f5496",
    wisteria = "#6a4a9c",
    sakura = "#9c3f62",
    water = "#206a85",
    diff_add = "#d9e5c8",
    diff_del = "#f0d3cb",
    diff_chg = "#d6dfee",
    diff_txt = "#b9c9e6",
    visual = "#d5d3d6",
    search = "#efd9a0",
  },
}

local state_file = vim.fn.stdpath("state") .. "/syahi.json"

local function read_state()
  local fd = io.open(state_file, "r")
  if not fd then
    return {}
  end
  local ok, data = pcall(vim.json.decode, fd:read("*a"))
  fd:close()
  return ok and data or {}
end

local function save_state()
  local fd = io.open(state_file, "w")
  if not fd then
    return
  end
  fd:write(vim.json.encode({ background = vim.o.background, transparent = vim.g.syahi_transparent }))
  fd:close()
end

function M.colors()
  return M.palettes[vim.o.background] or M.palettes.dark
end

function M.apply()
  vim.cmd.highlight("clear")
  vim.g.colors_name = "syahi"
  local c = M.colors()
  local clear = vim.g.syahi_transparent
  local bg = clear and "NONE" or c.bg
  local float = clear and "NONE" or c.bg_dim

  local groups = {
    -- editor
    Normal = { fg = c.fg, bg = bg },
    NormalNC = { fg = c.fg, bg = bg },
    NormalFloat = { fg = c.fg, bg = float },
    FloatBorder = { fg = c.border, bg = float },
    FloatTitle = { fg = c.vermilion, bg = float, bold = true },
    FloatFooter = { fg = c.muted, bg = float },
    Cursor = { fg = c.bg, bg = c.bright },
    TermCursor = { link = "Cursor" },
    CursorLine = { bg = c.line },
    CursorColumn = { bg = c.line },
    ColorColumn = { bg = c.surface },
    CursorLineNr = { fg = c.vermilion, bold = true },
    LineNr = { fg = c.border },
    SignColumn = { bg = "NONE" },
    FoldColumn = { fg = c.border },
    Folded = { bg = c.surface },
    WinSeparator = { fg = c.overlay },
    VertSplit = { link = "WinSeparator" },
    StatusLine = { fg = c.subtle, bg = float },
    StatusLineNC = { fg = c.muted, bg = float },
    TabLine = { fg = c.muted, bg = c.bg_dim },
    TabLineSel = { fg = c.bright, bg = c.overlay, bold = true },
    TabLineFill = { bg = c.bg_dim },
    WinBar = { fg = c.subtle },
    WinBarNC = { fg = c.muted },
    WinBarFile = { fg = c.subtle, italic = true },
    WinBarSep = { fg = c.muted },
    WinBarCurrent = { fg = c.fg, bold = true },
    Pmenu = { fg = c.fg, bg = float },
    PmenuSel = { bg = c.overlay, bold = true },
    PmenuSbar = { bg = float },
    PmenuThumb = { bg = c.border },
    PmenuBorder = { fg = c.border, bg = float },
    PmenuMatch = { fg = c.vermilion, bold = true },
    Visual = { bg = c.visual },
    VisualNOS = { link = "Visual" },
    Search = { bg = c.search },
    IncSearch = { fg = c.bg, bg = c.ochre },
    CurSearch = { link = "IncSearch" },
    Substitute = { fg = c.bg, bg = c.vermilion },
    MatchParen = { fg = c.ochre, bold = true, underline = true },
    NonText = { fg = c.border },
    Whitespace = { fg = c.border },
    EndOfBuffer = { fg = c.bg },
    SpecialKey = { fg = c.border },
    Conceal = { fg = c.muted },
    Directory = { fg = c.indigo },
    Title = { fg = c.vermilion, bold = true },
    ErrorMsg = { fg = c.vermilion },
    WarningMsg = { fg = c.ochre },
    ModeMsg = { fg = c.subtle },
    MoreMsg = { fg = c.moss },
    Question = { fg = c.moss },
    MsgSeparator = { fg = c.border },
    OkMsg = { fg = c.moss },
    StderrMsg = { fg = c.vermilion },
    StdoutMsg = { fg = c.fg },
    WildMenu = { link = "PmenuSel" },
    QuickFixLine = { bg = c.overlay },
    SpellBad = { undercurl = true, sp = c.vermilion },
    SpellCap = { undercurl = true, sp = c.ochre },
    SpellLocal = { undercurl = true, sp = c.water },
    SpellRare = { undercurl = true, sp = c.wisteria },

    -- syntax
    Comment = { fg = c.muted, italic = true },
    Constant = { fg = c.sakura },
    String = { fg = c.moss },
    Character = { fg = c.moss },
    Number = { fg = c.sakura },
    Boolean = { fg = c.sakura, bold = true },
    Float = { link = "Number" },
    Identifier = { fg = c.fg },
    Function = { fg = c.indigo },
    Statement = { fg = c.wisteria },
    Keyword = { fg = c.wisteria, italic = true },
    Conditional = { fg = c.wisteria },
    Repeat = { fg = c.wisteria },
    Label = { fg = c.wisteria },
    Exception = { fg = c.vermilion },
    Operator = { fg = c.subtle },
    PreProc = { fg = c.vermilion },
    Include = { fg = c.vermilion },
    Macro = { fg = c.vermilion },
    Type = { fg = c.ochre },
    StorageClass = { fg = c.wisteria },
    Structure = { fg = c.ochre },
    Special = { fg = c.celadon },
    Delimiter = { fg = c.subtle },
    Underlined = { underline = true },
    Error = { fg = c.vermilion },
    Todo = { fg = c.bg, bg = c.water, bold = true },
    Added = { fg = c.moss },
    Changed = { fg = c.indigo },
    Removed = { fg = c.vermilion },

    -- treesitter
    ["@variable"] = { fg = c.fg },
    ["@variable.builtin"] = { fg = c.sakura, italic = true },
    ["@variable.parameter"] = { fg = c.bright, italic = true },
    ["@variable.member"] = { fg = c.water },
    ["@property"] = { fg = c.water },
    ["@constant"] = { link = "Constant" },
    ["@constant.builtin"] = { fg = c.sakura, bold = true },
    ["@module"] = { fg = c.celadon },
    ["@label"] = { fg = c.celadon },
    ["@string.escape"] = { fg = c.celadon, bold = true },
    ["@string.special.url"] = { fg = c.water, underline = true },
    ["@type.builtin"] = { fg = c.ochre, italic = true },
    ["@attribute"] = { fg = c.celadon },
    ["@function.builtin"] = { fg = c.celadon },
    ["@function.macro"] = { link = "Macro" },
    ["@constructor"] = { fg = c.ochre },
    ["@keyword.function"] = { fg = c.wisteria, italic = true },
    ["@keyword.return"] = { fg = c.vermilion, italic = true },
    ["@keyword.exception"] = { fg = c.vermilion },
    ["@keyword.import"] = { fg = c.vermilion },
    ["@punctuation.bracket"] = { fg = c.subtle },
    ["@punctuation.delimiter"] = { fg = c.muted },
    ["@punctuation.special"] = { fg = c.celadon },
    ["@tag"] = { fg = c.vermilion },
    ["@tag.attribute"] = { fg = c.ochre },
    ["@tag.delimiter"] = { fg = c.muted },
    ["@comment.todo"] = { link = "Todo" },
    ["@comment.error"] = { fg = c.bg, bg = c.vermilion, bold = true },
    ["@comment.warning"] = { fg = c.bg, bg = c.ochre, bold = true },
    ["@comment.note"] = { fg = c.bg, bg = c.celadon, bold = true },
    ["@markup.heading"] = { fg = c.vermilion, bold = true },
    ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@markup.link"] = { fg = c.water },
    ["@markup.link.url"] = { fg = c.muted, underline = true },
    ["@markup.raw"] = { fg = c.moss },
    ["@markup.list"] = { fg = c.vermilion },
    ["@markup.quote"] = { fg = c.subtle, italic = true },
    ["@diff.plus"] = { link = "Added" },
    ["@diff.minus"] = { link = "Removed" },

    -- LSP semantic tokens
    ["@lsp.type.namespace"] = { link = "@module" },
    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
    ["@lsp.type.property"] = { link = "@property" },
    ["@lsp.type.macro"] = { link = "Macro" },
    ["@lsp.type.enumMember"] = { link = "Constant" },
    ["@lsp.type.variable"] = {}, -- keep treesitter's colour
    ["@lsp.type.comment"] = {},
    ["@lsp.mod.deprecated"] = { strikethrough = true },
    LspReferenceText = { bg = c.overlay },
    LspReferenceRead = { bg = c.overlay },
    LspReferenceWrite = { bg = c.overlay, underline = true },
    LspInlayHint = { fg = c.muted, bg = c.surface, italic = true },
    LspCodeLens = { fg = c.muted },
    LspSignatureActiveParameter = { fg = c.ochre, bold = true },

    -- diagnostics
    DiagnosticError = { fg = c.vermilion },
    DiagnosticWarn = { fg = c.ochre },
    DiagnosticInfo = { fg = c.water },
    DiagnosticHint = { fg = c.celadon },
    DiagnosticOk = { fg = c.moss },
    DiagnosticUnnecessary = { fg = c.muted },
    DiagnosticUnderlineError = { undercurl = true, sp = c.vermilion },
    DiagnosticUnderlineWarn = { undercurl = true, sp = c.ochre },
    DiagnosticUnderlineInfo = { undercurl = true, sp = c.water },
    DiagnosticUnderlineHint = { undercurl = true, sp = c.celadon },
    DiagnosticVirtualTextError = { fg = c.vermilion, bg = c.diff_del },
    DiagnosticVirtualTextWarn = { fg = c.ochre, bg = c.surface },
    DiagnosticVirtualTextInfo = { fg = c.water, bg = c.surface },
    DiagnosticVirtualTextHint = { fg = c.celadon, bg = c.surface },

    -- diff and git
    DiffAdd = { bg = c.diff_add },
    DiffDelete = { bg = c.diff_del },
    DiffChange = { bg = c.diff_chg },
    DiffText = { bg = c.diff_txt },
    ConflictOurs = { bg = c.diff_add },
    ConflictTheirs = { bg = c.diff_chg },
    ConflictBase = { bg = c.diff_txt },
    ConflictMarker = { bg = c.overlay, fg = c.vermilion, bold = true },
    GitSignsAdd = { fg = c.moss },
    GitSignsChange = { fg = c.indigo },
    GitSignsDelete = { fg = c.vermilion },
    GitSignsCurrentLineBlame = { fg = c.muted, italic = true },

    -- completion
    BlinkCmpMenu = { link = "Pmenu" },
    BlinkCmpMenuBorder = { link = "PmenuBorder" },
    BlinkCmpMenuSelection = { link = "PmenuSel" },
    BlinkCmpLabelMatch = { link = "PmenuMatch" },
    BlinkCmpDoc = { link = "NormalFloat" },
    BlinkCmpDocBorder = { link = "FloatBorder" },
    BlinkCmpSignatureHelp = { link = "NormalFloat" },
    BlinkCmpSignatureHelpBorder = { link = "FloatBorder" },
    BlinkCmpGhostText = { fg = c.muted, italic = true },
    BlinkCmpKind = { fg = c.celadon },
    BlinkCmpKindFunction = { fg = c.indigo },
    BlinkCmpKindMethod = { fg = c.indigo },
    BlinkCmpKindVariable = { fg = c.fg },
    BlinkCmpKindField = { fg = c.water },
    BlinkCmpKindClass = { fg = c.ochre },
    BlinkCmpKindStruct = { fg = c.ochre },
    BlinkCmpKindKeyword = { fg = c.wisteria },
    BlinkCmpKindSnippet = { fg = c.sakura },

    -- snacks
    SnacksPicker = { link = "NormalFloat" },
    SnacksPickerBorder = { link = "FloatBorder" },
    SnacksPickerTitle = { link = "FloatTitle" },
    SnacksPickerMatch = { fg = c.vermilion, bold = true },
    SnacksPickerDir = { fg = c.muted },
    SnacksPickerPrompt = { fg = c.vermilion },
    SnacksPickerListCursorLine = { bg = c.overlay },
    SnacksIndent = { fg = c.overlay },
    SnacksIndentScope = { fg = c.border },
    SnacksInputBorder = { link = "FloatBorder" },
    SnacksInputTitle = { link = "FloatTitle" },

    -- mini
    MiniClueBorder = { link = "FloatBorder" },
    MiniClueTitle = { link = "FloatTitle" },
    MiniClueNextKey = { fg = c.vermilion, bold = true },
    MiniClueNextKeyWithPostkeys = { fg = c.ochre, bold = true },
    MiniClueDescGroup = { fg = c.indigo },
    MiniClueDescSingle = { fg = c.fg },
    MiniClueSeparator = { fg = c.border },
    MiniFilesBorder = { link = "FloatBorder" },
    MiniFilesTitle = { fg = c.muted, bg = float },
    MiniFilesTitleFocused = { link = "FloatTitle" },
    MiniFilesCursorLine = { bg = c.overlay },
    MiniJump2dSpot = { fg = c.bg, bg = c.vermilion, bold = true },
    MiniJump2dSpotAhead = { fg = c.vermilion, bg = c.overlay },
    MiniJump2dSpotUnique = { link = "MiniJump2dSpot" },
    MiniJump2dDim = { fg = c.muted },
    MiniHipatternsFixme = { link = "@comment.error" },
    MiniHipatternsHack = { link = "@comment.warning" },
    MiniHipatternsTodo = { link = "Todo" },
    MiniHipatternsNote = { link = "@comment.note" },
    MiniIconsAzure = { fg = c.water },
    MiniIconsBlue = { fg = c.indigo },
    MiniIconsCyan = { fg = c.celadon },
    MiniIconsGreen = { fg = c.moss },
    MiniIconsGrey = { fg = c.subtle },
    MiniIconsOrange = { fg = c.ochre },
    MiniIconsPurple = { fg = c.wisteria },
    MiniIconsRed = { fg = c.vermilion },
    MiniIconsYellow = { fg = c.ochre },

    -- debugger
    DapBreakpoint = { fg = c.vermilion },
    DapStopped = { fg = c.moss },
    DapStoppedLine = { bg = c.diff_add },

    -- statusline and dashboard
    SlNormal = { fg = c.bg, bg = c.vermilion, bold = true },
    SlInsert = { fg = c.bg, bg = c.moss, bold = true },
    SlVisual = { fg = c.bg, bg = c.wisteria, bold = true },
    SlReplace = { fg = c.bg, bg = c.ochre, bold = true },
    SlCommand = { fg = c.bg, bg = c.indigo, bold = true },
    SlTerminal = { fg = c.bg, bg = c.celadon, bold = true },
    SlFile = { fg = c.bright, bg = float, bold = true },
    SlDim = { fg = c.muted, bg = float },
    SlGit = { fg = c.wisteria, bg = float },
    SlLsp = { fg = c.celadon, bg = float },
    SlAdd = { fg = c.moss, bg = float },
    SlChange = { fg = c.indigo, bg = float },
    SlDelete = { fg = c.vermilion, bg = float },
    SlError = { fg = c.vermilion, bg = float },
    SlWarn = { fg = c.ochre, bg = float },
    SlInfo = { fg = c.water, bg = float },
    SlHint = { fg = c.celadon, bg = float },
    DashArt1 = { fg = c.bright },
    DashArt2 = { fg = c.fg },
    DashArt3 = { fg = c.subtle },
    DashSeal = { fg = c.vermilion },
    DashStroke = { fg = c.vermilion },
    DashText = { fg = c.fg },
    DashIcon = { fg = c.indigo },
    DashKey = { fg = c.vermilion, bold = true },
    DashSelected = { bg = c.overlay, bold = true },
    DashDim = { fg = c.muted, italic = true },
    DashCursor = { blend = 100, reverse = true },
  }

  for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
  end

  local term = {
    c.overlay,
    c.vermilion,
    c.moss,
    c.ochre,
    c.indigo,
    c.wisteria,
    c.celadon,
    c.fg,
    c.muted,
    c.vermilion,
    c.moss,
    c.ochre,
    c.indigo,
    c.wisteria,
    c.water,
    c.bright,
  }
  for i, color in ipairs(term) do
    vim.g["terminal_color_" .. (i - 1)] = color
  end
end

function M.toggle_background()
  vim.o.background = vim.o.background == "dark" and "light" or "dark"
  vim.cmd.colorscheme("syahi")
  save_state()
end

function M.toggle_transparency()
  vim.g.syahi_transparent = not vim.g.syahi_transparent
  vim.cmd.colorscheme("syahi")
  save_state()
end

function M.setup()
  local state = read_state()
  vim.g.syahi_transparent = state.transparent == true
  if state.background then
    vim.o.background = state.background
  end
  vim.cmd.colorscheme("syahi")
end

return M
