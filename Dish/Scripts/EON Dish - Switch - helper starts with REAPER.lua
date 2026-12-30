-- EON Dish: the switch "the helper starts with REAPER", on or off (lit = on). On, REAPER starts Dish's background
-- helper each time it opens, through EON's start-up list (EON Home shows the same switch). Off, start the helper
-- yourself: its action, or Start in the options window. The first "put on" turns it on.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("switch", "auto")
