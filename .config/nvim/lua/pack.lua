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
})

-- Colorscheme
require("kanagawa").setup({
  transparent = true,
  colors = { theme = { all = { ui = { bg_gutter = "none" } } } },
})
vim.cmd("colorscheme kanagawa-wave")
vim.cmd("highlight TelescopeBorder guibg=none")

-- Fuzzy finder: native fzf sorter (built by the PackChanged hook above; needs make and a C compiler)
require("telescope").load_extension("fzf")

-- File explorer: a directory opens as a buffer; editing its lines and :write changes the files.
-- Replaces the built-in read-only listing (:help dir). Icons come from mini.icons.
require("oil").setup()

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
})

-- LSP
require("lsp")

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
