-- Popups, one of each per tab, so they stay with the Neovim in that tab.
--   cmd+j  show or hide the terminal
--   cmd+;  show or hide lazygit, in a larger popup
-- Hidden popups keep running; exit the program to close one.

local util = require("util")

-- x, y, width, height
local TERM_BOUNDS = { 0.2, 0.25, 0.6, 0.45 }
local LAZYGIT_BOUNDS = { 0.05, 0.05, 0.9, 0.9 }
local TERM = "Term 1"
local LAZYGIT = "lazygit"

local function set_state(ctx, popup, state)
  return rex.call("session.set_layer_state", {
    session_id = ctx.session_id,
    layer_id   = popup.layer_id,
    state      = state,
    focus      = state == "normal" or nil,
  })
end

-- The window ctx is in and its popups.
local function find(ctx)
  local view, err = rex.session.view{}
  if not view then return nil, nil, err end
  local w = util.window_of(view, ctx.block_id)
  local popups = {}
  for _, layer in ipairs(w and w.layers or {}) do
    if layer.kind ~= "tiled" then
      local label, focused
      for _, b in ipairs(layer.blocks or {}) do
        if b.label == TERM or b.label == LAZYGIT then label = b.label end
        focused = focused or b.block_id == ctx.block_id
      end
      if label then
        popups[#popups + 1] = {
          layer_id = layer.layer_id,
          label    = label,
          focused  = focused,
          hidden   = layer.state == "minimized",
        }
      end
    end
  end
  return w, popups
end

-- Hides the popup if it has focus; otherwise shows it, creating it if needed.
local function toggle(ctx, label)
  local w, popups, err = find(ctx)
  if not popups then return nil, err end
  local target
  for _, p in ipairs(popups) do
    if p.label == label then target = p end
  end
  if target and target.focused and not target.hidden then
    return set_state(ctx, target, "minimized")
  end
  local result
  if target then
    result, err = set_state(ctx, target, "normal")
  else
    local options = { cwd = util.block_cwd(ctx.session_id, ctx.block_id) }
    if label == LAZYGIT then options.command = { "lazygit" } end
    result, err = rex.session.new_layer{
      window_id = w and w.window_id,
      bounds    = label == LAZYGIT and LAZYGIT_BOUNDS or TERM_BOUNDS,
      focus     = true,
      layout    = rex.layout.block{
        flavor  = util.SHELL,
        label   = label,
        options = options,
      },
    }
  end
  if not result then return nil, err end
  -- One popup on screen at a time.
  for _, p in ipairs(popups) do
    if p ~= target and not p.hidden then set_state(ctx, p, "minimized") end
  end
  return result
end

rex.action{
  name     = "popup",
  title    = "Toggle Popup Terminal",
  category = "Pane",
  run      = function(ctx) return toggle(ctx, TERM) end,
}

rex.action{
  name     = "popup_lazygit",
  title    = "Toggle Popup Lazygit",
  category = "Pane",
  run      = function(ctx) return toggle(ctx, LAZYGIT) end,
}

rex.bind("cmd+j", "popup")
rex.bind("cmd+;", "popup_lazygit")
