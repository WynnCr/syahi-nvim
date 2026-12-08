local function map(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end
local function pick(source, opts)
  return function()
    Snacks.picker[source](opts)
  end
end

map("i", "jk", "<Esc>", "Leave insert mode")
map("i", "jj", "<Esc>", "Leave insert mode")
map("n", "<Esc>", "<cmd>nohlsearch<cr>", "Clear search highlight")
map({ "n", "i", "x" }, "<C-s>", "<cmd>update<cr><esc>", "Save")
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", "Down", { expr = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", "Up", { expr = true })
map("x", "<", "<gv", "Indent left")
map("x", ">", ">gv", "Indent right")
map("x", "p", "P", "Paste without yanking selection")
map("n", "<C-d>", "<C-d>zz", "Half page down")
map("n", "<C-u>", "<C-u>zz", "Half page up")

-- windows
for _, k in ipairs({ "h", "j", "k", "l" }) do
  map("n", "<C-" .. k .. ">", "<C-w>" .. k, "Window " .. k)
end
map("n", "<C-Up>", "<cmd>resize +2<cr>", "Taller")
map("n", "<C-Down>", "<cmd>resize -2<cr>", "Shorter")
map("n", "<C-Left>", "<cmd>vertical resize -4<cr>", "Narrower")
map("n", "<C-Right>", "<cmd>vertical resize +4<cr>", "Wider")
map("n", "<leader>|", "<cmd>vsplit<cr>", "Split right")
map("n", "<leader>-", "<cmd>split<cr>", "Split below")

-- buffers
map("n", "<S-h>", "<cmd>bprevious<cr>", "Previous buffer")
map("n", "<S-l>", "<cmd>bnext<cr>", "Next buffer")
map("n", "<leader>bd", function()
  Snacks.bufdelete()
end, "Delete buffer")
map("n", "<leader>bo", function()
  Snacks.bufdelete.other()
end, "Delete other buffers")
map("n", "<leader>q", "<cmd>confirm qall<cr>", "Quit")
map("n", "<leader>w", "<cmd>update<cr>", "Save")

-- find / search
map("n", "<leader><space>", pick("smart"), "Smart find")
map("n", "<leader>/", pick("grep"), "Grep")
map("n", "<leader>,", pick("buffers"), "Buffers")
map("n", "<leader>ff", pick("files"), "Files")
map("n", "<leader>fr", pick("recent"), "Recent")
map("n", "<leader>fg", pick("git_files"), "Git files")
map("n", "<leader>fc", pick("files", { cwd = vim.fn.stdpath("config") }), "Config files")
map("n", "<leader>fp", pick("projects"), "Projects")
map({ "n", "x" }, "<leader>sw", pick("grep_word"), "Word under cursor")
map("n", "<leader>sb", pick("lines"), "Lines in buffer")
map("n", "<leader>sd", pick("diagnostics"), "Diagnostics")
map("n", "<leader>sh", pick("help"), "Help")
map("n", "<leader>sk", pick("keymaps"), "Keymaps")
map("n", "<leader>sm", pick("marks"), "Marks")
map("n", "<leader>su", pick("undo"), "Undo history")
map("n", "<leader>sq", pick("qflist"), "Quickfix")
map("n", "<leader>sr", pick("resume"), "Resume last search")
map("n", "<leader>:", pick("command_history"), "Command history")

-- files, jump, terminal
map("n", "<leader>e", function()
  Snacks.explorer()
end, "Explorer")
map("n", "-", function()
  local file = vim.api.nvim_buf_get_name(0)
  require("mini.files").open(vim.uv.fs_stat(file) and file or vim.uv.cwd())
end, "Edit directory")
map({ "n", "x", "o" }, "<CR>", function()
  -- Keep <CR> native in quickfix, command-line window and similar buffers.
  if vim.bo.buftype ~= "" then
    return vim.api.nvim_feedkeys(vim.keycode("<CR>"), "n", false)
  end
  MiniJump2d.start(MiniJump2d.builtin_opts.single_character)
end, "Jump anywhere")
map({ "n", "t" }, "<C-/>", function()
  Snacks.terminal.toggle()
end, "Terminal")
map({ "n", "t" }, "<C-_>", function()
  Snacks.terminal.toggle()
end, "Terminal")
map("t", "<Esc><Esc>", "<C-\\><C-n>", "Leave terminal mode")

-- git
map("n", "<leader>gg", function()
  Snacks.lazygit()
end, "Lazygit")
map("n", "<leader>gl", pick("git_log"), "Log")
map("n", "<leader>gt", pick("git_status"), "Status")

-- language
map({ "n", "x" }, "<leader>lf", function()
  require("ak.plugins.format").format()
end, "Format")
map("n", "<leader>li", "<cmd>LangInfo<cr>", "Language status")
map("n", "<leader>lA", ":LangAdd ", "Add language", { silent = false })
map("n", "<leader>lr", "<cmd>lsp restart<cr>", "Restart language server")

-- toggles
local theme = require("ak.ui.theme")
map("n", "<leader>ub", theme.toggle_background, "Dark / light")
map("n", "<leader>ut", theme.toggle_transparency, "Transparency")
map("n", "<leader>uf", function()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify("Format on save " .. (vim.g.autoformat and "on" or "off"))
end, "Format on save")
map("n", "<leader>uh", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
end, "Inlay hints")
map("n", "<leader>ud", function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, "Diagnostics")
map("n", "<leader>uv", function()
  local lines = not vim.diagnostic.config().virtual_lines
  vim.diagnostic.config({
    virtual_lines = lines and { current_line = true } or false,
    virtual_text = not lines and { spacing = 3, prefix = "●", source = "if_many" } or false,
  })
end, "Diagnostic lines")
map("n", "<leader>uw", function()
  vim.wo.wrap = not vim.wo.wrap
end, "Wrap")
map("n", "<leader>uz", function()
  Snacks.zen()
end, "Zen mode")
map("n", "<leader>uu", function()
  vim.cmd.packadd("nvim.undotree")
  vim.cmd.Undotree()
end, "Undo tree")
