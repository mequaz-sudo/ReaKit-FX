-- EON Dish: take Dish off the whole song in front. Every plugin goes, the headphone track too, and every track setting
-- that was changed is put back. One undo step. REAPER's faders were never moved.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("take_off")
