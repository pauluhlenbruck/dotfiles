-- Keys for oil.nvim's directory buffers only: globally, yf would shadow the yank-to-character motion.

local function cursor_path()
  local oil = require("oil")
  local entry, dir = oil.get_cursor_entry(), oil.get_current_dir()
  return entry and dir and dir .. entry.name, entry
end

-- Custom keys
vim.keymap.set("n", "yp", function()
  local path = cursor_path()
  if path then
    vim.fn.setreg("+", path)
  end
end, { buffer = true, desc = "Copy path to clipboard (via oil.nvim)" })
vim.keymap.set("n", "yc", function()
  local path, entry = cursor_path()
  if path and entry.type == "file" then
    vim.fn.setreg("+", table.concat(vim.fn.readfile(path, "b"), "\n"))
  end
end, { buffer = true, desc = "Copy file contents to clipboard (via oil.nvim)" })

-- Plugin keys
-- As a file, for pasting into a file manager or an upload field.
vim.keymap.set(
  "n",
  "yf",
  require("oil.actions").copy_to_system_clipboard.callback,
  { buffer = true, desc = "Copy file to clipboard" }
)
