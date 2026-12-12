-- XML 文档、模式、样式表和 SVG 共用 LemMinX，文件类型列表决定哪些缓冲区启用服务。
return "lemminx", {
  cmd = { "lemminx" },
  filetypes = { "xml", "xsd", "xsl", "xslt", "svg" },
}, "lemminx"
