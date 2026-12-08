-- Language engine. One file in lua/langs/ describes everything about a language:
-- parsers, servers, tools, formatters, linters, indent, run tasks and debugger.
-- See docs/LANGUAGES.md. Add one at runtime with :LangAdd <name>.

local tools = require("ak.lang.tools")
local format = require("ak.plugins.format")
local treesitter = require("ak.plugins.treesitter")
local debugger = require("ak.plugins.debug")

local M = {}
M.packs = {} ---@type table<string, table>
M.by_ft = {} ---@type table<string, table>

local config_dir = vim.fn.stdpath("config")
local hinted = {}

local function server_binary(name, cfg)
  if cfg.bin then
    return cfg.bin
  end
  local cmd = cfg.cmd or (vim.lsp.config[name] or {}).cmd
  return type(cmd) == "table" and cmd[1] or nil
end

--- Enable every server of a pack whose binary exists.
local function enable_servers(pack)
  for name, cfg in pairs(pack.servers or {}) do
    local bin = server_binary(name, cfg)
    local path = bin and tools.resolve(bin)
    -- `requires` names the toolchain a server cannot work without.
    local usable = (not bin or path) and (not cfg.requires or vim.fn.executable(cfg.requires) == 1)
    if usable and not vim.lsp.is_enabled(name) then
      local cmd = cfg.cmd or (vim.lsp.config[name] or {}).cmd
      if path and path ~= bin and type(cmd) == "table" then
        vim.lsp.config(name, { cmd = vim.list_extend({ path }, cmd, 2) })
      end
      vim.lsp.enable(name)
    end
  end
end

local function register(name, pack)
  pack.name = name
  M.packs[name] = pack
  for _, ft in ipairs(pack.filetypes or {}) do
    M.by_ft[ft] = pack
  end

  for server, cfg in pairs(pack.servers or {}) do
    local clean = vim.deepcopy(cfg)
    clean.bin, clean.requires = nil, nil
    if next(clean) then
      vim.lsp.config(server, clean)
    end
  end
  for ft, list in pairs(pack.formatters or {}) do
    format.formatters_by_ft[ft] = list
  end
  for fname, spec in pairs(pack.formatter_config or {}) do
    format.formatters[fname] = spec
  end
  for ft, list in pairs(pack.linters or {}) do
    format.linters_by_ft[ft] = list
  end
  if pack.dap then
    debugger.setups[name] = function(dap)
      pack.dap(dap, debugger)
    end
  end
  if pack.setup then
    pack.setup()
  end
end

local function load_file(path)
  local ok, pack = pcall(dofile, path)
  if not ok or type(pack) ~= "table" then
    vim.schedule(function()
      vim.notify(("Broken language pack %s:\n%s"):format(path, tostring(pack)), vim.log.levels.ERROR)
    end)
    return nil
  end
  return pack
end

-- Commands that run a single file, for languages that have an interpreter.
local interpreters = {
  php = { "php", "php {file}" },
  ruby = { "ruby", "ruby {file}" },
  perl = { "perl", "perl {file}" },
  python = { "python3", "python3 {file}" },
  lua = { "lua", "lua {file}" },
  julia = { "julia", "julia {file}" },
  elixir = { "elixir", "elixir {file}" },
  dart = { "dart", "dart run {file}" },
  r = { "Rscript", "Rscript {file}" },
  haskell = { "runghc", "runghc {file}" },
  ocaml = { "ocaml", "ocaml {file}" },
  nim = { "nim", "nim r {file}" },
  swift = { "swift", "swift {file}" },
  java = { "java", "java {file}" },
  javascript = { "node", "node {file}" },
  typescript = { "tsx", "tsx {file}" },
  sh = { "sh", "sh {file}" },
  bash = { "bash", "bash {file}" },
  zsh = { "zsh", "zsh {file}" },
  fish = { "fish", "fish {file}" },
  nu = { "nu", "nu {file}" },
}

local function name_of(path)
  return vim.fn.fnamemodify(path, ":t:r")
end

--- Packs shipped in catalog/ but not enabled.
local function catalog()
  local out = {}
  for _, path in ipairs(vim.fn.glob(config_dir .. "/catalog/*.lua", true, true)) do
    out[name_of(path)] = path
  end
  return out
end

