-- EON Dish: the switch "all-Dish strip", on or off (lit = on). On: a Dish track's mixer strip is all Dish, with Dish's
-- own fader (needs EON's free copy of the default theme, and the helper running). Off: REAPER's own strip. Acts at
-- once, one undo step. Kept with the song.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("switch", "strip")
