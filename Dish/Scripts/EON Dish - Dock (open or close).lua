-- EON Dish: the dock. One tab with the whole channel of the track you click, its top and its fader; run it again to
-- close it. The helper holds the tab, so it is started when it does not run. Windows, and js_ReaScriptAPI (ReaPack),
-- like our other docks.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local here = ({ r.get_action_context() })[2]:match("^(.*[/\\])")
if not (r.JS_Window_SetParent and r.GetOS():match("^Win")) then
  r.MB("The Dish dock works on Windows and needs js_ReaScriptAPI.\n\nExtensions > ReaPack > Browse packages: install js_ReaScriptAPI and restart REAPER.", "Dish", 0)
  return
end
local M = dofile(here .. "dish_common.lua")
r.SetExtState("EON_Dish", "dock_ask", "1", false)
M.start_link(here)
r.defer(function() end)
