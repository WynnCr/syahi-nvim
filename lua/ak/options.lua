local o, opt = vim.o, vim.opt

-- Appearance
o.termguicolors = true
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.cursorlineopt = "number,line"
o.laststatus = 3
o.showmode = false
o.ruler = false
o.cmdheight = 0
o.winborder = "rounded"
o.pumborder = "rounded"
o.pumheight = 12
o.scrolloff = 6
o.sidescrolloff = 8
o.smoothscroll = true
o.wrap = false
o.linebreak = true
o.breakindent = true
o.list = true
opt.listchars = { tab = "  ", trail = "·", nbsp = "␣", extends = "›", precedes = "‹" }
opt.fillchars = {
  eob = " ",
  fold = " ",
  foldopen = "\u{f078}",
  foldclose = "\u{f054}",
  foldsep = " ",
  diff = "╱",
  msgsep = "─",
}

-- Editing
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = -1
o.shiftround = true
o.smartindent = true
o.virtualedit = "block"
o.mouse = "a"
o.confirm = true
o.undofile = true
o.undolevels = 10000
o.swapfile = false
o.jumpoptions = "view,stack"
vim.schedule(function()
  o.clipboard = "unnamedplus"
end) -- needs wl-clipboard

-- Search
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
if vim.fn.executable("rg") == 1 then
  o.grepprg = "rg --vimgrep --smart-case"
  o.grepformat = "%f:%l:%c:%m"
end

-- Windows
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"

-- Timing
o.updatetime = 250
o.timeoutlen = 400
o.ttimeoutlen = 10

-- Folding (treesitter / LSP supply the expression per buffer)
o.foldlevel = 99
o.foldlevelstart = 99
o.foldtext = ""

opt.shortmess:append({ W = true, I = true, c = true, C = true })
opt.diffopt:append({ "algorithm:histogram", "linematch:60", "indent-heuristic" })
opt.sessionoptions = { "buffers", "curdir", "tabpages", "winsize" }

vim.diagnostic.config({
  severity_sort = true,
  update_in_insert = false,
  underline = true,
  virtual_text = { spacing = 3, prefix = "●", source = "if_many" },
  float = { source = "if_many", header = "" },
  jump = {
    on_jump = function(diagnostic, bufnr)
      if diagnostic then
        vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
      end
    end,
  },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "\u{f057}",
      [vim.diagnostic.severity.WARN] = "\u{f071}",
      [vim.diagnostic.severity.INFO] = "\u{f05a}",
      [vim.diagnostic.severity.HINT] = "\u{f0335}",
    },
  },
})
