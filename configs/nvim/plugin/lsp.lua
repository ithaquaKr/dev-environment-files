-- LSP through vim.lsp.enable(); nvim-lspconfig only supplies the defaults.
-- Mason only installs binaries (:Mason) and puts them on PATH.
require("mason").setup()

-- Filetypes that Neovim does not detect by itself.
vim.filetype.add({
  filename = {
    ["docker-compose.yml"] = "yaml.docker-compose",
    ["docker-compose.yaml"] = "yaml.docker-compose",
    ["compose.yml"] = "yaml.docker-compose",
    ["compose.yaml"] = "yaml.docker-compose",
  },
  pattern = {
    [".*/templates/.*%.tpl"] = "helm",
    [".*/templates/.*%.ya?ml"] = function(path)
      return vim.fs.root(path, "Chart.yaml") and "helm" or nil
    end,
    ["helmfile.*%.ya?ml"] = "helm",
    [".*/values.*%.ya?ml"] = "yaml.helm-values",
    [".*/group_vars/.*%.ya?ml"] = "yaml.ansible",
    [".*/host_vars/.*%.ya?ml"] = "yaml.ansible",
    [".*/playbooks/.*%.ya?ml"] = "yaml.ansible",
    [".*/playbook.*%.ya?ml"] = "yaml.ansible",
    [".*/roles/.*/tasks/.*%.ya?ml"] = "yaml.ansible",
    [".*/roles/.*/handlers/.*%.ya?ml"] = "yaml.ansible",
    [".*/roles/.*/defaults/.*%.ya?ml"] = "yaml.ansible",
  },
})

-- The schema catalogs are large, so read them only when a server starts.
vim.lsp.config("yamlls", {
  before_init = function(_, config)
    config.settings.yaml.schemas =
      vim.tbl_extend("force", require("schemastore").yaml.schemas(), config.settings.yaml.schemas or {})
  end,
  settings = {
    redhat = { telemetry = { enabled = false } },
    yaml = {
      keyOrdering = false,
      -- Ansible's `!vault` tag, for vault values in plain YAML files.
      customTags = { "!vault scalar" },
      schemaStore = { enable = false, url = "" },
    },
  },
})
vim.lsp.config("jsonls", {
  before_init = function(_, config)
    config.settings.json.schemas = require("schemastore").json.schemas()
  end,
  settings = { json = { validate = { enable = true } } },
})
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
      diagnostics = { globals = { "rex" } },
    },
  },
})

vim.lsp.enable({
  "ansiblels",
  "astro",
  "bashls",
  "docker_compose_language_service",
  "dockerls",
  "gopls",
  "helm_ls",
  "jsonls",
  "lua_ls",
  "phpactor",
  "pyright",
  "ruff",
  "terraformls",
  "vtsls",
  "yamlls",
})

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { source = "if_many", spacing = 4 },
})

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local function map(lhs, rhs, desc, opts)
      vim.keymap.set("n", lhs, rhs, vim.tbl_extend("force", { buffer = ev.buf, desc = desc }, opts or {}))
    end
    local function jump(name)
      return function()
        require("fzf-lua")[name]({ jump1 = true, ignore_current_line = true })
      end
    end
    map("gd", jump("lsp_definitions"), "Goto definition")
    map("gr", jump("lsp_references"), "References", { nowait = true })
    map("gI", jump("lsp_implementations"), "Goto implementation")
    map("gy", jump("lsp_typedefs"), "Goto type definition")
    map("gD", vim.lsp.buf.declaration, "Goto declaration")
    map("<leader>cr", vim.lsp.buf.rename, "Rename")
    map("<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
    vim.keymap.set({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { buffer = ev.buf, desc = "Code action" })

    vim.lsp.completion.enable(true, ev.data.client_id, ev.buf)
  end,
})
