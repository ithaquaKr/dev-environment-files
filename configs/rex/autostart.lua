-- Start long-running `rex do` scripts once per server. Reloading the config
-- doesn't start duplicates: a script already running is left alone.

local util = require("util")

local here = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/rex/"

local scripts = {
  "tab-autoname.lua", -- name tabs after the focused pane's directory
}
if util.is_mac() then
  scripts[#scripts + 1] = "session-tracker.lua" -- for cmd+shift+l (last_session)
end

local function running(name)
  local r = rex.exec({ "pgrep", "-f", "rex do .*" .. name })
  return r and r.ok
end

for _, name in ipairs(scripts) do
  if not running(name) then
    local h, err = rex.exec.start(
      { util.REX_BIN, "do", "--all", here .. "scripts/" .. name },
      { detach = true, stdout = false, stderr = false }
    )
    if not h then rex.log("warn", "autostart " .. name .. ": " .. tostring(err)) end
  end
end
