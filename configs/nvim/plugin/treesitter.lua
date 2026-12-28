-- Parsers live in their own directory, apart from ones older configs installed.
local ts = require("nvim-treesitter")
ts.setup({ install_dir = vim.fn.stdpath("data") .. "/treesitter" })

-- Already installed parsers are skipped. Add a language here when you need it.
local languages = {
  "astro",
  "bash",
  "css",
  "diff",
  "dockerfile",
  "gitcommit",
  "go",
  "gomod",
  "gotmpl",
  "hcl",
  "helm",
  "html",
  "ini",
  "javascript",
  "json",
  "lua",
  "make",
  "markdown",
  "markdown_inline",
  "php",
  "python",
  "query",
  "regex",
  "sql",
  "terraform",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "yaml",
}

-- Building a parser needs the tree-sitter CLI and a C compiler.
if vim.fn.executable("tree-sitter") == 1 and vim.fn.executable("cc") == 1 then
  ts.install(languages)
end

vim.treesitter.language.register("yaml", { "yaml.ansible", "yaml.docker-compose", "yaml.helm-values" })

vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    local lang = vim.treesitter.language.get_lang(ev.match)
    if lang and vim.treesitter.language.add(lang) then
      vim.treesitter.start(ev.buf, lang)
      if vim.treesitter.query.get(lang, "indents") then
        vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end
  end,
})

-- Pin the enclosing keys/functions to the top while scrolling.
require("treesitter-context").setup({ mode = "cursor", max_lines = 3 })
vim.keymap.set("n", "<leader>ut", "<cmd>TSContext toggle<cr>", { desc = "Toggle treesitter context" })
