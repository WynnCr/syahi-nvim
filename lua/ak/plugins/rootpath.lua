-- blink.cmp source: paths written relative to the project root, with no leading
-- `./` (`src/`, `assets/img/`). That is how CMake, Cargo.toml, niri's KDL and
-- most project files spell them. `./`, `../`, `~/` and `/` belong to the path source.
local M = {}

local Folder, File = 19, 17

function M.new()
  return setmetatable({}, { __index = M })
end

function M:get_trigger_characters()
  return { "/" }
end

local function root_of(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return vim.fs.root(name ~= "" and name or vim.uv.cwd(), { ".git", ".syahi.lua" }) or vim.uv.cwd()
end

function M:get_completions(ctx, callback)
  local empty = { items = {}, is_incomplete_forward = false, is_incomplete_backward = false }
  local col = ctx.cursor[2]
  local before = ctx.line:sub(1, col)
  -- The path token under the cursor: no spaces or quotes, at least one slash.
  local token = before:match("[^%s\"'`=(),;<>|]+$") or ""
  local dir, partial = token:match("^(.*)/([^/]*)$")
  if not dir or dir == "" then
    return callback(empty)
  end
  if dir:match("^[%./~$]") or dir:find("://", 1, true) or dir:match("^%a:") then
    return callback(empty)
  end

  local base = root_of(ctx.bufnr) .. "/" .. dir
  local items = {}
  for name, kind in vim.fs.dir(base) do
    if name:sub(1, 1) ~= "." or partial:sub(1, 1) == "." then
      local is_dir = kind == "directory"
        or (kind == "link" and (vim.uv.fs_stat(base .. "/" .. name) or {}).type == "directory")
      items[#items + 1] = {
        label = is_dir and name .. "/" or name,
        kind = is_dir and Folder or File,
        filterText = name,
        sortText = (is_dir and "0" or "1") .. name,
        textEdit = {
          newText = name,
          range = {
            start = { line = ctx.cursor[1] - 1, character = col - #partial },
            ["end"] = { line = ctx.cursor[1] - 1, character = col },
          },
        },
      }
    end
  end
  callback({ items = items, is_incomplete_forward = true, is_incomplete_backward = true })
end

return M
