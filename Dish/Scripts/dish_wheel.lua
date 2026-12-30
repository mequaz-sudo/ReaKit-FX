-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

return function(r, L, here)
  local W = {}
  if not (r.JS_WindowMessage_Intercept and r.JS_WindowMessage_Peek and r.JS_Window_FromPoint and r.GetThingFromPoint) then
    W.tick = function() end; W.stop = W.tick
    return W
  end
  local MSG = "WM_MOUSEWHEEL"
  local ROW = { ["mcp.recarm"] = true, ["mcp.recinput"] = true, ["mcp.recmon"] = true, ["mcp.fxin"] = true, ["mcp.fx"] = true }
  local SLOT
  local on, seen, zone, slot, lx, ly, acc = nil, nil, nil, nil, nil, nil, 0
  function W.mouse() return r.GetMousePosition() end
  function W.down() return r.JS_Mouse_GetState(1) & 1 == 1 end
  local function slots()
    if SLOT == nil then local f = loadfile(here .. "ReaKit FX - Mixer slot.lua"); SLOT = f and f({ r = r }) or false end
    return SLOT
  end
  local function scale()
    local ok, s = r.ThemeLayout_GetLayout("mcp", -3); s = ok and tonumber(s) or 256
    return (s and s >= 128 and s <= 2048) and s / 256 or 1
  end

  local function arrow(tr, info, x, y)
    if info ~= "mcp" and info ~= "master.mcp" or not L.theme_on then return end
    local k = scale(); local px = r.GetMediaTrackInfo_Value(tr, "I_MCPSCREENX"); local w = r.GetMediaTrackInfo_Value(tr, "I_MCPW"); local at = (x - px) / k; w = w / k
    local function named(ax, dy) local t2, i2 = r.GetThingFromPoint(math.floor(px + ax * k), math.floor(y + dy * k)); return t2 == tr and i2 or "" end
    if tr == r.GetMasterTrack(0) then
      w = w - 32; if not (named(w / 2, 0):find("mcp%.pan$") or named(w / 2 - 10, 0):find("mcp%.pan$")) then return end
      return at >= 3 and at <= 27 and -1 or at >= w - 27 and at <= w - 3 and 1 or nil
    end
    local s = L.of(tr); if not (s and s.lay) then return end
    if select(2, r.GetSetMediaTrackInfo_String(tr, "P_MCP_LAYOUT", "", false)) == "Dish bus" then
      if named(16, 0) ~= "mcp.fx" then return end
      return at >= w - 54 and at <= w - 30 and -1 or at >= w - 28 and at <= w - 4 and 1 or nil
    end
    local fx = w < 72 and 16 or 42; if named(fx, 0) == "mcp.fx" or named(fx, -17) ~= "mcp.fx" then return end
    at = at - w / 2; return at >= -26 and at <= -2 and -1 or at >= 2 and at <= 26 and 1 or nil
  end
  local was, press = false, nil
  local function held(x, y)
    local d = W.down()
    if d and not was then
      local h = r.JS_Window_FromPoint(x, y); press = nil
      if h and r.JS_Window_GetClassName(h) == "REAPERMCPDisplay" then
        local tr, info = r.GetThingFromPoint(x, y); local dir = tr and arrow(tr, info, x, y)
        if dir then press = { dir = dir, x = x, y = y, at = r.time_precise() + 0.4 } end
      end
    elseif not d then
      if press and press.went then r.SetExtState("EON_Dish", "scroll_held", string.format("%.4f", r.time_precise()), false) end
      press = nil
    elseif press and (math.abs(x - press.x) > 14 or math.abs(y - press.y) > 10) then press = nil
    elseif press and r.time_precise() >= press.at and slots() then

      r.SetExtState("EON_Dish", "scroll_held", string.format("%.4f", r.time_precise() + 0.6), false); press.went = true
      SLOT.max = math.max(2, math.min(SLOT.longest(), 32)); SLOT.n = tonumber(r.GetExtState("EON_ReaKitDock", "slot_n")) or SLOT.n
      local n = math.max(1, math.min(SLOT.max, SLOT.n + press.dir))
      if n ~= SLOT.n then SLOT.go(n) end
      press.at = r.time_precise() + 0.12
    end
    was = d
  end
  local function where(x, y)
    local tr, info = r.GetThingFromPoint(x, y)
    if not tr or not info then return end
    if tr == r.GetMasterTrack(0) then return arrow(tr, info, x, y) and "row" or nil end
    if info:sub(1, 3) ~= "mcp" then return end
    local s = L.of(tr); if not s then return end
    if info:find("^mcp%.fxembed") then return s.slot and L.hovers(s.slot) and "list" or nil, s.slot end
    if not (L.theme_on and s.lay) then return end
    if ROW[info] then return "row" end
    if info ~= "mcp" then return end

    local k = scale()
    for _, dy in ipairs({ 0, -16, -30 }) do
      for dx = -84, 84, 12 do
        local t2, i2 = r.GetThingFromPoint(x + math.floor(dx * k), y + math.floor(dy * k))
        if t2 == tr and ROW[i2] then return "row" end
      end
    end
  end
  local function let_go()
    if on then r.JS_WindowMessage_Release(on, MSG); on = nil end
    acc = 0
  end
  local function take(h)
    if r.JS_WindowMessage_Intercept(h, MSG, false) == 1 then on = h; seen = select(3, r.JS_WindowMessage_Peek(h, MSG)) end
  end
  local function act(delta)
    acc = acc + delta
    local n = acc > 0 and acc // 120 or -(-acc // 120); if n == 0 then return end
    acc = acc - n * 120
    if zone == "list" then L.wheel(slot, n) return end
    if not slots() then return end
    SLOT.step(-n); SLOT.tick()

  end
  function W.tick()
    local x, y = W.mouse(); held(x, y)
    local look = x ~= lx or y ~= ly or L.ticks % 5 == 0
    if look then
      lx, ly = x, y
      local h, z, k = r.JS_Window_FromPoint(x, y), nil, nil
      if h and r.JS_Window_GetClassName(h) == "REAPERMCPDisplay" then z, k = where(x, y) end
      if z ~= zone or k ~= slot then acc = 0 end
      zone, slot = z, k
      if on and (not z or on ~= h) then let_go() end
      if z and not on then take(h) end
    end
    if on then
      local ok, _, t, _, delta = r.JS_WindowMessage_Peek(on, MSG)
      if ok and t ~= seen then
        seen = t; if delta >= 32768 then delta = delta - 65536 end
        act(delta)
      end
    end
  end
  W.stop = let_go
  function W.state() return on and zone or "" end
  return W
end
