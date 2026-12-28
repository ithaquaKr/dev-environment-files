-- Custom actions: named Lua functions, shown in the command palette.
-- Docs: https://www.superlogical.com/rex/docs/customize/actions

local util = require("util")

-- tmux: bind o run-shell "open #{pane_current_path}"
rex.action{
  name     = "open_cwd",
  title    = "Open Current Directory in File Manager",
  category = "Pane",
  run      = function(ctx, args)
    local cwd = util.block_cwd(ctx.session_id, ctx.block_id)
    if not cwd then return nil end
    rex.exec({ util.is_mac() and "open" or "xdg-open", cwd })
  end,
}

-- vim-tmux-navigator: ctrl+h/j/k/l go to Neovim when it is in the
-- foreground, otherwise move focus between Rex panes. Neovim moves focus
-- back out to Rex at its edges (~/.config/nvim/plugin/keymaps.lua).
local NAV_KEYS = { left = "h", down = "j", up = "k", right = "l" }

local function is_vim(session_id, block_id)
  local p = rex.block.call(util.TERMINAL, "process", { session_id = session_id, block_id = block_id })
  local fg = p and p.foreground
  if not fg then return false end
  for _, s in ipairs({ fg.name, fg.argv0, fg.invoked_path }) do
    local base = type(s) == "string" and s:match("([^/]+)$")
    if base and base:match("^n?vim$") then return true end
  end
  return false
end

rex.action{
  name     = "navigate",
  title    = "Navigate Pane (Neovim-aware)",
  category = "Pane",
  args     = { direction = "string" },
  run      = function(ctx, args)
    -- Server calls rather than rex.client.queue, so this works no matter
    -- which client pressed the key.
    if is_vim(ctx.session_id, ctx.block_id) then
      return util.send_ctrl_key(ctx.session_id, ctx.block_id, NAV_KEYS[args.direction])
    end
    return rex.session.focus_direction{ session_id = ctx.session_id, direction = args.direction }
  end,
}

-- Show a session in the Mac app. session.select only finds sessions on the
-- server it is asked through, so ask through the host that has the session
-- (label), or this Mac's own server (nil).
local function show_session(id, label)
  local rex_on = { util.REX_BIN }
  if label then rex_on = { util.REX_BIN, "-S", label } end
  local function argv(...)
    local t = { unpack(rex_on) }
    for _, arg in ipairs({ ... }) do t[#t + 1] = arg end
    return t
  end

  local r = rex.exec(argv("client", "ls", "--json"), { timeout = 5 })
  local found = r and r.ok and rex.json.decode(r.stdout)
  for _, c in ipairs(found and (found.clients or found) or {}) do
    if c.info and c.info.kind == "app" and c.info.platform == "macos" then
      -- Detached: the app may be waiting for this action to finish.
      local h, err = rex.exec.start(
        argv("-C", c.client_id, "do", "session.select", "session_id=" .. id),
        { detach = true, stdout = false, stderr = false }
      )
      if not h then return nil, err end
      return { session_id = id }
    end
  end
  return nil, "the Rex app is not connected to " .. (label or "this Mac")
end

-- tmux switch-client -l: jump back to the session shown before this one, on any
-- host. Pressing again toggles back. scripts/session-tracker.lua records them.
rex.action{
  name     = "last_session",
  title    = "Go to Last Session",
  category = "Session",
  run      = function(ctx, args)
    local state = util.read_json(util.SESSIONS) or {}
    -- The tracker polls, so right after a switch `current` is still the
    -- session we came from.
    local target = state.current
    if target and target.id == ctx.session_id then target = state.previous end
    if not target then error("no previous session recorded yet") end

    local ok, err = show_session(target.id, target.host)
    if not ok then error(err) end
    return ok
  end,
}
