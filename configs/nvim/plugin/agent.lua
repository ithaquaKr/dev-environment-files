-- Working with coding agents that run beside Neovim.
local map = vim.keymap.set

-- Review the working tree live in Hunk, in a float, while an agent edits it.
-- Quitting Hunk closes the float.
map("n", "<leader>gr", function()
  local cwd = vim.fs.root(0, ".git") or vim.uv.cwd()
  local buf = vim.api.nvim_create_buf(false, true)
  local function layout()
    local width, height = math.floor(vim.o.columns * 0.95), math.floor(vim.o.lines * 0.9)
    return {
      relative = "editor",
      width = width,
      height = height,
      col = math.floor((vim.o.columns - width) / 2) - 1,
      row = math.max(math.floor((vim.o.lines - height) / 2) - 1, 0),
      border = "rounded",
      title = " Hunk ",
      title_pos = "center",
    }
  end
  local win = vim.api.nvim_open_win(buf, true, layout())
  -- Close the window itself: deleting only the buffer leaves an empty float
  -- when no other listed buffer exists, as after `nvim .`.
  local function close()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end
  vim.api.nvim_create_autocmd("VimResized", {
    callback = function()
      if not vim.api.nvim_win_is_valid(win) then
        return true
      end
      vim.api.nvim_win_set_config(win, layout())
    end,
  })
  vim.fn.jobstart({ "hunk", "diff", "--watch" }, {
    term = true,
    cwd = cwd,
    on_exit = function(_, code)
      -- Keep the float open on failure so the error stays readable.
      if code == 0 then
        close()
      end
    end,
  })
  -- Hunk only quits on a lowercase q, so pass Q on as q. Outside terminal mode
  -- (e.g. after clicking away and back) the keys never reach it: close directly.
  map("t", "Q", "q", { buffer = buf })
  for _, key in ipairs({ "q", "Q" }) do
    map("n", key, close, { buffer = buf, nowait = true, desc = "Close Hunk" })
  end
  vim.cmd.startinsert()
end, { desc = "Review changes (Hunk)" })

-- Copy paths and @mentions to paste into any agent.
local function copy(text)
  vim.fn.setreg("+", text)
  vim.notify("Copied: " .. text)
end
map("n", "<leader>fp", function()
  copy(vim.fn.expand("%"))
end, { desc = "Copy relative file path" })
map("n", "<leader>fP", function()
  copy(vim.fn.expand("%:p"))
end, { desc = "Copy absolute file path" })
map("n", "<leader>fm", function()
  copy("@" .. vim.fn.expand("%"))
end, { desc = "Copy file mention" })
map("x", "<leader>fm", function()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  copy(("@%s#L%d-%d"):format(vim.fn.expand("%"), math.min(a, b), math.max(a, b)))
  vim.api.nvim_input("<Esc>")
end, { desc = "Copy line-range mention" })
