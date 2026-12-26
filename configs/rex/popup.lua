-- Popup terminals: floating shells named "Term 1" to "Term 9", per window.
--   cmd+j           show the one used last (Term 1 at first), or hide it
--   cmd+1 .. cmd+9  while a popup has focus: go to that one, creating it if
--                   needed. Anywhere else these keys still switch tabs.
--   cmd+;           show or hide lazygit, in a larger popup
-- Hidden popups keep running; exit the program to close one.

local util = require("util")

-- x, y, width, height
local TERM_BOUNDS = { 0.2, 0.25, 0.6, 0.45 }
local LAZYGIT_BOUNDS = { 0.05, 0.05, 0.9, 0.9 }
local LAZYGIT = "lazygit"

local function set_state(ctx, popup, state)
  return rex.call("session.set_layer_state", {
    session_id = ctx.session_id,
    layer_id   = popup.layer_id,
    state      = state,
    focus      = state == "normal" or nil,
  })
end

-- The window ctx is in and its popups, front one last.
local function find(ctx)
  local view, err = rex.session.view{}
  if not view then return nil, nil, err end
  local w = util.window_of(view, ctx.block_id)
  local popups = {}
  for _, layer in ipairs(w and w.layers or {}) do
    if layer.kind ~= "tiled" then
      local label, focused
      for _, b in ipairs(layer.blocks or {}) do
        if b.label == LAZYGIT or (b.label or ""):match("^Term %d$") then label = b.label end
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

local function show(ctx, w, popups, label)
  local target
  for _, p in ipairs(popups) do
    if p.label == label then target = p end
  end
  local result, err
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
  run      = function(ctx, args)
    local w, popups, err = find(ctx)
    if not popups then return nil, err end
    local last = "Term 1"
    for _, p in ipairs(popups) do
      if p.label ~= LAZYGIT then
        if p.focused and not p.hidden then return set_state(ctx, p, "minimized") end
        last = p.label
      end
    end
    return show(ctx, w, popups, last)
  end,
}

rex.action{
  name     = "popup_lazygit",
  title    = "Toggle Popup Lazygit",
  category = "Pane",
  run      = function(ctx, args)
    local w, popups, err = find(ctx)
    if not popups then return nil, err end
    for _, p in ipairs(popups) do
      if p.label == LAZYGIT and p.focused and not p.hidden then return set_state(ctx, p, "minimized") end
    end
    return show(ctx, w, popups, LAZYGIT)
  end,
}

-- cmd+1 .. cmd+9: these replace Rex's own tab shortcuts, so outside a popup the
-- app is asked to run its own "Go to Tab". Focusing the window on the server
-- isn't enough: the app keeps showing the tab it is on.
rex.action{
  name     = "popup_or_tab",
  title    = "Go to Popup Terminal or Tab",
  category = "Pane",
  args     = { index = "number" },
  run      = function(ctx, args)
    local index = math.floor(args.index)
    local w, popups = find(ctx)
    for _, p in ipairs(popups or {}) do
      if p.focused then return show(ctx, w, popups, "Term " .. index) end
    end
    rex.client.queue("client.tab.goto", { index = index })
  end,
}

rex.bind("cmd+j", "popup")
rex.bind("cmd+;", "popup_lazygit")
for index = 1, 9 do
  rex.bind("cmd+[Digit" .. index .. "]", "popup_or_tab", { index = index })
end
