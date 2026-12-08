local pack = require("ak.pack")

require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

pack.on(
  "UIEnter",
  vim.schedule_wrap(function()
    local ai = require("mini.ai")
    ai.setup({
      n_lines = 500,
      custom_textobjects = {
        f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
        c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
        o = ai.gen_spec.treesitter({
          a = { "@conditional.outer", "@loop.outer", "@block.outer" },
          i = { "@conditional.inner", "@loop.inner", "@block.inner" },
        }),
      },
    })

    require("mini.surround").setup({
      mappings = {
        add = "gsa",
        delete = "gsd",
        replace = "gsr",
        find = "gsf",
        find_left = "gsF",
        highlight = "gsh",
      },
    })
    require("mini.pairs").setup({ modes = { insert = true, command = false, terminal = false } })
    require("mini.move").setup() -- <A-h/j/k/l>
    require("mini.splitjoin").setup() -- gS

    require("mini.jump2d").setup({
      view = { dim = true, n_steps_ahead = 1 },
      mappings = { start_jumping = "" },
    })

    require("mini.files").setup({
      windows = { preview = true, width_focus = 32, width_nofocus = 18, width_preview = 56 },
      options = { permanent_delete = false },
    })

    local hi = require("mini.hipatterns")
    local function word(w, group)
      return { pattern = "%f[%w]()" .. w .. "()%f[%W]", group = group }
    end
    hi.setup({
      highlighters = {
        fixme = word("FIXME", "MiniHipatternsFixme"),
        hack = word("HACK", "MiniHipatternsHack"),
        todo = word("TODO", "MiniHipatternsTodo"),
        note = word("NOTE", "MiniHipatternsNote"),
        hex_color = hi.gen_highlighter.hex_color(),
      },
    })

    local clue = require("mini.clue")
    local triggers = {
      { mode = { "n", "x" }, keys = "<Leader>" },
      { mode = { "n", "x" }, keys = "g" },
      { mode = { "n", "x" }, keys = "z" },
      { mode = { "n", "x" }, keys = '"' },
      { mode = { "n", "x" }, keys = "'" },
      { mode = { "i", "c" }, keys = "<C-r>" },
      { mode = "n", keys = "<C-w>" },
      { mode = "n", keys = "[" },
      { mode = "n", keys = "]" },
      { mode = "i", keys = "<C-x>" },
    }
    local groups = {
      b = "buffer",
      d = "debug",
      f = "find",
      g = "git",
      l = "language",
      r = "run",
      s = "search",
      u = "toggle",
    }
    local clues = {
      clue.gen_clues.builtin_completion(),
      clue.gen_clues.g(),
      clue.gen_clues.marks(),
      clue.gen_clues.registers(),
      clue.gen_clues.windows({ submode_resize = true }),
      clue.gen_clues.z(),
      clue.gen_clues.square_brackets(),
    }
    clues[#clues + 1] = { mode = "n", keys = "<Leader>gx", desc = "+conflict" }
    for key, name in pairs(groups) do
      clues[#clues + 1] = { mode = "n", keys = "<Leader>" .. key, desc = "+" .. name }
    end
    clue.setup({
      triggers = triggers,
      clues = clues,
      window = { delay = 250, config = { width = "auto" } },
    })
    -- Buffers that already exist were created before clue was set up.
    MiniClue.ensure_all_triggers()
    -- The start screen is unlisted, so it needs its own.
    if vim.bo.filetype == "dashboard" then
      MiniClue.ensure_buf_triggers()
    end
  end)
)
