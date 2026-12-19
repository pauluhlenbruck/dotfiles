-- The keymap finder: every key that says what it does, with where it comes from in a column of
-- its own. Telescope's keymap picker with other rows, another filter and exact matching.
local M = {}

-- Where a keymap comes from, by the file its function is defined in: "defaults" for Neovim's own
-- (compiled in, as "vim/...", or in its runtime folder), a plugin's folder name, or the file's
-- name for one in this config. Empty for a keymap that runs a key sequence or a command: it has
-- no function.
local function keymap_origin(keymap)
  if not keymap.callback then
    return ""
  end
  local file = debug.getinfo(keymap.callback, "S").source:sub(2)
  if vim.startswith(file, "vim/") or vim.startswith(file, vim.env.VIMRUNTIME) then
    return "defaults"
  end
  if vim.startswith(file, vim.fn.stdpath("config")) then
    return vim.fs.basename(file)
  end
  return file:match("/pack/[^/]+/opt/([^/]+)/") or ""
end

-- Neovim describes its bracket keys by the command they run (":ptnext"). What each does, for the
-- keymap finder.
local command_descriptions = {
  [":cnext"] = "Next quickfix item",
  [":cprevious"] = "Previous quickfix item",
  [":crewind"] = "First quickfix item",
  [":clast"] = "Last quickfix item",
  [":cnfile"] = "First quickfix item in the next file",
  [":cpfile"] = "Last quickfix item in the previous file",
  [":lnext"] = "Next location list item",
  [":lprevious"] = "Previous location list item",
  [":lrewind"] = "First location list item",
  [":llast"] = "Last location list item",
  [":lnfile"] = "First location list item in the next file",
  [":lpfile"] = "Last location list item in the previous file",
  [":bnext"] = "Next buffer",
  [":bprevious"] = "Previous buffer",
  [":brewind"] = "First buffer",
  [":blast"] = "Last buffer",
  [":next"] = "Next file of the argument list",
  [":previous"] = "Previous file of the argument list",
  [":rewind"] = "First file of the argument list",
  [":last"] = "Last file of the argument list",
  [":tnext"] = "Next matching tag",
  [":tprevious"] = "Previous matching tag",
  [":trewind"] = "First matching tag",
  [":tlast"] = "Last matching tag",
  [":ptnext"] = "Next matching tag, in the preview window",
  [":ptprevious"] = "Previous matching tag, in the preview window",
}

-- Rows for the keymap finder: mode, keys, origin, description. Telescope's own rows have no
-- origin column, and a column of flags (no remap, this buffer only) in its place.
local function keymap_entry_maker()
  local utils = require("telescope.utils")
  local width_lhs, width_origin = 0, 0
  local displayer
  local function display(entry)
    -- Created on first use, when every row exists and the widest keys and origin are known.
    displayer = displayer
      or require("telescope.pickers.entry_display").create({
        separator = "▏",
        items = { { width = 3 }, { width = width_lhs }, { width = width_origin }, { remaining = true } },
      })
    return displayer({ entry.mode, entry.lhs, { entry.origin, "TelescopeResultsComment" }, entry.desc })
  end
  return function(keymap)
    local origin = keymap_origin(keymap)
    local what = (keymap.desc or keymap.rhs or ""):gsub("\n", "\\n")
    what = command_descriptions[what] or what
    local lhs = utils.display_termcodes(keymap.lhs)
    -- One wider than the text: a space before the column's border.
    width_lhs = math.max(width_lhs, vim.fn.strdisplaywidth(lhs) + 1)
    width_origin = math.max(width_origin, vim.fn.strdisplaywidth(origin) + 1)
    return {
      mode = keymap.mode,
      lhs = lhs,
      origin = origin,
      desc = what,
      valid = true,
      value = keymap,
      ordinal = table.concat({ keymap.mode, lhs, origin, what }, " "),
      display = display,
    }
  end
end

-- Open the finder.
function M.open()
  require("telescope.builtin").keymaps({
    entry_maker = keymap_entry_maker(),
    -- Each word typed must appear as it is, somewhere in the row. Fuzzy matching finds the
    -- letters of "lsp" spread over a row (te-l-e-s-co-p-e), which here matches almost every row.
    sorter = require("telescope").extensions.fzf.native_fzf_sorter({ case_mode = "smart_case", fuzzy = false }),
    -- Internal mappings a plugin's own keys go through, not keys to press.
    show_plug = false,
    -- Only keys that say what they do. A description that is a help reference (Neovim's
    -- ":help Y-default") says nothing in a list.
    filter = function(keymap)
      return keymap.desc ~= nil and not vim.startswith(keymap.desc, ":help")
    end,
  })
end

return M
