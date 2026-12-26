-- Animated cursor trail.
require("smear_cursor").setup({ hide_target_hack = true, cursor_color = "none" })
vim.keymap.set("n", "<leader>uc", "<cmd>SmearCursorToggle<cr>", { desc = "Toggle cursor trail" })
