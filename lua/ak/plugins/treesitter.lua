-- Highlighting, folds and indent come on automatically for ANY language that
-- has a parser. Missing parsers are installed the first time a file is opened.
local M = {}
local ts = require("nvim-treesitter")

local pending, available = {}, nil

local function cli_ok()
  return vim.fn.executable("tree-sitter") == 1
end

local function is_available(lang)
  if not available then
    available = {}
    for _, name in ipairs(ts.get_available()) do
      available[name] = true
    end
  end
  return available[lang]
end

local function enable(buf, lang)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].filetype == "bigfile" then
    return false
  end
  if not vim.treesitter.language.add(lang) then
    return false
  end
  if not pcall(vim.treesitter.start, buf, lang) then
    return false
  end
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    -- A language server may already have supplied better folds.
    if not vim.wo[win][0].foldexpr:find("vim.lsp", 1, true) then
      vim.wo[win][0].foldmethod = "expr"
      vim.wo[win][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
    end
  end
  if vim.treesitter.query.get(lang, "indents") then
    vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end
  return true
end

--- Install parsers (async). Waits for the tree-sitter CLI if Mason is fetching it.
function M.install(langs, done)
  local todo = vim.tbl_filter(function(l)
    return is_available(l) and not pending[l] and not vim.list_contains(ts.get_installed("parsers"), l)
  end, langs)
  if #todo == 0 then
    return
  end
  if not cli_ok() then
    require("ak.lang.tools").ensure({ { "tree-sitter-cli", bin = "tree-sitter" } }, function()
      if cli_ok() then
        M.install(langs, done)
      end
    end)
    return
  end
  for _, l in ipairs(todo) do
    pending[l] = true
  end
  ts.install(todo, { summary = true }):await(vim.schedule_wrap(function(err)
    for _, l in ipairs(todo) do
      pending[l] = nil
    end
    if not err and done then
      done()
    end
  end))
end

-- Languages whose highlight queries take long enough to compile (once per
-- session) that it is worth putting the text on screen first.
local slow = { cpp = true }
local warm = {}

--- Show the file with Vim's regex syntax, then switch to tree-sitter.
local function enable_after_paint(buf, lang)
  local function later()
    vim.defer_fn(function()
      warm[lang] = enable(buf, lang) or warm[lang]
    end, 30)
  end
  if vim.v.vim_did_enter == 1 then
    later()
  else
    vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = later })
  end
end

local function attach(buf)
  if vim.bo[buf].buftype ~= "" then
    return
  end
  local ft = vim.bo[buf].filetype
  local lang = vim.treesitter.language.get_lang(ft)
  if not lang then
    return
  end
  local interactive = #vim.api.nvim_list_uis() > 0
  if slow[lang] and not warm[lang] and interactive and vim.treesitter.language.add(lang) then
    return enable_after_paint(buf, lang)
  end
  if enable(buf, lang) then
    return
  end
  if #vim.api.nvim_list_uis() > 0 then
    M.install({ lang }, function()
      enable(buf, lang)
    end)
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("ak.treesitter", {}),
  callback = function(ev)
    attach(ev.buf)
  end,
})

require("nvim-treesitter-textobjects").setup({
  select = { lookahead = true },
  move = { set_jumps = true },
})

local function map(lhs, mod, fn, query, desc, modes)
  vim.keymap.set(modes or { "n", "x", "o" }, lhs, function()
    require("nvim-treesitter-textobjects." .. mod)[fn](query, "textobjects")
  end, { desc = desc })
end
map("]f", "move", "goto_next_start", "@function.outer", "Next function")
map("[f", "move", "goto_previous_start", "@function.outer", "Previous function")
map("]F", "move", "goto_next_end", "@function.outer", "Next function end")
map("[F", "move", "goto_previous_end", "@function.outer", "Previous function end")
map("]k", "move", "goto_next_start", "@class.outer", "Next class")
map("[k", "move", "goto_previous_start", "@class.outer", "Previous class")
map("<leader>a", "swap", "swap_next", "@parameter.inner", "Swap argument forward", "n")
map("<leader>A", "swap", "swap_previous", "@parameter.inner", "Swap argument backward", "n")

return M
