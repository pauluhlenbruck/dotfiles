-- ---------------------------------------------------------------------------------------------
-- Custom keys
-- ---------------------------------------------------------------------------------------------
vim.keymap.set("n", "<leader>?", require("helpers.keymap_finder").open, { desc = "Keymaps (via telescope.nvim)" })
vim.keymap.set(
  "n",
  "<leader>fd",
  require("helpers.dotfiles_finder").open,
  { desc = "Find dotfiles (via telescope.nvim)" }
)
vim.keymap.set("n", "<leader>dB", function()
  require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
end, { desc = "Conditional breakpoint (via nvim-dap)" })

-- ---------------------------------------------------------------------------------------------
-- Plugin keys
-- ---------------------------------------------------------------------------------------------

-- telescope.nvim
local telescope = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", telescope.find_files, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", telescope.live_grep, { desc = "Live grep" })
vim.keymap.set("n", "<leader>fb", telescope.buffers, { desc = "Find buffers" })
vim.keymap.set("n", "<leader>fh", telescope.help_tags, { desc = "Find help" })

-- nvim-dap
local dap = require("dap")
vim.keymap.set("n", "<leader>dc", dap.continue, { desc = "Continue" })
vim.keymap.set("n", "<leader>do", dap.step_over, { desc = "Step over" })
vim.keymap.set("n", "<leader>di", dap.step_into, { desc = "Step into" })
vim.keymap.set("n", "<leader>dO", dap.step_out, { desc = "Step out" })
vim.keymap.set("n", "<leader>dt", dap.terminate, { desc = "Terminate" })
vim.keymap.set("n", "<leader>db", dap.toggle_breakpoint, { desc = "Toggle breakpoint" })

-- oil.nvim
vim.keymap.set("n", "-", require("oil").open, { desc = "Open parent directory" })
