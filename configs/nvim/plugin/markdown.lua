-- In-buffer Markdown rendering, for notes and agent plans.
local block = "\u{2588}"
local numbers = { "\u{f026b}", "\u{f026c}", "\u{f026d}", "\u{f026e}", "\u{f026f}", "\u{f0270}" }

local heading_icons, hover_icons = {}, {}
for level, number in ipairs(numbers) do
  heading_icons[level] = block:rep(level) .. " " .. number .. " "
  hover_icons[level] = block:rep(level) .. " "
end

require("render-markdown").setup({
  render_modes = { "n", "no", "i", "v", "V", "\22", "r", "x", "c" },
  completions = { lsp = { enabled = true } },
  checkbox = { enabled = false },
  sign = { enabled = false },
  heading = {
    border = true,
    sign = false,
    width = "block",
    right_pad = 2,
    min_width = 30,
    position = "inline",
    icons = heading_icons,
  },
  code = {
    sign = false,
    width = "block",
    position = "right",
    language_pad = 2,
    right_pad = 2,
    min_width = 40,
    border = "thin",
    above = "\u{2584}",
    below = "\u{2580}",
    inline_pad = 1,
  },
  latex = { converter = "latex2text" },
  bullet = { icons = { "\u{f444}" } },
  overrides = {
    buftype = {
      -- LSP hover windows
      nofile = {
        anti_conceal = { enabled = false },
        win_options = { conceallevel = { rendered = 3 }, concealcursor = { rendered = "n" } },
        code = {
          style = "normal",
          width = "full",
          right_pad = 0,
          border = "thick",
          highlight = "RenderMarkdownCodeNoFile",
        },
        heading = { border = false, icons = hover_icons },
      },
    },
  },
})
vim.keymap.set("n", "<leader>um", "<cmd>RenderMarkdown toggle<cr>", { desc = "Toggle Markdown rendering" })
