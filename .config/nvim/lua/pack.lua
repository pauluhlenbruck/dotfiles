-- Build hooks must be defined before the first vim.pack.add() so they also
-- run for installs triggered by the lockfile on a fresh machine.
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if kind ~= "install" and kind ~= "update" then
      return
    end
    if name == "nvim-treesitter" and kind == "update" then
      if not ev.data.active then
        vim.cmd.packadd("nvim-treesitter")
      end
      vim.cmd("TSUpdate")
    elseif name == "telescope-fzf-native.nvim" then
      vim.system({ "make" }, { cwd = ev.data.path }):wait()
    end
  end,
})

vim.pack.add({
  -- Colorscheme
  "https://github.com/rebelot/kanagawa.nvim",

  -- Syntax
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },

  -- Icons (used by render-markdown for code block language icons)
  "https://github.com/nvim-mini/mini.icons",

  -- Markdown rendering
  "https://github.com/MeanderingProgrammer/render-markdown.nvim",

  -- Fuzzy finder
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/nvim-telescope/telescope-fzf-native.nvim",
  { src = "https://github.com/nvim-telescope/telescope.nvim", version = "master" },

  -- File explorer
  "https://github.com/stevearc/oil.nvim",

  -- Debugging
  "https://github.com/nvim-neotest/nvim-nio",
  "https://github.com/rcarriga/nvim-dap-ui",
  "https://github.com/mfussenegger/nvim-dap-python",
  "https://github.com/mfussenegger/nvim-dap",

  -- Jupyter notebooks. Follows release tags, betas included, so the plugin matches the helper
  -- programs it downloads (signed, checked with ssh-keygen) the first time a notebook opens.
  { src = "https://github.com/sheng-tse/jupynvim", version = vim.version.range("*") },
})

-- Colorscheme
require("kanagawa").setup({
  transparent = true,
  colors = { theme = { all = { ui = { bg_gutter = "none" } } } },
  -- `transparent` clears only the editor's background. Floating windows and their borders keep
  -- theirs, and so does every plugin group that links to them (jupynvim's cell borders link to
  -- FloatBorder), which shows as dark bands. Clear those too.
  overrides = function()
    return {
      NormalFloat = { bg = "none" },
      FloatBorder = { bg = "none" },
      FloatTitle = { bg = "none" },
      FloatFooter = { bg = "none" },
      TelescopeBorder = { bg = "none" },
    }
  end,
})
vim.cmd("colorscheme kanagawa-wave")

-- Fuzzy finder: native fzf sorter (built by the PackChanged hook above; needs make and a C compiler)
require("telescope").load_extension("fzf")

-- File explorer: a directory opens as a buffer; editing its lines and :write changes the files.
-- Replaces the built-in read-only listing (:help dir). Icons come from mini.icons.
local oil = require("oil")
local function oil_cursor_path()
  local entry, dir = oil.get_cursor_entry(), oil.get_current_dir()
  return entry and dir and dir .. entry.name, entry
end
oil.setup({
  keymaps = {
    ["yp"] = {
      desc = "Copy path to clipboard",
      callback = function()
        local path = oil_cursor_path()
        if path then
          vim.fn.setreg("+", path)
        end
      end,
    },
    ["yc"] = {
      desc = "Copy file contents to clipboard",
      callback = function()
        local path, entry = oil_cursor_path()
        if path and entry.type == "file" then
          vim.fn.setreg("+", table.concat(vim.fn.readfile(path, "b"), "\n"))
        end
      end,
    },
    -- As a file, for pasting into a file manager or an upload field.
    ["yf"] = "actions.copy_to_system_clipboard",
  },
})

-- Treesitter (main branch: no configs.setup, highlight/indent are opt-in per buffer)
local ts_languages = {
  "bash",
  "lua",
  "vimdoc",
  "markdown",
  "markdown_inline",
  "python",
  "rust",
  "javascript",
  "typescript",
  "tsx",
  "json",
  "toml",
  "yaml",
  "diff",
  "html",
}
local ts_install = require("nvim-treesitter").install(ts_languages)
-- A headless start (fresh-machine install, the NVIM-007 check) waits for the parsers;
-- otherwise +qa ends the downloads and the next start begins them again.
if vim.list_contains(vim.v.argv, "--headless") then
  ts_install:wait(300000)
end
vim.api.nvim_create_autocmd("FileType", {
  pattern = ts_languages,
  callback = function()
    if pcall(vim.treesitter.start) then
      vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- Icons: render-markdown finds mini.icons only after setup() defines the MiniIcons global.
-- Glyphs need a Nerd Font in the local terminal (over SSH too); without one they show as boxes.
require("mini.icons").setup()

-- Markdown: rendered except on the cursor line. No latex parser here, so latex blocks stay as text.
require("render-markdown").setup({
  latex = { enabled = false },
  -- Floating windows (LSP hover, diagnostics) are transparent, so there a code block keeps its
  -- language label and loses its background, which would fill most of a hover window.
  overrides = { buftype = { nofile = { code = { style = "language", highlight_border = false } } } },
})

-- Jupyter notebooks: an .ipynb opens as cells with their outputs; its keys exist only there.
-- jupynvim draws pictures only for terminals that name themselves Ghostty or kitty, and has no
-- option for others. Rio speaks the same graphics protocol, so it counts as one of them.
local jupynvim_term = require("jupynvim.notebook.image_term")
local jupynvim_of_name = jupynvim_term.of_name
jupynvim_term.of_name = function(name)
  if type(name) == "string" and name:lower():match("^%s*rio[%s(]") then
    return "kitty", name
  end
  return jupynvim_of_name(name)
end
-- In tmux, Rio's answers to jupynvim's graphics queries reach Neovim as typed keys (an endless
-- column of `K`s). Without answers jupynvim works as on Neovim 0.11 and asks for none.
if vim.env.TMUX then
  require("jupynvim.notebook.image")._apc_answers = false
end
require("jupynvim").setup({})

-- Debugging
local dap = require("dap")
local dapui = require("dapui")

dapui.setup()
dap.listeners.after.event_initialized["dapui_config"] = function()
  dapui.open()
end
dap.listeners.before.event_terminated["dapui_config"] = function()
  dapui.close()
end
dap.listeners.before.event_exited["dapui_config"] = function()
  dapui.close()
end

local dap_python = require("dap-python")
dap_python.setup("uv")
dap_python.test_runner = "pytest"
