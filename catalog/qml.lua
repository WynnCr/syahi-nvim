-- For Quickshell. qmlls usually ships with Qt (qt6-declarative).
return {
  filetypes = { "qml", "qmljs" },
  parsers = { "qmljs" },
  tools = { { "qmlls", mason = false } },
  servers = { qmlls = { cmd = { "qmlls", "-E" } } },
}
