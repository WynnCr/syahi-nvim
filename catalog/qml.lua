return {
  filetypes = { "qml", "qmljs" },
  parsers = { "qmljs" },
  tools = { { "qmlls", mason = false } },
  servers = { qmlls = { cmd = { "qmlls", "-E" } } },
}
