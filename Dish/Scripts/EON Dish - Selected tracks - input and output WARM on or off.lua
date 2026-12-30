-- EON Dish: both WARMs, the one at the top and the FADER's, on the selected tracks. Any of them on: all go off. All
-- off: all go on. One undo step.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("warm_selected", "both")
