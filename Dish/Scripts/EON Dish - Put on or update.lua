-- EON Dish: put Dish on the whole song in front, or bring it up to date. The window's first button. Every track
-- becomes what the window's list says (a new song: every track gets Dish). One undo step.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("update")
