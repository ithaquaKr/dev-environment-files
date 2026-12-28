-- Native Neovim config (0.13+), plugins managed by the built-in `vim.pack`.
--   :packupdate   review and apply updates (:write confirms, :quit discards)
--   :packdel      remove a plugin (delete it from the list below first)
--   nvim-pack-lock.json pins revisions; commit it.
-- init.lua holds options and the plugin list; each file in plugin/ sets up one
-- area and is sourced in alphabetical order after this one.
vim.loader.enable()

if vim.fn.has("nvim-0.13") == 0 then
  vim.api.nvim_echo({ { "This config needs Neovim 0.13 or newer", "ErrorMsg" } }, true, {})
  return
end

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Options -------------------------------------------------------------------
local o = vim.o
-- Remote machine (over SSH or a Rex host): the system clipboard there is not the
-- one in front of me, so yanks go out through the terminal instead (see below).
local remote = vim.env.SSH_CONNECTION or (vim.env.TERM_PROGRAM == "rex" and vim.fn.has("linux") == 1)
o.clipboard = remote and "" or "unnamedplus"
o.confirm = true
o.undofile = true
o.updatetime = 200
o.timeoutlen = 300

o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.laststatus = 3
o.showmode = false
o.wrap = false
o.linebreak = true
o.list = true
o.scrolloff = 4
o.sidescrolloff = 8
o.pumheight = 10
o.conceallevel = 2
o.splitbelow = true
o.splitright = true
o.splitkeep = "screen"

o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.shiftround = true
o.smartindent = true

o.ignorecase = true
o.smartcase = true
o.foldlevel = 99
o.foldmethod = "indent"
o.foldtext = ""
o.virtualedit = "block"

-- Completion: built in. "o" pulls from omnifunc, which LSP sets on attach.
o.autocomplete = true
o.complete = "o,.,w,b"
o.completeopt = "menuone,noselect,popup,fuzzy"

-- 'autoread' (on by default) watches files since 0.13, so buffers follow
-- edits made by agents without :checktime.

-- Send plain yanks to the local clipboard with OSC 52. Copy only: reading the
-- clipboard back can be slow or prompt, so paste with the terminal's own key.
if remote then
  vim.api.nvim_create_autocmd("TextYankPost", {
    callback = function()
      local e = vim.v.event
      if e.operator ~= "y" or e.regname ~= "" then
        return
      end
      local lines = vim.list_extend({}, e.regcontents)
      if e.regtype == "V" then
        lines[#lines + 1] = ""
      end
      require("vim.ui.clipboard.osc52").copy("+")(lines)
    end,
  })
end

-- Plugins -------------------------------------------------------------------
-- Hooks must exist before the first vim.pack.add().
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then
      if not ev.data.active then
        vim.cmd.packadd("nvim-treesitter")
      end
      vim.cmd("TSUpdate")
    end
  end,
})

local function gh(repo)
  return "https://github.com/" .. repo
end

vim.pack.add({
  gh("serhez/teide.nvim"),
  gh("nvim-mini/mini.nvim"),
  gh("ibhagwan/fzf-lua"),
  gh("stevearc/oil.nvim"),
  gh("lewis6991/gitsigns.nvim"),
  { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
  gh("nvim-treesitter/nvim-treesitter-context"),
  gh("neovim/nvim-lspconfig"),
  gh("b0o/SchemaStore.nvim"),
  gh("mason-org/mason.nvim"),
  gh("stevearc/conform.nvim"),
  gh("mfussenegger/nvim-lint"),
  gh("folke/flash.nvim"),
  gh("sphamba/smear-cursor.nvim"),
  gh("MeanderingProgrammer/render-markdown.nvim"),
}, { confirm = false })
