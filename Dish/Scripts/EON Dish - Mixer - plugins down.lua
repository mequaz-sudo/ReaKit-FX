-- EON Dish: every mixer strip's plugins scroll one step down, all together. The small arrows on an all-Dish strip run
-- this. Give it a key and hold the key to keep going; twice quickly with the mouse goes all the way.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local here = ({ r.get_action_context() })[2]:match("^(.*[/\\])")
dofile(here .. "dish_scroll.lua")(r, here, 1)
r.defer(function() end)
