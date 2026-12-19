-- Debugging
local dap = require("dap")
vim.keymap.set("n", "<leader>dc", dap.continue, { desc = "Debug: continue" })
vim.keymap.set("n", "<leader>do", dap.step_over, { desc = "Debug: step over" })
vim.keymap.set("n", "<leader>di", dap.step_into, { desc = "Debug: step into" })
vim.keymap.set("n", "<leader>dO", dap.step_out, { desc = "Debug: step out" })
vim.keymap.set("n", "<leader>dt", dap.terminate, { desc = "Debug: terminate" })
vim.keymap.set("n", "<leader>db", dap.toggle_breakpoint, { desc = "Debug: toggle breakpoint" })
vim.keymap.set("n", "<leader>dB", function()
  dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
end, { desc = "Debug: conditional breakpoint" })

-- Telescope
local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope: Find files" })
vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope: Live grep" })
vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope: Find buffers" })
vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Telescope: Help tags" })
vim.keymap.set("n", "<leader>k", function()
  builtin.keymaps({
    filter = function(keymap)
      return vim.startswith(keymap.lhsraw or keymap.lhs, vim.g.mapleader)
        or vim.startswith(keymap.desc or "", "vim.lsp")
    end,
  })
end, { desc = "Telescope: Custom keymaps" })
vim.keymap.set("n", "<leader>fn", function()
  builtin.find_files({ cwd = vim.fn.stdpath("config") })
end, { desc = "Telescope: Neovim config" })

-- File explorer
vim.keymap.set("n", "-", "<Cmd>Oil<CR>", { desc = "Oil: Open parent directory" })
