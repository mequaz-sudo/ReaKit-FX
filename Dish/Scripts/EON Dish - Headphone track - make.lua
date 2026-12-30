-- EON Dish: make the headphone track (or, when it is there, add the sends of tracks that are new). Put Dish on first.
-- One track, HEADPHONES, outside the mix; every Dish track sends it a clean copy that the faders do not move.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("headphones", true)
