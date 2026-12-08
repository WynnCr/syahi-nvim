-- Git beyond gitsigns: conflict resolution, commit editing, remote links and a
-- small :Git command. Hunks live in plugins/git.lua, pickers in keymaps.lua.
local M = {}

local ns = vim.api.nvim_create_namespace("ak.conflicts")

-- Conflict regions -----------------------------------------------------------

---@class ak.Conflict
---@field ours integer  line of <<<<<<<
---@field base? integer line of ||||||| (diff3)
---@field mid integer   line of =======
---@field theirs integer line of >>>>>>>

--- All conflicts in a buffer, 1-based lines.
---@return ak.Conflict[]
function M.scan(buf)
  local found, cur = {}, nil
  for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    if line:find("^<<<<<<<") then
      cur = { ours = i }
    elseif cur and line:find("^|||||||") then
      cur.base = i
    elseif cur and line:find("^=======$") then
      cur.mid = i
    elseif cur and cur.mid and line:find("^>>>>>>>") then
      cur.theirs = i
      found[#found + 1] = cur
      cur = nil
    end
  end
  return found
end

local function paint(buf)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local list = M.scan(buf)
  vim.b[buf].ak_conflicts = #list
  local function band(from, to, group)
    for l = from, to do
      vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, { line_hl_group = group, priority = 90 })
    end
  end
  for _, c in ipairs(list) do
    band(c.ours + 1, (c.base or c.mid) - 1, "ConflictOurs")
    if c.base then
      band(c.base + 1, c.mid - 1, "ConflictBase")
    end
    band(c.mid + 1, c.theirs - 1, "ConflictTheirs")
    band(c.ours, c.ours, "ConflictMarker")
    if c.base then
      band(c.base, c.base, "ConflictMarker")
    end
    band(c.mid, c.mid, "ConflictMarker")
    band(c.theirs, c.theirs, "ConflictMarker")
  end
  return #list
end

--- The conflict under the cursor, if any.
local function at_cursor(buf)
  local row = vim.api.nvim_win_get_cursor(0)[1]
  for _, c in ipairs(M.scan(buf)) do
    if row >= c.ours and row <= c.theirs then
      return c
    end
  end
end

---@param which "ours"|"theirs"|"both"|"none"|"base"
function M.choose(which)
  local buf = vim.api.nvim_get_current_buf()
  local c = at_cursor(buf)
  if not c then
    return vim.notify("No conflict under the cursor", vim.log.levels.INFO)
  end
  local function get(a, b)
    return vim.api.nvim_buf_get_lines(buf, a, b, false)
  end
  local ours = get(c.ours, (c.base or c.mid) - 1)
  local theirs = get(c.mid, c.theirs - 1)
  local keep = {}
  if which == "ours" then
    keep = ours
  elseif which == "theirs" then
    keep = theirs
  elseif which == "both" then
    keep = vim.list_extend(vim.deepcopy(ours), theirs)
  elseif which == "base" then
    keep = c.base and get(c.base, c.mid - 1) or {}
  end
  vim.api.nvim_buf_set_lines(buf, c.ours - 1, c.theirs, false, keep)
  vim.api.nvim_win_set_cursor(0, { math.max(1, math.min(c.ours, vim.api.nvim_buf_line_count(buf))), 0 })
  paint(buf)
end

