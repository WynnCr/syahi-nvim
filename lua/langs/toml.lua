local script = [[
tmp=$(mktemp) || exit 1
cat > "$tmp"
timeout 2 tombi format --stdin-filename "$1" - < "$tmp" 2>/dev/null \
  || tombi format --offline --stdin-filename "$1" - < "$tmp"
rc=$?
rm -f "$tmp"
exit $rc
]]

return {
  filetypes = { "toml" },
  parsers = { "toml" },
  tools = { "tombi" },
  servers = { tombi = {} },
  formatters = { toml = { "tombi_safe" } },
  formatter_config = {
    tombi_safe = { command = "sh", args = { "-c", script, "tombi", "$FILENAME" }, stdin = true },
  },
  options = { toml = { shiftwidth = 2, tabstop = 2 } },
}
