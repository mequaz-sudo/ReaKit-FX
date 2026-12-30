-- EON Dish: one switch that turns everything Dish does to the sound off, on every track of the song, and back on as it
-- was set: the color, the blending on the master, GLUE and the leak (lit = off). One undo step. The CONSOLE key on the
-- master says COLD while it is off.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local here = ({ reaper.get_action_context() })[2]:match("^(.*[/\\])")
local O = dofile(here .. "dish_ops.lua")
O.run("cold")
