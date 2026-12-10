-- Graphite Lavender: the desktop/foot palette with Tokyo Night's syntax support.
local p = {
  bg = '#14121b', panel = '#1c1926', surface = '#24202e', hover = '#211d2b',
  selection = '#35303f', border = '#454050', fg = '#ede9f5', muted = '#a49caf',
  comment = '#948ba2', gutter = '#81788f', accent = '#a78bfa', bright = '#d3c4ff',
  red = '#ed9aaa', green = '#a5c9ad', yellow = '#e2c28c',
  blue = '#a9bce8', cyan = '#9ccbc7',
}

require('tokyonight').load({
  style = 'moon',
  transparent = true,
  terminal_colors = true,
  cache = false,
  styles = {
    comments = { italic = true },
    keywords = { italic = false, bold = true },
    functions = {},
    variables = {},
    sidebars = 'transparent',
    floats = 'dark',
  },
  on_colors = function(c)
    local colors = {
      bg = p.bg, bg_dark = p.panel, bg_dark1 = p.bg, bg_highlight = p.hover,
      bg_popup = p.panel, bg_statusline = p.panel, bg_sidebar = c.none,
      bg_float = p.panel, bg_visual = p.selection, bg_search = p.accent,
      fg = p.fg, fg_dark = p.muted, fg_float = p.fg, fg_sidebar = p.fg,
      fg_gutter = p.gutter, comment = p.comment, dark3 = p.border, dark5 = p.comment,
      black = p.bg, terminal_black = p.gutter, border = p.border,
      border_highlight = p.accent, blue = p.accent, blue0 = p.border,
      blue1 = p.bright, blue2 = p.blue, blue5 = p.cyan, blue6 = '#b8dfdc',
      blue7 = p.selection, cyan = p.cyan, teal = p.cyan,
      green = p.green, green1 = p.green, green2 = '#a5c9ba',
      magenta = p.accent, magenta2 = '#d9b8de', purple = p.bright,
      orange = p.yellow, yellow = p.yellow, red = p.red, red1 = '#ef9aa9',
      error = '#ef9aa9', warning = p.yellow, info = p.blue, hint = p.cyan,
      todo = p.accent,
    }
    for key, color in pairs(colors) do c[key] = color end
    c.git = { add = p.green, change = p.blue, delete = p.red, ignore = p.comment }
    c.diff = { add = '#232d28', delete = '#35242e', change = '#292638', text = '#433653' }
    c.rainbow = { p.accent, p.yellow, p.green, p.cyan, p.blue, p.bright, p.red }
    c.terminal = {
      black = '#292633', red = p.red, green = p.green, yellow = p.yellow,
      blue = p.blue, magenta = '#c4b5fd', cyan = p.cyan, white = '#ded8e8',
      black_bright = '#6b627b', red_bright = '#f2b0bc', green_bright = '#bcdcc0',
      yellow_bright = '#efd6a8', blue_bright = '#c1d0f2',
      magenta_bright = '#d9ccff', cyan_bright = '#b8dfdc', white_bright = '#f3edfa',
    }
  end,
  on_highlights = function(hl)
    local groups = {
      CursorLine = { bg = p.hover },
      CursorLineNr = { fg = p.bright, bold = true },
      LineNr = { fg = p.gutter },
      WinSeparator = { fg = p.border },
      FloatBorder = { fg = p.border, bg = p.panel },
      FloatTitle = { fg = p.accent, bg = p.panel, bold = true },
      Visual = { bg = p.selection },
      Search = { fg = p.bg, bg = p.accent },
      IncSearch = { fg = p.bg, bg = p.yellow, bold = true },
      CurSearch = { fg = p.bg, bg = p.bright, bold = true },
      MatchParen = { fg = p.bright, bg = p.selection, bold = true },
      StatusLine = { fg = p.bright, bg = p.panel, bold = true },
      StatusLineNC = { fg = p.muted },
      TabLine = { fg = p.muted },
      TabLineSel = { fg = p.bright, bg = p.selection, bold = true },
      TabLineFill = { bg = 'NONE' },
      PmenuSel = { fg = p.fg, bg = p.selection, bold = true },
      PmenuMatchSel = { fg = p.bright, bg = p.selection, bold = true },
      TelescopeBorder = { fg = p.border, bg = p.panel },
      TelescopePromptBorder = { fg = p.accent, bg = p.panel },
      TelescopePromptTitle = { fg = p.bg, bg = p.accent, bold = true },
      TelescopeResultsTitle = { fg = p.muted, bg = p.panel },
      TelescopePreviewTitle = { fg = p.cyan, bg = p.panel, bold = true },
      TelescopeSelection = { fg = p.fg, bg = p.selection, bold = true },
      TelescopeSelectionCaret = { fg = p.accent, bg = p.selection },
      TelescopeMatching = { fg = p.bright, bold = true },
      NvimTreeFolderName = { fg = p.muted },
      NvimTreeOpenedFolderName = { fg = p.fg, bold = true },
      NvimTreeEmptyFolderName = { fg = p.comment },
      NvimTreeFolderIcon = { fg = p.muted },
      NvimTreeFileIcon = { fg = p.muted },
      NvimTreeRootFolder = { fg = p.bright, bold = true },
      NvimTreeCursorLine = { bg = p.selection },
      NvimTreeWinSeparator = { fg = p.border },
      CmpItemAbbrMatch = { fg = p.accent, bold = true },
      CmpItemAbbrMatchFuzzy = { fg = p.bright, bold = true },
      ExtraWhitespace = { bg = '#43303d' },
    }
    for name, value in pairs(groups) do hl[name] = value end
    for state, colors in pairs({
      Current = { fg = p.bright, bg = p.selection, bold = true },
      Visible = { fg = p.fg, bg = p.surface },
      Alternate = { fg = p.bright, bg = p.hover },
      Inactive = { fg = p.comment, bg = 'NONE' },
    }) do
      for _, suffix in ipairs({ '', 'Index', 'Number', 'Sign', 'SignRight', 'Btn', 'Pin', 'PinBtn' }) do
        hl['Buffer' .. state .. suffix] = vim.deepcopy(colors)
      end
      hl['Buffer' .. state .. 'Mod'] = { fg = p.yellow, bg = colors.bg, bold = true }
    end
    hl.BufferTabpageFill = { bg = 'NONE' }
    hl.BufferOffset = { fg = p.comment }
  end,
})
vim.g.colors_name = 'graphite-lavender'
