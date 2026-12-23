-- Treesitter config lives in plugin/tonysitter.lua.
-- The only thing left here is the goon filetype mapping, which exists purely
-- so after/ftplugin/goon.lua can set commentstring. There is no goon parser
-- or queries, so goon buffers fall back to regex highlighting.

vim.filetype.add({ extension = { goon = "goon" } })
