-- General
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.winborder = "rounded"
vim.g.have_nerd_font = true

-- Lines
vim.opt.number = true
vim.opt.wrap = false
vim.opt.scrolloff = 10
vim.opt.signcolumn = "yes"

-- Indentation
vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.smartindent = true
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Completion
vim.opt.completeopt = "menuone,noinsert,fuzzy,popup"

-- Files
vim.opt.undofile = true
vim.opt.swapfile = false
vim.opt.writebackup = false

-- Splits
vim.opt.splitright = true
vim.opt.splitbelow = true

-- Search
vim.opt.hlsearch = false

-- Don't have `o` add a comment
vim.api.nvim_create_autocmd("FileType", {
  pattern = "*",
  callback = function()
    vim.opt_local.formatoptions:remove("o")
  end,
})
vim.opt.formatoptions:remove("o")

-- Colour column one past each formatter's line limit; none for other filetypes
local line_limits = {
  python = 88, -- ruff line-length (dev-templates/python/ruff.toml)
  rust = 100, -- rustfmt max_width (dev-templates/rust/rustfmt.toml)
  javascript = 100, -- oxfmt printWidth (dev-templates/typescript/oxfmtrc.json)
  javascriptreact = 100,
  typescript = 100,
  typescriptreact = 100,
  json = 100,
  jsonc = 100,
  lua = 120, -- stylua column_width (nvim/stylua.toml)
}
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("colorcolumn", { clear = true }),
  callback = function(args)
    local limit = line_limits[args.match]
    vim.opt_local.colorcolumn = limit and tostring(limit + 1) or ""
  end,
})

-- Yanking
vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight when yanking (copying) text",
  group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})
