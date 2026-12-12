local ns = vim.api.nvim_create_namespace("ak.niri")

local function validate(buf)
  local file = vim.api.nvim_buf_get_name(buf)
  if vim.fn.executable("niri") == 0 or not file:match("/niri/.*%.kdl$") then
    return
  end
  local main = vim.fs.find("config.kdl", { upward = true, path = vim.fs.dirname(file) })[1] or file
  vim.system(
    { "niri", "validate", "-c", main },
    { text = true },
    vim.schedule_wrap(function(res)
      if not vim.api.nvim_buf_is_valid(buf) then
        return
      end
      local items = {}
      if res.code ~= 0 then
        local out = ((res.stderr or "") .. (res.stdout or "")):gsub("\27%[[%d;]*m", "")
        local where, line, col = out:match("%[([^%]\n]-):(%d+):(%d+)%]")
        local here = where and vim.fs.basename(where) == vim.fs.basename(file)
        items[1] = {
          lnum = here and tonumber(line) - 1 or 0,
          col = here and tonumber(col) - 1 or 0,
          message = vim.trim(out),
          severity = vim.diagnostic.severity.ERROR,
          source = "niri",
        }
      end
      vim.diagnostic.set(ns, buf, items)
    end)
  )
end

return {
  filetypes = { "kdl" },
  parsers = { "kdl" },
  tools = { "kdlfmt", { "kdl-lsp", mason = false } },
  servers = { kdl_lsp = {} },
  formatters = { kdl = { "kdlfmt" } },
  formatter_config = {
    kdlfmt = {
      args = function(_, ctx)
        local text = table.concat(vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, false), "\n")
        local v2 = text:find("#true")
          or text:find("#false")
          or text:find("#null")
          or text:find("/- kdl-version 2", 1, true)
        return { "format", "--kdl-version", v2 and "v2" or "v1", "-" }
      end,
    },
  },
  options = { kdl = { shiftwidth = 4, tabstop = 4, commentstring = "// %s" } },
  setup = function()
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
      group = vim.api.nvim_create_augroup("ak.niri", {}),
      pattern = "*.kdl",
      callback = function(ev)
        validate(ev.buf)
      end,
    })
  end,
}
