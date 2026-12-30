-- EON Dish: the GainKits of this song become Dish, with everything set on them: gain, filters, trims, the key, the
-- name, the look, and their automation. A song without Dish gets Dish put on at the same time. A GainKit that stands
-- between other plugins stays, because Dish's top comes first on a track and the sound would change. One undo step.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("gainkit")
