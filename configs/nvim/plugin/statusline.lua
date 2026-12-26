-- Statusline: mode, branch, file on the left; state and position on the right.
-- Parts with nothing to say are hidden, and narrow windows drop the least
-- important ones first. Colors come from the colorscheme's own groups.
local statusline = require("mini.statusline")
local icons = {
  branch = "\u{e0a0}",
  error = "\u{f015a}",
  warn = "\u{f002a}",
  info = "\u{f02fd}",
  hint = "\u{f0336}",
  lock = "\u{f033e}",
}

local function set_highlights()
  local base = vim.api.nvim_get_hl(0, { name = "StatusLine", link = false })
  local function def(name, from, extra)
    local fg = vim.api.nvim_get_hl(0, { name = from, link = false }).fg
    vim.api.nvim_set_hl(0, "Stl" .. name, vim.tbl_extend("force", { fg = fg, bg = base.bg }, extra or {}))
  end
  def("Dim", "Comment")
  def("File", "Normal", { bold = true })
  def("Branch", "Function")
  def("Modified", "DiagnosticWarn")
  def("Alert", "DiagnosticError", { bold = true })
  def("Add", "GitSignsAdd")
  def("Change", "GitSignsChange")
  def("Delete", "GitSignsDelete")
  def("Error", "DiagnosticError")
  def("Warn", "DiagnosticWarn")
  def("Info", "DiagnosticInfo")
  def("Hint", "DiagnosticHint")
end
set_highlights()

local function part(group, text)
  return ("%%#Stl%s#%s"):format(group, (text:gsub("%%", "%%%%")))
end

-- "dir/" dimmed, then the file name; oil shows the directory it lists.
local function file()
  local name = vim.api.nvim_buf_get_name(0)
  if vim.bo.filetype == "oil" then
    local dir = require("oil").get_current_dir() or name
    return part("File", vim.fn.fnamemodify(dir, ":~"))
  elseif vim.bo.buftype == "terminal" then
    return part("Dim", "terminal")
  elseif name == "" then
    return part("Dim", "[No Name]") .. (vim.bo.modified and part("Modified", " ●") or "")
  end
  local path = vim.fn.fnamemodify(name, ":~:.")
  local dir, base = path:match("^(.*/)([^/]*)$")
  if dir and statusline.is_truncated(110) then
    dir = vim.fn.pathshorten(dir)
  end
  local out = (dir and not statusline.is_truncated(60) and part("Dim", dir) or "") .. part("File", base or path)
  if vim.bo.modified then
    out = out .. part("Modified", " ●")
  end
  if vim.bo.readonly or not vim.bo.modifiable then
    out = out .. part("Dim", " " .. icons.lock)
  end
  return out
end

local function counts(items)
  local out = {}
  for _, item in ipairs(items) do
    local group, prefix, count = item[1], item[2], item[3]
    if count and count > 0 then
      out[#out + 1] = part(group, prefix .. count)
    end
  end
  return table.concat(out, " ")
end

local function diff()
  local git = vim.b.gitsigns_status_dict or {}
  return counts({ { "Add", "+", git.added }, { "Change", "~", git.changed }, { "Delete", "-", git.removed } })
end

local function diagnostics()
  local n, s = vim.diagnostic.count(0), vim.diagnostic.severity
  return counts({
    { "Error", icons.error .. " ", n[s.ERROR] },
    { "Warn", icons.warn .. " ", n[s.WARN] },
    { "Info", icons.info .. " ", n[s.INFO] },
    { "Hint", icons.hint .. " ", n[s.HINT] },
  })
end

local function search()
  if vim.v.hlsearch == 0 then
    return ""
  end
  local ok, found = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 50 })
  if not ok or not found.total or found.total == 0 then
    return ""
  end
  return part("Dim", ("search %d/%d"):format(found.current, found.total))
end

local function filetype()
  local ft = vim.bo.filetype
  if ft == "" or ft == "oil" or vim.bo.buftype == "terminal" or statusline.is_truncated(80) then
    return ""
  end
  return part("Dim", (MiniIcons.get("filetype", ft)) .. " " .. ft)
end

local function active()
  local mode, mode_hl = statusline.section_mode({ trunc_width = 80 })
  local branch = vim.b.gitsigns_head or vim.g.gitsigns_head or ""
  if #branch > 30 then
    branch = vim.fn.strcharpart(branch, 0, 29) .. "…"
  end
  local macro = vim.fn.reg_recording()

  local function join(parts)
    return table.concat(
      vim.tbl_filter(function(p)
        return p ~= ""
      end, parts),
      "  "
    )
  end
  local left = join({
    ("%%#%s# %s %%#StlDim#"):format(mode_hl, mode:upper()),
    branch ~= "" and not statusline.is_truncated(80) and part("Branch", icons.branch .. " " .. branch) or "",
    file(),
  })
  local right = join({
    macro ~= "" and part("Alert", "● REC @" .. macro) or "",
    search(),
    diagnostics(),
    diff(),
    vim.g.autoformat == false and part("Modified", "format off") or "",
    filetype(),
    "%#StlDim#" .. (vim.bo.filetype == "oil" and "%l/%L " or "%l:%v  %P "),
  })
  return left .. "%#StlDim#%<%=" .. right
end

statusline.setup({ content = { active = active } })

local group = vim.api.nvim_create_augroup("statusline", {})
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })
local function redraw()
  vim.schedule(function()
    vim.cmd.redrawstatus()
  end)
end
vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave", "DiagnosticChanged" }, {
  group = group,
  callback = redraw,
})
vim.api.nvim_create_autocmd("User", { group = group, pattern = "GitSignsUpdate", callback = redraw })
