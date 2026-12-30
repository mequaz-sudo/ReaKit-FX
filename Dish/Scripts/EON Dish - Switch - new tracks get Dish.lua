-- EON Dish: the switch "new tracks get Dish", on or off (lit = on; off at first). On: a track you make in a song with
-- Dish gets Dish by itself, a moment after you made it, as an undo step of its own. The helper does it, so it has to
-- run. A song without Dish is left alone, unless it has no tracks yet. One setting for every song.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("switch", "new")
