-- EON Dish: the helper. It runs in the background and keeps each Dish fader and REAPER's own fader and pan the same,
-- both ways, and works the track's buttons for Dish's keys. Put on starts it, and from then on it starts with REAPER.
-- Run it again to stop it (its toolbar button is lit while it runs).
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local _, path, sec, cmd = r.get_action_context()
local here = path:match("^(.*[/\\])")
local L = dofile(here .. "dish_link_core.lua")
local mk = loadfile(here .. "dish_wheel.lua"); local W = mk and mk()(r, L, here)
local mn = loadfile(here .. "dish_new.lua"); local NT = mn and mn()(r, L, here)
local mw = loadfile(here .. "dish_win.lua"); local WI = mw and mw()(r, L, here)
if r.set_action_options then r.set_action_options(1) end
local ID = string.format("%.6f", r.time_precise())
r.SetExtState("EON_Dish", "link_stop", "", false)
r.SetExtState("EON_Dish", "link_id", ID, false)

local function lamp(on) r.SetToggleCommandState(sec, cmd, on and 1 or 0); r.RefreshToolbar2(sec, cmd) end

local looked = 0
local function loop()
  if r.GetExtState("EON_Dish", "link_stop") == "1" then r.SetExtState("EON_Dish", "link_stop", "", false) return end
  if r.GetExtState("EON_Dish", "link_id") ~= ID then return end
  local now = r.time_precise()
  if next(L.st) == nil and not (WI and WI.busy()) and now - looked < (NT and r.GetExtState("EON_Dish", "new_tracks") == "1" and 0.03 or 0.5) then r.defer(loop) return end
  looked = now
  local ok, e = pcall(L.tick)
  if ok and W then local ok2 = pcall(W.tick); if not ok2 then pcall(W.stop); W = nil end end
  if ok and NT then local ok2, e2 = pcall(NT.tick); if not ok2 then NT = nil; r.ShowConsoleMsg("EON Dish: new tracks no longer get Dish until the helper starts again. " .. tostring(e2) .. "\n") end end
  if ok and WI then local ok2, e2 = pcall(WI.tick); if not ok2 then pcall(WI.stop); WI = nil; r.ShowConsoleMsg("EON Dish: its floating windows stopped, a click opens the plugin's own window until the helper starts again. " .. tostring(e2) .. "\n") end end
  if not ok then r.ShowConsoleMsg("EON Dish: the helper stopped. " .. tostring(e) .. "\n") return end
  r.SetExtState("EON_Dish", "link_beat", ID .. " " .. L.ticks, false)
  r.defer(loop)
end
lamp(true)
r.atexit(function()
  lamp(false); if W then pcall(W.stop) end; if WI then pcall(WI.stop) end; pcall(L.stop)
  if r.GetExtState("EON_Dish", "link_id") == ID then r.SetExtState("EON_Dish", "link_id", "", false) end
end)
loop()
