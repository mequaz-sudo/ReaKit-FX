-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

return function(r, L, here)
  local N, P, O, copies = { made = 0 }, {}, nil, {}
  local get = r.GetMediaTrackInfo_Value
  local function note(p, proj)
    p.known, p.n = {}, r.CountTracks(proj)
    for i = 0, p.n - 1 do p.known[r.GetTrackGUID(r.GetTrack(proj, i))] = true end
    p.pend = nil
  end
  local function busy()
    if r.GetPlayState() & 4 ~= 0 then return true end
    if r.JS_Mouse_GetState and r.JS_Mouse_GetState(3) ~= 0 then return true end
    if r.JS_Window_GetFocus then
      local h = r.JS_Window_GetFocus()
      if h and r.JS_Window_GetClassName(h) == "Edit" then return true end
    end
    return false
  end
  local function tick()
    for i = #copies, 1, -1 do
      local q = copies[i]; local all = not r.ValidatePtr2(0, q.tr, "MediaTrack*") or L.ticks - q.t > 60
      if not all then
        all = true
        for _, kind in ipairs({ "INPUT", "FADER" }) do
          local fx = O.M.find(q.tr, kind)
          if fx and math.floor(O.M.val(q.tr, fx, "ch") + 0.5) ~= q.k then
            local P = { ch = O.M.rows(q.tr, fx).ch }
            for a = r.TrackFX_GetNumParams(q.tr, fx) - 1, 0, -1 do local _, n = r.TrackFX_GetParamName(q.tr, fx, a, ""); if n == "Own number (the plugin sets it)" then P.id = a break end end
            if not L.write(q.tr, fx, P, "ch", q.k) then all = false end
          end
        end
      end
      if all then table.remove(copies, i) end
    end
    if L.ticks % 10 ~= 0 then return end
    if r.GetExtState("EON_Dish", "new_tracks") ~= "1" then if next(P) then P = {} end return end
    local proj, file = r.EnumProjects(-1); if not proj then return end
    local p, c = P[proj], r.GetProjectStateChangeCount(proj)
    if not p or p.file ~= file then p = { file = file }; P[proj] = p; note(p, proj); p.c = c return end
    if c == p.c and not p.pend then return end
    p.c = c
    local fresh, still, n = {}, 0, r.CountTracks(proj)
    for i = 0, n - 1 do
      local tr = r.GetTrack(proj, i); local g = r.GetTrackGUID(tr)
      if p.known[g] then still = still + 1 else fresh[#fresh + 1] = { tr = tr, g = g } end
    end
    if #fresh == 0 then p.pend, p.n = nil, n return end

    if (p.n > 0 and still == 0) or not r.Undo_CanUndo2(proj) then note(p, proj) return end
    if r.Undo_CanRedo2(proj) then for _, f in ipairs(fresh) do p.known[f.g] = true end p.pend, p.n = nil, n return end
    local sign = c .. " " .. #fresh
    if busy() or p.pend ~= sign then p.pend = sign return end
    if not O then O = dofile(here .. "dish_ops.lua") end
    local M, set, any = O.M, {}, false
    if O.has() or p.n == 0 then
      local num = {}
      for i = 0, n - 1 do
        local tr = r.GetTrack(proj, i); local f = p.known[r.GetTrackGUID(tr)] and M.find(tr, "FADER")
        if f and M.val(tr, f, "kind") < 0.5 then num[math.floor(M.val(tr, f, "ch") + 0.5)] = true end
      end
      for _, f in ipairs(fresh) do
        local fd, yes = M.find(f.tr, "FADER"), true
        if M.is_hp(f.tr) or get(f.tr, "I_FXEN") == 0 or M.choice(f.tr) == "off" then yes = false
        elseif fd then
          local k = M.val(f.tr, fd, "kind") < 0.5 and math.floor(M.val(f.tr, fd, "ch") + 0.5)
          yes = false
          if k and num[k] then k = 1; while num[k] do k = k + 1 end; if k <= 128 then copies[#copies + 1] = { tr = f.tr, k = k, t = L.ticks } end end
          if k then num[k] = true end
        end
        if yes then set[f.tr] = true; any = true end
      end
    end
    note(p, proj)
    if any then local ok = O.put_new(set); if ok then N.made = N.made + 1 end end
    p.c = r.GetProjectStateChangeCount(proj)
  end
  function N.tick()
    tick()
    if L.ticks % 300 == 0 then for q in pairs(P) do if not r.ValidatePtr(q, "ReaProject*") then P[q] = nil end end end
  end
  return N
end
