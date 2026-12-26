-- General keymaps and autocommands.
local map = vim.keymap.set

map({ "n", "i", "x", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save file" })
map({ "n", "i", "s" }, "<esc>", function()
  vim.cmd.nohlsearch()
  if vim.snippet.active() then
    vim.snippet.stop()
  end
  return "<esc>"
end, { expr = true, desc = "Escape and clear search" })
map("n", "<leader>qq", "<cmd>qa<cr>", { desc = "Quit all" })

-- Move by screen line when wrapped.
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- Move lines.
map("n", "<A-j>", "<cmd>execute 'move .+' . v:count1<cr>==", { desc = "Move down" })
map("n", "<A-k>", "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", { desc = "Move up" })
map("x", "<A-j>", ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv", { desc = "Move down" })
map("x", "<A-k>", ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv", { desc = "Move up" })
map("x", "<", "<gv")
map("x", ">", ">gv")

-- Buffers and windows.
map("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
map("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next buffer" })
map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Other buffer" })
map("n", "<leader>-", "<C-w>s", { desc = "Split below" })
map("n", "<leader>|", "<C-w>v", { desc = "Split right" })
map("n", "<leader>wd", "<C-w>c", { desc = "Close window" })

-- Toggles.
map("n", "<leader>uw", "<cmd>set wrap!<cr>", { desc = "Toggle wrap" })
map("n", "<leader>us", "<cmd>set spell!<cr>", { desc = "Toggle spell" })
map("n", "<leader>uu", function()
  vim.cmd.packadd("nvim.undotree")
  vim.cmd.Undotree()
end, { desc = "Undo tree" })

-- ctrl+h/j/k/l: move between splits, then out to the multiplexer pane at the
-- edge. Rex side: the `navigate` action in ~/.config/rex/actions.lua.
local directions = { h = { "left", "-L" }, j = { "down", "-D" }, k = { "up", "-U" }, l = { "right", "-R" } }
for key, dir in pairs(directions) do
  map("n", "<C-" .. key .. ">", function()
    local win = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(key)
    if vim.api.nvim_get_current_win() ~= win then
      return
    end
    if vim.env.REX_BLOCK then
      vim.system({ "rex", "focus", dir[1], "-s", vim.env.REX_BLOCK })
    elseif vim.env.TMUX then
      vim.system({ "tmux", "select-pane", "-t", vim.env.TMUX_PANE, dir[2] })
    end
  end, { desc = "Navigate " .. dir[1] })
end

-- Autocommands -----------------------------------------------------------------
local group = vim.api.nvim_create_augroup("config", {})
local function au(event, opts)
  opts.group = group
  vim.api.nvim_create_autocmd(event, opts)
end

au("TextYankPost", {
  callback = function()
    vim.hl.on_yank()
  end,
})
au("BufReadPost", {
  desc = "Return to the last cursor position",
  callback = function(ev)
    local line = vim.api.nvim_buf_get_mark(ev.buf, '"')[1]
    if vim.bo[ev.buf].filetype ~= "gitcommit" and line > 0 and line <= vim.api.nvim_buf_line_count(ev.buf) then
      vim.cmd('normal! g`"')
    end
  end,
})
au("BufWritePre", {
  desc = "Create missing parent directories",
  callback = function(ev)
    if not ev.match:match("^%w%w+:[\\/][\\/]") then
      vim.fn.mkdir(vim.fs.dirname(vim.uv.fs_realpath(ev.match) or ev.match), "p")
    end
  end,
})
au("FileType", {
  pattern = { "json", "jsonc" },
  callback = function()
    vim.wo[0][0].conceallevel = 0
  end,
})
au("FileType", {
  pattern = { "markdown", "gitcommit", "text" },
  callback = function()
    vim.wo[0][0].wrap = true
  end,
})