local function apply_buffer(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
    return
  end
  local ft = vim.bo[buf].filetype
  local pack = M.by_ft[ft]
  local interactive = #vim.api.nvim_list_uis() > 0

  if not pack then
    if interactive and ft ~= "" and not hinted[ft] then
      hinted[ft] = true
      for name, path in pairs(catalog()) do
        local p = load_file(path)
        if p and vim.list_contains(p.filetypes or {}, ft) then
          vim.notify(("Support for %s is available: :LangAdd %s"):format(ft, name))
          break
        end
      end
    end
    return
  end

  -- Per-filetype indentation etc. Applied after runtime ftplugins.
  for key, value in pairs((pack.options or {})[ft] or {}) do
    vim.bo[buf][key] = value
  end

  if interactive and not pack._ensured then
    pack._ensured = true
    tools.ensure(pack.tools or {}, function()
      enable_servers(pack)
    end)
    treesitter.install(pack.parsers or {})
  end
end

function M.sync()
  tools.reset()
  for _, pack in pairs(M.packs) do
    tools.ensure(pack.tools or {}, function()
      enable_servers(pack)
    end)
    treesitter.install(pack.parsers or {})
    enable_servers(pack)
  end
end

-- Switching packs on and off ---------------------------------------------------

--- Switch a pack off in the running editor: servers stop, tables are cleared.
local function deactivate(name)
  local pack = M.packs[name]
  if not pack then
    return
  end
  for server in pairs(pack.servers or {}) do
    if vim.lsp.is_enabled(server) then
      vim.lsp.enable(server, false)
    end
  end
  format.forget(pack)
  debugger.setups[name] = nil
  for ft, p in pairs(M.by_ft) do
    if p == pack then
      M.by_ft[ft] = nil
    end
  end
  M.packs[name] = nil
end

local function activate(name, verb)
  local path = ("%s/lua/langs/%s.lua"):format(config_dir, name)
  local pack = load_file(path)
  if not pack then
    return
  end
  register(name, pack)
  format.refresh()
  enable_servers(pack)
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and M.by_ft[vim.bo[buf].filetype] == pack then
      apply_buffer(buf)
    end
  end
  vim.notify(("Language '%s' %s"):format(name, verb or "is active"))
end

--- Re-read lua/langs/<name>.lua after it was edited.
local function reload(name)
  deactivate(name)
  activate(name, "reloaded")
end

function M.remove(name)
  if not M.packs[name] then
    return vim.notify("No such language pack: " .. name, vim.log.levels.WARN)
  end
  if vim.fn.confirm(("Remove language %s? Its pack file is deleted."):format(name), "&Yes\n&No", 2) ~= 1 then
    return
  end
  deactivate(name)
  vim.fn.delete(("%s/lua/langs/%s.lua"):format(config_dir, name))
  vim.notify(
    ("Language '%s' removed (:LangAdd %s brings it back from the catalog, if it has one)"):format(name, name)
  )
end

-- Adding languages ------------------------------------------------------------

local function write_pack(name, text)
  local dir = config_dir .. "/lua/langs"
  vim.fn.mkdir(dir, "p")
  local path = ("%s/%s.lua"):format(dir, name)
  if vim.fn.writefile(vim.split(text, "\n"), path) ~= 0 then
    return vim.notify("Could not write " .. path, vim.log.levels.ERROR)
  end
  activate(name)
end

local function servers_for(ft)
  local found = {}
  for _, path in ipairs(vim.api.nvim_get_runtime_file("lsp/*.lua", true)) do
    local ok, cfg = pcall(dofile, path)
    if ok and type(cfg) == "table" and vim.list_contains(cfg.filetypes or {}, ft) then
      found[name_of(path)] = true
    end
  end
  local list = vim.tbl_keys(found)
  table.sort(list)
  return list
end

--- Build a new pack from nvim-lspconfig, the Mason registry and conform.
local function scaffold(name)
  local registry = tools.mason()
  registry.refresh(vim.schedule_wrap(function()
    local specs = registry.get_all_package_specs()
    local by_server, formatters = {}, {}
    require("ak.pack").load("conform.nvim")
    for _, spec in ipairs(specs) do
      local server = vim.tbl_get(spec, "neovim", "lspconfig")
      if server then
        by_server[server] = spec.name
      end
      if vim.list_contains(spec.categories or {}, "Formatter") then
        for _, language in ipairs(spec.languages or {}) do
          if
            language:lower() == name:lower()
            and #vim.api.nvim_get_runtime_file("lua/conform/formatters/" .. spec.name .. ".lua", false) > 0
          then
            formatters[#formatters + 1] = spec.name
          end
        end
      end
    end

    local servers = servers_for(name)
    -- Servers installable by Mason come first.
    table.sort(servers, function(a, b)
      if (by_server[a] ~= nil) ~= (by_server[b] ~= nil) then
        return by_server[a] ~= nil
      end
      return a < b
    end)

    local function finish(server, formatter)
      -- Indentation: what the buffer you ran :LangAdd from uses, else a reminder.
      local options
      if vim.bo.filetype == name then
        options = ("  options = { [%q] = { shiftwidth = %d, tabstop = %d, expandtab = %s } },"):format(
          name,
          vim.fn.shiftwidth(),
          vim.bo.tabstop,
          tostring(vim.bo.expandtab)
        )
      end
      local interpreter = interpreters[name]
      local run
      if interpreter and vim.fn.executable(interpreter[1]) == 1 then
        run = ("  run = { [%q] = { run = %q } },"):format(name, interpreter[2])
      end
      local lines = {
        "-- Generated by :LangAdd. Edit freely; see docs/LANGUAGES.md.",
        "return {",
        ("  filetypes = { %q },"):format(name),
        ("  parsers = { %q },"):format(vim.treesitter.language.get_lang(name) or name),
      }
      local wanted = {}
      if server then
        lines[#lines + 1] = ("  servers = { [%q] = {} },"):format(server)
        local pkg = by_server[server]
        local cmd = (vim.lsp.config[server] or {}).cmd
        if pkg then
          local bin = type(cmd) == "table" and cmd[1] or pkg
          wanted[#wanted + 1] = ("{ %q, bin = %q }"):format(pkg, bin)
        end
      end
      if formatter then
        wanted[#wanted + 1] = ("%q"):format(formatter)
        lines[#lines + 1] = ("  formatters = { [%q] = { %q } },"):format(name, formatter)
      end
      lines[#lines + 1] = ("  tools = { %s },"):format(table.concat(wanted, ", "))
      lines[#lines + 1] = options
        or ("  -- options = { [%q] = { shiftwidth = 2, expandtab = true } },"):format(name)
      lines[#lines + 1] = run
        or ('  -- run = { [%q] = { run = "<command> {file}", build = "...", test = "..." } },'):format(name)
      lines[#lines + 1] = '  -- sample = "minimal valid file",  -- used by :SyahiCheck'
      lines[#lines + 1] = "}"
      write_pack(name, table.concat(lines, "\n"))
    end

    local function pick(items, prompt, next_step)
      if #items == 0 then
        return next_step(nil)
      end
      local choices = vim.list_extend(vim.list_slice(items), { "(none)" })
      vim.ui.select(choices, { prompt = prompt }, function(choice)
        if choice == nil then
          return
        end -- cancelled
        next_step(choice ~= "(none)" and choice or nil)
      end)
    end

    pick(servers, "Language server for " .. name, function(server)
      pick(formatters, "Formatter for " .. name, function(formatter)
        finish(server, formatter)
      end)
    end)
  end))
end

function M.add(name)
  if not name or name == "" then
    name = vim.bo.filetype
  end
  if not name:match("^[%w_%-%.]+$") then
    return vim.notify("Usage: :LangAdd <name or filetype>", vim.log.levels.WARN)
  end
  local existing = M.packs[name] or M.by_ft[name]
  if existing then
    return vim.notify(("Already enabled in lua/langs/%s.lua"):format(existing.name))
  end
  local entries = catalog()
  local source = entries[name]
  if not source then
    for entry, path in pairs(entries) do
      local p = load_file(path)
      if p and vim.list_contains(p.filetypes or {}, name) then
        name, source = entry, path
      end
    end
  end
  if source then
    return write_pack(name, table.concat(vim.fn.readfile(source), "\n"))
  end
  scaffold(name)
end

-- Report ----------------------------------------------------------------------

function M.info()
  local installed = {}
  for _, p in ipairs(require("nvim-treesitter").get_installed("parsers")) do
    installed[p] = true
  end
  local current = M.by_ft[vim.bo.filetype]
  local lines, marks = {}, {}
  local function mark(ok, text)
    return (ok and "● " or "○ ") .. text
  end

  local names = vim.tbl_keys(M.packs)
  table.sort(names)
  for _, name in ipairs(names) do
    local pack = M.packs[name]
    lines[#lines + 1] = " " .. name .. (pack == current and "  ← current buffer" or "")
    marks[#marks + 1] = { #lines - 1, "Title" }
    local parsers = vim.tbl_map(function(p)
      return mark(installed[p] or #vim.api.nvim_get_runtime_file("parser/" .. p .. ".so", false) > 0, p)
    end, pack.parsers or {})
    local wanted = vim.tbl_map(function(t)
      t = tools.normalize(vim.deepcopy(t))
      return mark(tools.present(t), t.bin)
    end, pack.tools or {})
    lines[#lines + 1] = "   parsers  " .. table.concat(parsers, "  ")
    lines[#lines + 1] = "   tools    " .. table.concat(wanted, "  ")
    lines[#lines + 1] = ""
  end
  local available = vim.tbl_filter(function(n)
    return not M.packs[n]
  end, vim.tbl_keys(catalog()))
  table.sort(available)
  lines[#lines + 1] = " Ready to add (:LangAdd <name>)"
  marks[#marks + 1] = { #lines - 1, "Title" }
  lines[#lines + 1] = "   " .. table.concat(available, "  ")
  lines[#lines + 1] = ""
  lines[#lines + 1] = " ● ready   ○ missing (:LangSync to fetch)   q close"
  marks[#marks + 1] = { #lines - 1, "Comment" }

  local width = 60
  for _, l in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(l) + 2)
  end
  width = math.min(width, vim.o.columns - 4)
  local height = math.min(#lines, vim.o.lines - 6)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local ns = vim.api.nvim_create_namespace("ak.langinfo")
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m[1], 0, { line_hl_group = m[2] })
  end
  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    title = " languages ",
    title_pos = "center",
  })
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf })
  end
end

function M.setup()
  for _, path in ipairs(vim.api.nvim_get_runtime_file("lua/langs/*.lua", true)) do
    local pack = load_file(path)
    if pack then
      register(name_of(path), pack)
    end
  end

  -- Saving a pack applies it at once, no restart needed.
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("ak.lang.reload", {}),
    -- Dotfile managers symlink the config, so compare real paths.
    pattern = "*/lua/langs/*.lua",
    callback = function(ev)
      local here = vim.uv.fs_realpath(vim.fs.dirname(ev.file))
      if here ~= vim.uv.fs_realpath(config_dir .. "/lua/langs") then
        return
      end
      local name = name_of(ev.file)
      if M.packs[name] then
        reload(name)
      end
    end,
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("ak.lang", {}),
    callback = function(ev)
      apply_buffer(ev.buf)
    end,
  })

  -- Resolve server binaries only when a file of that language is opened.
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("ak.lang.lsp", {}),
    callback = function(ev)
      local pack = M.by_ft[ev.match]
      if pack and not pack._enabled then
        pack._enabled = true
        local enable = vim.schedule_wrap(function()
          enable_servers(pack)
        end)
        -- vim.lsp.enable() only attaches to already-open buffers after startup,
        -- so a file named on the command line has to wait for VimEnter.
        if vim.v.vim_did_enter == 1 then
          enable()
        else
          vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = enable })
        end
      end
    end,
  })

  local command = vim.api.nvim_create_user_command
  local function complete(source)
    return function(lead)
      return vim.tbl_filter(function(n)
        return vim.startswith(n, lead)
      end, vim.tbl_keys(source()))
    end
  end
  local active = function()
    return M.packs
  end

  command("LangAdd", function(a)
    M.add(a.args)
  end, { nargs = "?", complete = complete(catalog), desc = "Add language support" })
  command("LangInfo", M.info, { desc = "Language support status" })
  command("LangSync", M.sync, { desc = "Install every missing tool and parser" })
  command("LangEdit", function(a)
    local pack = M.packs[a.args] or M.by_ft[a.args ~= "" and a.args or vim.bo.filetype]
    if not pack then
      return vim.notify("No such language pack", vim.log.levels.WARN)
    end
    vim.cmd.edit(vim.fn.fnameescape(("%s/lua/langs/%s.lua"):format(config_dir, pack.name)))
  end, { nargs = "?", complete = complete(active) })
  command("LangRemove", function(a)
    M.remove(a.args)
  end, { nargs = 1, complete = complete(active), desc = "Remove a language pack" })
end

return M
