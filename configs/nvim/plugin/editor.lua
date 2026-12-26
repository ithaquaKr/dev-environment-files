-- Files, search, git and small editing helpers.
local map = vim.keymap.set

-- mini.nvim ------------------------------------------------------------------
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()
require("mini.statusline").setup()
require("mini.pairs").setup()
require("mini.ai").setup()
require("mini.surround").setup({
  mappings = {
    add = "gsa",
    delete = "gsd",
    find = "gsf",
    find_left = "gsF",
    highlight = "gsh",
    replace = "gsr",
    update_n_lines = "gsn",
  },
})

local hipatterns = require("mini.hipatterns")
hipatterns.setup({
  highlighters = {
    fixme = { pattern = "%f[%w]()FIXME()%f[%W]", group = "MiniHipatternsFixme" },
    todo = { pattern = "%f[%w]()TODO()%f[%W]", group = "MiniHipatternsTodo" },
    note = { pattern = "%f[%w]()NOTE()%f[%W]", group = "MiniHipatternsNote" },
    hex = hipatterns.gen_highlighter.hex_color(),
  },
})

local clue = require("mini.clue")
clue.setup({
  triggers = {
    { mode = { "n", "x" }, keys = "<Leader>" },
    { mode = { "n", "x" }, keys = "g" },
    { mode = { "n", "x" }, keys = "z" },
    { mode = { "n", "x" }, keys = '"' },
    { mode = { "n", "x" }, keys = "'" },
    { mode = { "n", "x" }, keys = "[" },
    { mode = { "n", "x" }, keys = "]" },
    { mode = { "i", "c" }, keys = "<C-r>" },
    { mode = "i", keys = "<C-x>" },
    { mode = "n", keys = "<C-w>" },
  },
  clues = {
    { mode = "n", keys = "<Leader>b", desc = "+buffer" },
    { mode = { "n", "x" }, keys = "<Leader>c", desc = "+code" },
    { mode = { "n", "x" }, keys = "<Leader>f", desc = "+file" },
    { mode = { "n", "x" }, keys = "<Leader>g", desc = "+git" },
    { mode = { "n", "x" }, keys = "<Leader>gh", desc = "+hunk" },
    { mode = { "n", "x" }, keys = "<Leader>s", desc = "+search" },
    { mode = "n", keys = "<Leader>u", desc = "+toggle" },
    clue.gen_clues.g(),
    clue.gen_clues.z(),
    clue.gen_clues.marks(),
    clue.gen_clues.registers(),
    clue.gen_clues.windows(),
    clue.gen_clues.builtin_completion(),
    clue.gen_clues.square_brackets(),
  },
  window = { delay = 300, config = { width = "auto" } },
})

map("n", "<leader>bd", function()
  require("mini.bufremove").delete()
end, { desc = "Delete buffer" })

-- flash: jump to any visible text by label ------------------------------------
require("flash").setup({})
map({ "n", "x", "o" }, "s", function()
  require("flash").jump()
end, { desc = "Flash" })
map({ "n", "x", "o" }, "S", function()
  require("flash").treesitter()
end, { desc = "Flash treesitter node" })
map("o", "r", function()
  require("flash").remote()
end, { desc = "Remote flash" })
map({ "o", "x" }, "R", function()
  require("flash").treesitter_search()
end, { desc = "Flash treesitter search" })

-- fzf-lua ----------------------------------------------------------------------
local fzf = require("fzf-lua")
fzf.setup({})
fzf.register_ui_select()

local function root()
  return vim.fs.root(0, ".git") or vim.uv.cwd()
end
local function pick(name, opts)
  return function()
    local at_root = opts == "root"
    fzf[name](at_root and { cwd = root() } or opts or {})
  end
end

map("n", "<leader><space>", pick("files", "root"), { desc = "Find files (root)" })
map("n", "<leader>ff", pick("files", "root"), { desc = "Find files (root)" })
map("n", "<leader>fF", pick("files"), { desc = "Find files (cwd)" })
map("n", "<leader>fr", pick("oldfiles"), { desc = "Recent files" })
map("n", "<leader>fc", pick("files", { cwd = vim.fn.stdpath("config") }), { desc = "Find config file" })
map("n", "<leader>,", pick("buffers"), { desc = "Buffers" })
map("n", "<leader>fb", pick("buffers"), { desc = "Buffers" })
map("n", "<leader>/", pick("live_grep", "root"), { desc = "Grep (root)" })
map("n", "<leader>sg", pick("live_grep", "root"), { desc = "Grep (root)" })
map("n", "<leader>sG", pick("live_grep"), { desc = "Grep (cwd)" })
map("n", "<leader>sw", pick("grep_cword", "root"), { desc = "Grep word" })
map("x", "<leader>sw", pick("grep_visual", "root"), { desc = "Grep selection" })
map("n", "<leader>sb", pick("lines"), { desc = "Buffer lines" })
map("n", "<leader>sd", pick("diagnostics_workspace"), { desc = "Diagnostics" })
map("n", "<leader>sD", pick("diagnostics_document"), { desc = "Buffer diagnostics" })
map("n", "<leader>sh", pick("help_tags"), { desc = "Help" })
map("n", "<leader>sk", pick("keymaps"), { desc = "Keymaps" })
map("n", "<leader>sR", pick("resume"), { desc = "Resume last search" })
map("n", "<leader>ss", pick("lsp_document_symbols"), { desc = "Symbols" })
map("n", "<leader>sS", pick("lsp_live_workspace_symbols"), { desc = "Workspace symbols" })
map("n", "<leader>gs", pick("git_status"), { desc = "Git status" })
map("n", "<leader>gl", pick("git_commits"), { desc = "Git log" })
map("n", "<leader>gf", pick("git_bcommits"), { desc = "File history" })

-- oil ----------------------------------------------------------------------------
require("oil").setup({
  columns = { "icon", "permissions", "size", "mtime" },
  keymaps = {
    -- Leave ctrl+h/j/k/l to pane navigation.
    ["<C-h>"] = false,
    ["<C-l>"] = false,
    ["<C-k>"] = false,
    ["<C-j>"] = false,
    ["<M-h>"] = "actions.select_split",
    ["<C-r>"] = "actions.refresh",
  },
  view_options = { show_hidden = true },
})
map("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory" })

-- gitsigns -------------------------------------------------------------------------
require("gitsigns").setup({
  on_attach = function(buf)
    local gs = require("gitsigns")
    local function bmap(mode, lhs, rhs, desc)
      map(mode, lhs, rhs, { buffer = buf, desc = desc })
    end
    local function nav(key, dir)
      bmap("n", key .. "h", function()
        if vim.wo.diff then
          vim.cmd.normal({ key .. "c", bang = true })
        else
          gs.nav_hunk(dir)
        end
      end, dir .. " hunk")
    end
    nav("]", "next")
    nav("[", "prev")
    bmap({ "n", "x" }, "<leader>ghs", ":Gitsigns stage_hunk<cr>", "Stage/unstage hunk")
    bmap({ "n", "x" }, "<leader>ghr", ":Gitsigns reset_hunk<cr>", "Reset hunk")
    bmap("n", "<leader>ghS", gs.stage_buffer, "Stage buffer")
    bmap("n", "<leader>ghR", gs.reset_buffer, "Reset buffer")
    bmap("n", "<leader>ghp", gs.preview_hunk_inline, "Preview hunk")
    bmap("n", "<leader>ghd", gs.diffthis, "Diff this file")
    bmap("n", "<leader>ghb", function()
      gs.blame_line({ full = true })
    end, "Blame line")
    bmap({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<cr>", "Hunk")
  end,
})
