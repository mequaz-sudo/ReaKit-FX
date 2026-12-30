-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

return function(r, here, dir)
  if not (r.JS_WindowMessage_Send and r.JS_Mouse_SetPosition) then
    r.ShowMessageBox("Scrolling every strip together needs the free js_ReaScriptAPI extension.\n\nGet it in ReaPack: Extensions > ReaPack > Browse packages, search for js_ReaScriptAPI, then restart REAPER.", "EON Dish", 0)
    return
  end
  local now = r.time_precise()
  local held = tonumber(r.GetExtState("EON_Dish", "scroll_held"))
  if held then r.DeleteExtState("EON_Dish", "scroll_held", false); if now - held < 0.4 then return end end
  local SLOT = assert(loadfile(here .. "ReaKit FX - Mixer slot.lua"))({ r = r })
  local d, t, took = r.GetExtState("EON_Dish", "scroll_last"):match("^(%S+) (%S+) (%S+)$")
  local keys = r.JS_VKeys_GetState and r.JS_VKeys_GetState(-0.5):sub(8):find("\1", 1, true)
  local twice = not keys and tonumber(d) == dir and now - t < math.max(0.35, took + 0.1)
  SLOT.max = math.max(2, math.min(SLOT.longest(), 32))
  local to = twice and (dir < 0 and 1 or SLOT.max) or math.max(1, math.min(SLOT.max, SLOT.n + dir))
  if to ~= SLOT.n then SLOT.go(to) end
  r.SetExtState("EON_Dish", "scroll_last", twice and "" or string.format("%d %.4f %.4f", dir, now, r.time_precise() - now), false)
end
