-- EON Dish: the switch "start with the color on", on or off (lit = on). On: a Dish that "Put on" adds starts with its
-- WARM on, and the master's with CONSOLE on. Off: they start off, so the song sounds as it was. One setting for every
-- song. A Dish that is already on the song is never touched by it.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("switch", "color")
