-- :CompileDb gives clangd the real compiler flags of a project.
-- clangd finds compile_commands.json in the project root or its build/ folder
-- (and compile_flags.txt beside the sources), so there is nothing to link.
local M = {}

local function exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

--- Folder holding the project's build description, or nil.
local function project_root(from)
  return vim.fs.root(
    from,
    { "CMakeLists.txt", "meson.build", "Makefile", "compile_commands.json", "compile_flags.txt" }
  )
end

--- Where clangd would find flags for this file today.
function M.find(from)
  for dir in vim.fs.parents(from) do
    for _, rel in ipairs({ "compile_commands.json", "build/compile_commands.json", "compile_flags.txt" }) do
      if exists(dir .. "/" .. rel) then
        return dir .. "/" .. rel
      end
    end
  end
end

local function restart_clangd()
  if #vim.lsp.get_clients({ name = "clangd" }) > 0 then
    vim.cmd("lsp restart clangd")
  end
end

--- compile_flags.txt for projects with no generator: good enough for clangd.
local function write_flags(root, ft)
  local flags = { ft == "c" and "-std=c23" or "-std=c++23", "-Wall", "-Wextra" }
  for _, inc in ipairs({ "include", "src", "inc", "lib" }) do
    if vim.fn.isdirectory(root .. "/" .. inc) == 1 then
      flags[#flags + 1] = "-I" .. inc
    end
  end
  vim.fn.writefile(flags, root .. "/compile_flags.txt")
  vim.notify("Wrote compile_flags.txt (" .. table.concat(flags, " ") .. "). Edit it to match your build.")
  restart_clangd()
end

function M.generate()
  local file = vim.api.nvim_buf_get_name(0)
  local from = file ~= "" and file or vim.uv.cwd()
  local root = project_root(from)
  if not root then
    return vim.notify("No CMakeLists.txt, meson.build or Makefile found above this file", vim.log.levels.WARN)
  end
  local run = require("ak.tools.run")
  local done = function()
    restart_clangd()
  end
  if exists(root .. "/CMakeLists.txt") then
    local ninja = vim.fn.executable("ninja") == 1 and not exists(root .. "/build/CMakeCache.txt")
    run.exec(
      "CMake configure",
      ("cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON%s"):format(ninja and " -G Ninja" or ""),
      root,
      nil,
      done
    )
  elseif exists(root .. "/meson.build") then
    local setup = exists(root .. "/build/meson-private") and "meson setup --reconfigure build"
      or "meson setup build"
    run.exec("Meson setup", setup, root, nil, function()
      -- meson writes the database into build/, where clangd looks.
      done()
    end)
  elseif exists(root .. "/Makefile") then
    if vim.fn.executable("bear") == 1 then
      run.exec("bear make", "bear -- make -B -j", root, nil, done)
    else
      vim.notify(
        "`bear` is not installed, so a simpler compile_flags.txt is written instead",
        vim.log.levels.INFO
      )
      write_flags(root, vim.bo.filetype)
    end
  else
    write_flags(root, vim.bo.filetype)
  end
end

function M.setup()
  vim.api.nvim_create_user_command(
    "CompileDb",
    M.generate,
    { desc = "Generate compile_commands.json for clangd" }
  )
  vim.keymap.set("n", "<leader>lb", M.generate, { desc = "Compile database" })

  -- One hint per project when clangd has no flags to work with.
  local hinted = {}
  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("ak.compiledb", {}),
    callback = function(ev)
      local client = vim.lsp.get_client_by_id(ev.data.client_id)
      if not client or client.name ~= "clangd" then
        return
      end
      local file = vim.api.nvim_buf_get_name(ev.buf)
      local root = file ~= "" and project_root(file)
      if not root or hinted[root] or M.find(file) then
        return
      end
      hinted[root] = true
      vim.notify(
        "clangd has no compile_commands.json for this project: :CompileDb (<leader>lb)",
        vim.log.levels.INFO
      )
    end,
  })
end

return M
