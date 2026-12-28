-- Shared helpers for actions and scripts.

local M = {}

M.TERMINAL = "com.superlogical.terminal"
M.SHELL = "com.superlogical.terminal.shell"

-- Written by scripts/session-tracker.lua, read by the `last_session` action.
M.SESSIONS = os.getenv("HOME") .. "/.cache/rex-sessions.json"

-- The server's PATH may not include the CLI, so fall back to the app bundle.
M.REX_BIN = "rex"
for _, path in ipairs({
  os.getenv("HOME") .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex",
  "/opt/homebrew/bin/rex",
  "/usr/local/bin/rex",
}) do
  local f = io.open(path)
  if f then f:close(); M.REX_BIN = path; break end
end

function M.is_mac()
  local f = io.open("/System/Library/CoreServices/SystemVersion.plist")
  if f then f:close() end
  return f ~= nil
end

function M.read_json(path)
  local f = io.open(path)
  if not f then return nil end
  local value = rex.json.decode(f:read("*a"))
  f:close()
  return value
end

-- Through a temporary file, so a reader never sees half of it.
function M.write_json(path, value)
  local f = io.open(path .. ".tmp", "w")
  if not f then return end
  f:write(rex.json.encode(value) or "{}")
  f:close()
  os.rename(path .. ".tmp", path)
end

-- Turn a terminal pwd URL (file://host/path) into a plain path.
function M.url_to_path(url)
  if not url then return nil end
  local path = url:gsub("^file://[^/]*", "")
  path = path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
  return path ~= "" and path or "/"
end

-- The working directory of a terminal block, as a plain path.
function M.block_cwd(session_id, block_id)
  local r = rex.block.call(M.TERMINAL, "pwd", { session_id = session_id, block_id = block_id })
  return r and M.url_to_path(r.pwd)
end

-- Find the window (from session.view) that holds a block.
function M.window_of(view, block_id)
  for _, w in ipairs(view.windows or {}) do
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id == block_id then return w end
      end
    end
  end
end

-- Every block id in a window, across tiled and floating layers.
function M.window_blocks(w)
  local ids = {}
  for _, layer in ipairs(w.layers or {}) do
    for _, b in ipairs(layer.blocks or {}) do
      ids[#ids + 1] = b.block_id
    end
  end
  return ids
end

-- Type ctrl+<letter> into a terminal block, as a real key press and release,
-- so programs using the kitty keyboard protocol (Neovim) see the right key.
function M.send_ctrl_key(session_id, block_id, letter)
  local key = {
    key = "key_" .. letter,
    mods = "ctrl",
    consumed_mods = "",
    text = "",
    unshifted_codepoint = string.byte(letter),
    composing = false,
  }
  for _, action in ipairs({ "press", "release" }) do
    key.action = action
    local ok, err = rex.call("block.event", {
      session_id = session_id,
      block_id = block_id,
      event = { type = "key", payload = key },
    })
    if not ok then return nil, err end
  end
  return true
end

return M
