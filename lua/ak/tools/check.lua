-- :SyahiCheck opens a small sample file for every language pack and reports what
-- works: parser, highlighting, language server, formatter. Run it after an
-- update or on a new machine. A pack may carry `sample = "..."` (and optionally
-- `sample_ext`) so its own language is checked too.
local M = {}

local samples = {
  c = { "c", '#include <stdio.h>\nint main(void) {\n  puts("hi");\n  return 0;\n}\n' },
  cpp = { "cpp", '#include <cstdio>\nint main() {\n  std::puts("hi");\n}\n' },
  go = { "go", "package main\n\nfunc main() {}\n" },
  zig = { "zig", "pub fn main() void {}\n" },
  rust = { "rs", "fn main() {}\n" },
  json = { "json", '{\n  "name": "x",\n  "list": [1, 2]\n}\n' },
  toml = { "toml", '[package]\nname = "x"\nversion = "0.1.0"\n' },
  kdl = { "kdl", 'node "arg" {\n  child 1\n}\n' },
  lua = { "lua", "local x = 1\nreturn x\n" },
}

local WAIT_MS = 10000

---@class ak.CheckRow
---@field name string
---@field cells string[]

local function glyph(ok)
  return ok and "●" or "○"
end

--- Check one language. `done(row)` is called when finished.
local function check(pack, ft, dir, done)
  local sample = (pack.sample and ft == pack.filetypes[1]) and { pack.sample_ext or ft, pack.sample }
    or samples[ft]
  if not sample then
    return done({ name = ft, note = 'no sample (add `sample = "..."` to the pack)' })
  end

  local path = ("%s/%s.%s"):format(dir, ft, sample[1])
  vim.fn.writefile(vim.split(sample[2], "\n", { trimempty = false }), path)
  local buf = vim.fn.bufadd(path)
  vim.bo[buf].buflisted = false
  vim.fn.bufload(buf)
  vim.bo[buf].filetype = ft

  local row = { name = ft, cells = {} }
  local function add(ok, label)
    row.cells[#row.cells + 1] = glyph(ok) .. " " .. label
    row[label] = ok
  end

  local parser = vim.treesitter.language.get_lang(ft) or ft
  local loaded, res = pcall(vim.treesitter.language.add, parser)
  add(loaded and res ~= false, "parser")

  -- Wait for servers to attach (if the pack has any), then finish with the formatter.
  local wants_server = next(pack.servers or {}) ~= nil
  local started = vim.uv.now()
  local timer = assert(vim.uv.new_timer())
  timer:start(
    200,
    200,
    vim.schedule_wrap(function()
      local clients = vim.lsp.get_clients({ bufnr = buf })
      local waited = vim.uv.now() - started
      if wants_server and #clients == 0 and waited < WAIT_MS then
        return
      end
      timer:stop()
      timer:close()

      add(vim.treesitter.highlighter.active[buf] ~= nil, "highlight")
      if wants_server then
        local names = vim.tbl_map(function(c)
          return c.name
        end, clients)
        row.cells[#row.cells + 1] = glyph(#clients > 0)
          .. " server"
          .. (#names > 0 and " " .. table.concat(names, ",") or "")
        row.server = #clients > 0
      end

      local c = require("ak.plugins.format").conform()
      local names = vim.tbl_map(function(f)
        return f.name
      end, c.list_formatters(buf))
      if next(pack.formatters or {}) then
        local ok = #names > 0
        if ok then
          local err
          ok, err = pcall(
            c.format,
            { bufnr = buf, async = false, timeout_ms = 6000, lsp_format = "never", quiet = true }
          )
          ok = ok and err ~= false
        end
        row.cells[#row.cells + 1] = glyph(ok)
          .. " format"
          .. (#names > 0 and " " .. table.concat(names, ",") or "")
        row.format = ok
      end

      pcall(vim.api.nvim_buf_delete, buf, { force = true })
      done(row)
    end)
  )
end

local function show(lines, failed)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local width = 40
  for _, l in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(l) + 2)
  end
  width = math.min(width, vim.o.columns - 4)
  local height = math.min(#lines, vim.o.lines - 6)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    title = failed == 0 and " check · all good " or (" check · %d to fix "):format(failed),
    title_pos = "center",
  })
  vim.wo[win].wrap = false
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf })
  end
end

function M.run()
  local packs = vim.tbl_values(require("ak.lang").packs)
  table.sort(packs, function(a, b)
    return a.name < b.name
  end)
  local dir = vim.fn.stdpath("cache") .. "/check"
  vim.fn.delete(dir, "rf")
  vim.fn.mkdir(dir, "p")
  require("ak.plugins.format").conform()
  vim.notify(("Checking %d languages…"):format(#packs))

  -- One check per filetype, so `c` and `cpp` are both covered.
  local jobs = {}
  for _, pack in ipairs(packs) do
    for i, ft in ipairs(pack.filetypes) do
      -- Side filetypes (gomod, jsonc, ...) only count when they have a sample.
      if i == 1 or samples[ft] then
        jobs[#jobs + 1] = { pack = pack, ft = ft }
      end
    end
  end
  local rows = {}
  local function step(i)
    if i > #jobs then
      vim.fn.delete(dir, "rf")
      local lines, failed = {}, 0
      for _, r in ipairs(rows) do
        local bad = r.parser == false or r.highlight == false or r.server == false or r.format == false
        failed = failed + (bad and 1 or 0)
        lines[#lines + 1] = (" %-8s %s"):format(r.name, r.note or table.concat(r.cells, "   "))
      end
      lines[#lines + 1] = ""
      lines[#lines + 1] =
        " ● works   ○ missing: :LangSync installs tools, :LangInfo shows details   q close"
      return show(lines, failed)
    end
    check(jobs[i].pack, jobs[i].ft, dir, function(row)
      rows[#rows + 1] = row
      step(i + 1)
    end)
  end
  step(1)
end

function M.setup()
  vim.api.nvim_create_user_command("SyahiCheck", M.run, { desc = "Test every language end to end" })
end

return M
