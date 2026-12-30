-- EON Dish: the switch "record row at the bottom", on or off (lit = on). On: the row with record, input, IN FX, FX,
-- monitor and the scroll arrows stands at the bottom of every all-Dish strip. Off: at the top. One setting for every
-- song; the mixer follows within a second while the helper runs.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("switch", "row")