function M.jump(dir)
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local list = M.scan(buf)
  if #list == 0 then
    return vim.notify("No conflicts in this file", vim.log.levels.INFO)
  end
  local target
  if dir > 0 then
    for _, c in ipairs(list) do
      if c.ours > row then
        target = c
        break
      end
    end
    target = target or list[1]
  else
    for i = #list, 1, -1 do
      if list[i].ours < row then
        target = list[i]
        break
      end
    end
    target = target or list[#list]
  end
  vim.cmd("normal! m'")
  vim.api.nvim_win_set_cursor(0, { target.ours, 0 })
end

local function attach_conflicts(buf)
  if vim.bo[buf].buftype ~= "" or not vim.api.nvim_buf_is_loaded(buf) then
    return
  end
  if paint(buf) == 0 then
    return
  end
  local function map(lhs, fn, desc)
    vim.keymap.set("n", lhs, fn, { buffer = buf, desc = desc })
  end
  map("]x", function()
    M.jump(1)
  end, "Next conflict")
  map("[x", function()
    M.jump(-1)
  end, "Previous conflict")
  for key, which in pairs({ o = "ours", t = "theirs", b = "both", n = "none", B = "base" }) do
    map("<leader>gx" .. key, function()
      M.choose(which)
    end, "Keep " .. which)
  end
  if not vim.b[buf].ak_conflict_notified then
    vim.b[buf].ak_conflict_notified = true
    vim.notify(
      ("%d merge conflict%s: ]x / [x to move, <leader>gx to resolve"):format(
        vim.b[buf].ak_conflicts,
        vim.b[buf].ak_conflicts == 1 and "" or "s"
      ),
      vim.log.levels.WARN
    )
  end
end

-- Commands ------------------------------------------------------------------

local function root()
  return vim.fs.root(0, ".git") or vim.uv.cwd()
end

--- :Git <args> runs git in the repository and shows the result.
local function git_cmd(opts)
  local args = vim.list_extend({ "git" }, vim.split(opts.args, "%s+", { trimempty = true }))
  vim.system(args, { cwd = root(), text = true }, function(res)
    vim.schedule(function()
      local out = vim.trim((res.stdout or "") .. (res.stderr or ""))
      if out == "" then
        out = res.code == 0 and "done" or ("exit " .. res.code)
      end
      vim.notify(out, res.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR, { title = "git" })
      pcall(function()
        require("gitsigns").refresh()
      end)
      vim.cmd("checktime")
    end)
  end)
end

--- Full `git commit` in a floating terminal. The message is written in a nested
--- Neovim with this same config, so snippets, spelling and the 50/72 guides work.
function M.commit(extra)
  Snacks.terminal.open("git commit " .. (extra or "-v"), {
    cwd = root(),
    env = { GIT_EDITOR = "nvim", EDITOR = "nvim" },
    win = {
      position = "float",
      width = 0.8,
      height = 0.8,
      border = "rounded",
      on_close = function()
        pcall(function()
          require("gitsigns").refresh()
        end)
      end,
    },
  })
  vim.cmd.startinsert()
end

--- Open the file (or selected lines) on the remote, or copy a permalink.
---@param copy boolean
function M.remote(copy)
  Snacks.gitbrowse({
    what = "permalink",
    notify = false,
    open = copy and function(url)
      vim.fn.setreg("+", url)
      vim.notify("Copied " .. url, vim.log.levels.INFO)
    end or nil,
  })
end

--- Every file with unresolved conflicts, into the quickfix list.
function M.conflicts_to_qf()
  vim.system({ "git", "diff", "--name-only", "--diff-filter=U" }, { cwd = root(), text = true }, function(res)
    vim.schedule(function()
      local items = {}
      for _, f in ipairs(vim.split(res.stdout or "", "\n", { trimempty = true })) do
        items[#items + 1] = { filename = root() .. "/" .. f, lnum = 1, text = "unmerged" }
      end
      if #items == 0 then
        return vim.notify("No unmerged files", vim.log.levels.INFO)
      end
      vim.fn.setqflist({}, " ", { title = "Merge conflicts", items = items })
      vim.cmd("copen")
    end)
  end)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("ak.git", {})

  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "FocusGained" }, {
    group = group,
    callback = function(ev)
      attach_conflicts(ev.buf)
    end,
  })
  vim.api.nvim_create_autocmd({ "TextChanged", "InsertLeave" }, {
    group = group,
    callback = function(ev)
      if vim.b[ev.buf].ak_conflicts and vim.b[ev.buf].ak_conflicts > 0 then
        paint(ev.buf)
      end
    end,
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "gitcommit",
    callback = function(ev)
      vim.bo[ev.buf].textwidth = 72
      vim.wo.colorcolumn = "51,73"
      vim.wo.spell = true
      -- Start typing straight away on a fresh message.
      if vim.api.nvim_buf_get_lines(ev.buf, 0, 1, false)[1] == "" then
        vim.cmd.startinsert()
      end
    end,
  })

  vim.api.nvim_create_user_command("Git", git_cmd, {
    nargs = "+",
    complete = function(_, line)
      local sub = {
        "status",
        "add",
        "commit",
        "push",
        "pull",
        "fetch",
        "checkout",
        "switch",
        "branch",
        "stash",
        "log",
        "diff",
      }
      if line:match("^%S+%s+%S*$") then
        return sub
      end
    end,
    desc = "Run git in the repository",
  })
  vim.api.nvim_create_user_command("Commit", function(opts)
    M.commit(opts.args ~= "" and opts.args or nil)
  end, { nargs = "*", desc = "git commit in a floating editor" })
  vim.api.nvim_create_user_command(
    "Conflicts",
    M.conflicts_to_qf,
    { desc = "List files with merge conflicts" }
  )

  local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
  end
  local function pick(source)
    return function()
      Snacks.picker[source]()
    end
  end
  map("n", "<leader>gc", M.commit, "Commit")
  map("n", "<leader>gC", function()
    M.commit("--amend")
  end, "Amend commit")
  map("n", "<leader>gf", pick("git_log_file"), "File history")
  map({ "n", "x" }, "<leader>gL", pick("git_log_line"), "Line history")
  map("n", "<leader>gk", pick("git_branches"), "Branches")
  map("n", "<leader>gD", pick("git_diff"), "Diff against HEAD")
  map("n", "<leader>gz", pick("git_stash"), "Stash")
  map({ "n", "x" }, "<leader>go", function()
    M.remote(false)
  end, "Open on remote")
  map({ "n", "x" }, "<leader>gy", function()
    M.remote(true)
  end, "Copy permalink")
  map("n", "<leader>gP", "<cmd>Git push<cr>", "Push")
  map("n", "<leader>gF", "<cmd>Git pull --ff-only<cr>", "Pull (fast-forward)")
  map("n", "<leader>gX", M.conflicts_to_qf, "Merge conflicts")
end

return M
