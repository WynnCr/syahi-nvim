local group = vim.api.nvim_create_augroup("ak.general", {})
local function on(event, opts)
  opts.group = group
  vim.api.nvim_create_autocmd(event, opts)
end

on("TextYankPost", {
  callback = function()
    vim.hl.on_yank({ timeout = 180 })
  end,
})

on({ "FocusGained", "TermClose", "TermLeave" }, {
  callback = function()
    if vim.fn.getcmdwintype() == "" and vim.bo.buftype ~= "nofile" then
      vim.cmd("checktime")
    end
  end,
})

on("VimResized", { command = "tabdo wincmd =" })

on("BufReadPost", {
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if
      vim.bo[ev.buf].filetype ~= "gitcommit"
      and mark[1] > 0
      and mark[1] <= vim.api.nvim_buf_line_count(ev.buf)
    then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

on("BufWritePre", {
  callback = function(ev)
    if ev.match:match("^%w%w+:[\\/][\\/]") then
      return
    end
    vim.fn.mkdir(vim.fn.fnamemodify(vim.uv.fs_realpath(ev.match) or ev.match, ":p:h"), "p")
  end,
})

on("FileType", {
  pattern = { "help", "qf", "checkhealth", "man", "nvim-undotree" },
  callback = function(ev)
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true })
  end,
})

on("FileType", {
  pattern = { "markdown", "mdx", "gitcommit", "text", "typst" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.spell = true
    vim.opt_local.spelllang = "en_us"
  end,
})

-- Relative numbers only where you are navigating.
on({ "InsertEnter", "WinLeave" }, {
  callback = function()
    if vim.wo.number then
      vim.wo.relativenumber = false
    end
  end,
})
on({ "InsertLeave", "WinEnter" }, {
  callback = function()
    if vim.wo.number and vim.fn.mode() ~= "i" then
      vim.wo.relativenumber = true
    end
  end,
})
