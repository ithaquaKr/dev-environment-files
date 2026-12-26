-- Format on :w. <leader>uf toggles it, <leader>cf formats on demand.
local conform = require("conform")

local by_ft = {
  go = { "goimports", "gofumpt" },
  lua = { "stylua" },
  php = { "php-cs-fixer" },
  python = { "ruff_format" },
  sh = { "shfmt" },
  terraform = { "terraform_fmt" },
  tf = { "terraform_fmt" },
}
for _, ft in ipairs({
  "astro",
  "css",
  "html",
  "javascript",
  "javascriptreact",
  "json",
  "jsonc",
  "markdown",
  "scss",
  "typescript",
  "typescriptreact",
  "vue",
  "yaml",
}) do
  by_ft[ft] = { "prettier" }
end

vim.g.autoformat = true
conform.setup({
  formatters_by_ft = by_ft,
  formatters = {
    ["php-cs-fixer"] = {
      command = "php-cs-fixer",
      args = { "fix", "--rules=@PSR12", "$FILENAME" },
      stdin = false,
    },
  },
  format_on_save = function()
    if vim.g.autoformat then
      return { timeout_ms = 3000, lsp_format = "fallback" }
    end
  end,
})

vim.keymap.set({ "n", "x" }, "<leader>cf", function()
  conform.format({ timeout_ms = 3000, lsp_format = "fallback" })
end, { desc = "Format" })
vim.keymap.set("n", "<leader>uf", function()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify("Format on save: " .. (vim.g.autoformat and "on" or "off"))
  vim.cmd.redrawstatus()
end, { desc = "Toggle format on save" })
