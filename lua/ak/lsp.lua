-- Native LSP: global defaults and per-buffer behaviour. Servers come from lang packs.
local group = vim.api.nvim_create_augroup("ak.lsp", {})

vim.lsp.config("*", { root_markers = { ".git" } })

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    local buf = ev.buf
    local function map(lhs, rhs, desc, mode)
      vim.keymap.set(mode or "n", lhs, rhs, { buffer = buf, desc = desc })
    end

    map("gd", function()
      Snacks.picker.lsp_definitions()
    end, "Definition")
    map("gD", function()
      Snacks.picker.lsp_declarations()
    end, "Declaration")
    map("grr", function()
      Snacks.picker.lsp_references()
    end, "References")
    map("gri", function()
      Snacks.picker.lsp_implementations()
    end, "Implementations")
    map("grt", function()
      Snacks.picker.lsp_type_definitions()
    end, "Type definition")
    map("<leader>ls", function()
      Snacks.picker.lsp_symbols()
    end, "Document symbols")
    map("<leader>lS", function()
      Snacks.picker.lsp_workspace_symbols()
    end, "Workspace symbols")
    map("<leader>la", vim.lsp.buf.code_action, "Code action", { "n", "x" })
    map("<leader>ln", vim.lsp.buf.rename, "Rename")
    map("<leader>ld", vim.diagnostic.open_float, "Line diagnostics")
    map("<leader>lc", vim.lsp.codelens.run, "Run code lens")

    if client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = buf })
    end
    if client:supports_method("textDocument/foldingRange") then
      for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        vim.wo[win][0].foldmethod = "expr"
        vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
      end
    end
    if client:supports_method("textDocument/linkedEditingRange") then
      vim.lsp.linked_editing_range.enable(true, { client_id = client.id })
    end
    if client.name == "clangd" then
      map("<leader>lh", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source / header")
    end
  end,
})
