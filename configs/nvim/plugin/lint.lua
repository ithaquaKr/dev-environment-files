-- Linters on open and save. Binaries come from Mason (:Mason).
-- Ansible (ansible-lint) and shell (shellcheck) are linted by their LSP servers.
local lint = require("lint")

lint.linters_by_ft = {
  dockerfile = { "hadolint" },
  go = { "golangcilint" },
  markdown = { "markdownlint-cli2" },
  sql = { "sqlfluff" },
  terraform = { "terraform_validate", "tflint" },
}
-- "-" reads the buffer from stdin, which is what nvim-lint's parser expects.
lint.linters["markdownlint-cli2"].args = { "--config", vim.env.HOME .. "/.markdownlint-cli2.yaml", "-" }

-- nvim-lint's own tflint parser matches paths against Neovim's working
-- directory and misses files in subdirectories; match in the file's directory.
lint.linters.tflint.args = { "--format=json" }
lint.linters.tflint.parser = function(output, buf)
  local ok, result = pcall(vim.json.decode, output)
  if not ok then
    return {}
  end
  local file = vim.fs.basename(vim.api.nvim_buf_get_name(buf))
  local severity = { error = vim.diagnostic.severity.ERROR, notice = vim.diagnostic.severity.INFO }
  local diagnostics = {}
  for _, issue in ipairs(result.issues or {}) do
    local range = issue.range
    if range.filename == file then
      table.insert(diagnostics, {
        lnum = range.start.line - 1,
        col = range.start.column - 1,
        end_lnum = range["end"].line - 1,
        end_col = range["end"].column - 1,
        severity = severity[issue.rule.severity] or vim.diagnostic.severity.WARN,
        source = "tflint",
        code = issue.rule.name,
        message = issue.message,
      })
    end
  end
  return diagnostics
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
  group = vim.api.nvim_create_augroup("lint", {}),
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" then
      return
    end
    -- Scheduled so the filetype is set. Run from the file's directory:
    -- Terraform and Go linters work on the module they are started in.
    vim.schedule(function()
      if vim.api.nvim_buf_is_valid(ev.buf) then
        vim.api.nvim_buf_call(ev.buf, function()
          lint.try_lint(nil, { cwd = vim.fs.dirname(vim.api.nvim_buf_get_name(ev.buf)) })
        end)
      end
    end)
  end,
})
