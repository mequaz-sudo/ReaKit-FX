-- EON Dish: put Dish on the selected tracks, each as what the song's wiring makes it (a Track, or a Bus when tracks
-- with Dish feed it). Only these tracks change; the master gets its Dish if the song had none. One undo step.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("selected", "auto")
