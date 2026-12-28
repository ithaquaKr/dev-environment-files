-- Remember the session the Mac app shows and the one before it, on any host,
-- for the `last_session` action. Started by autostart.lua; run by hand with:
--   rex do ~/.config/rex/scripts/session-tracker.lua
--
-- Each server only knows its own focus history, and no event says which session
-- the app shows. The app does save it in its preferences right away, so poll
-- that. The key is undocumented: if cmd+shift+l stops working after an app
-- update, check that it still exists.

package.path = os.getenv("HOME") .. "/.config/rex/?.lua;" .. package.path
local util = require("util")

local READ = [[defaults export com.superlogical.rex - |
  plutil -extract 'Workspace\.lastFocusedSession' raw -o - - | base64 -d]]

-- The label of the host that has a session. The app's own ID for the host isn't
-- one that Rex's API knows.
local function host_of(session_id)
  for _, label in ipairs(rex.servers()) do
    local list = rex.server(label).call("session.list", {})
    for _, s in ipairs(list and list.sessions or {}) do
      if s.session_id == session_id then return label end
    end
  end
end

local state = util.read_json(util.SESSIONS) or {}

rex.every(1, function()
  local r = rex.exec({ "/bin/sh", "-c", READ }, { timeout = 5 })
  local seen = r and r.ok and rex.json.decode(r.stdout)
  if not seen or not seen.sessionID then return end
  if state.current and state.current.id == seen.sessionID then return end
  local host
  if seen.externalServerID then
    host = host_of(seen.sessionID)
    if not host then return end -- host away for a moment: try again next time
  end
  state = {
    current  = { id = seen.sessionID, host = host },
    previous = state.current,
  }
  util.write_json(util.SESSIONS, state)
end)
