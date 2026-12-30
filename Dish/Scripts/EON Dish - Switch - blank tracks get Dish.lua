-- EON Dish: the switch "blank tracks get Dish", on or off (lit = on). It says what "put on / update" does with a track
-- that makes no sound; nothing changes until then. Kept with the song.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("switch", "blank")
