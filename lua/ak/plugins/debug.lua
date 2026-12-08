-- nvim-dap, loaded on the first debug key. Adapters come from lang packs.
local M = {}
local pack = require("ak.pack")

M.setups = {} ---@type table<string, fun(dap: table)>
local applied = {}

local function apply()
  local dap = require("dap")
  for name, fn in pairs(M.setups) do
    if not applied[name] then
      applied[name] = true
      fn(dap)
    end
  end
end

local function load()
  pack.load({ "nvim-dap", "nvim-dap-view" }, function()
    require("dap-view").setup({ auto_toggle = true })
    for name, text in pairs({ Breakpoint = "●", BreakpointCondition = "◆", Stopped = "▶" }) do
      vim.fn.sign_define("Dap" .. name, {
        text = text,
        texthl = name == "Stopped" and "DapStopped" or "DapBreakpoint",
        linehl = name == "Stopped" and "DapStoppedLine" or "",
      })
    end
  end)
  apply()
  local dap = require("dap")
  -- Configurations from the project's .syahi.lua join the language ones.
  dap.providers.configs["ak.project"] = function(buf)
    return require("ak.tools.project").debug_configs(buf)
  end
  return dap
end

--- Shared codelldb setup for C, C++, Rust and Zig.
function M.codelldb(dap, filetypes, program)
  dap.adapters.codelldb = {
    type = "server",
    port = "${port}",
    executable = { command = "codelldb", args = { "--port", "${port}" } },
    -- A cold first start (right after a build) can take longer than the default 1.4 s.
    options = { max_retries = 60 },
  }
  for _, ft in ipairs(filetypes) do
    dap.configurations[ft] = {
      {
        name = "Launch executable",
        type = "codelldb",
        request = "launch",
        program = function()
          return vim.fn.input({ prompt = "Executable: ", default = program(), completion = "file" })
        end,
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
      {
        name = "Launch with arguments",
        type = "codelldb",
        request = "launch",
        program = function()
          return vim.fn.input({ prompt = "Executable: ", default = program(), completion = "file" })
        end,
        args = function()
          return vim.split(vim.fn.input("Arguments: "), " ", { trimempty = true })
        end,
        cwd = "${workspaceFolder}",
      },
      { name = "Attach to process", type = "codelldb", request = "attach", pid = "${command:pickProcess}" },
    }
  end
end

local function key(lhs, fn, desc)
  vim.keymap.set("n", lhs, function()
    fn(load())
  end, { desc = desc })
end
key("<leader>db", function(d)
  d.toggle_breakpoint()
end, "Toggle breakpoint")
key("<leader>dB", function(d)
  d.set_breakpoint(vim.fn.input("Condition: "))
end, "Conditional breakpoint")
key("<leader>dc", function(d)
  -- A new session builds first, so you never debug a stale binary.
  if d.session() then
    return d.continue()
  end
  require("ak.tools.run").build_then(function()
    d.continue()
  end)
end, "Build, start / continue")
key("<leader>do", function(d)
  d.step_over()
end, "Step over")
key("<leader>di", function(d)
  d.step_into()
end, "Step into")
key("<leader>dO", function(d)
  d.step_out()
end, "Step out")
key("<leader>dr", function(d)
  d.run_last()
end, "Run last")
key("<leader>dq", function(d)
  d.terminate()
end, "Terminate")
key("<leader>du", function()
  require("dap-view").toggle()
end, "Toggle debug view")
key("<leader>de", function()
  require("dap.ui.widgets").hover()
end, "Evaluate under cursor")

return M
