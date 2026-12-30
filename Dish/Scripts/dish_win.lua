-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

return function(r, L, here)
  local BAND = 17000000
  local MB, MBN = BAND + 4227072, 4096
  local WN = MB + MBN * 16 + 16 + 2048 * 32; local WNW, WNN = 1024, 64
  local WQ = WN + (WNN + 1) * WNW
  local FILE, DIR, MON, KEY = "EON_DishWindow.jsfx", "ReaKit FX/Dish/", 0x1000000, "EON_Dish_Windows"
  local SIZE = { [0] = { 450, 540 }, { 489, 760 }, { 450, 540 }, { 450, 540 } }
  local ROLE = { [0] = "INPUT", "FADER", "BUS", "MASTER" }
  local BAR = 27
  local JS = r.JS_Window_SetPosition ~= nil
  local W = { open = {}, pool = {}, songs = {}, n = 0 }
  local D
  local floor = math.floor
  local function gr(i) return r.gmem_read(i) end
  local function gw(i, v) r.gmem_write(i, v) end
  local function master() return r.GetMasterTrack(0) end
  local function file_of(tr, fx) local ok, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident"); return ok and (id:gsub("\\", "/"):match("([^/]+)$") or "") or "" end

  local P
  local function rows(tr, fx)
    if P then return P end
    local p = {}
    for i = 0, r.TrackFX_GetNumParams(tr, fx) - 1 do
      local _, n = r.TrackFX_GetParamName(tr, fx, i, "")
      if n == "Own number (the plugin sets it)" then p.id = i elseif n:find("^Setting") and not p.role then p.role = i end
    end
    if p.id and p.role then P = p end
    return P
  end
  local function number(tr, fx) local p = rows(tr, fx); return p and floor(r.TrackFX_GetParam(tr, fx, p.id) + 0.5) or 0 end
  local function role(tr, fx) local p = rows(tr, fx); return p and floor(r.TrackFX_GetParam(tr, fx, p.role) + 0.5) or 0 end

  local function each(f, one)
    local i = 0
    while true do
      local proj = r.EnumProjects(i); if not proj then return end
      if not one or proj == one then
        for t = -1, r.CountTracks(proj) - 1 do
          local tr = t < 0 and r.GetMasterTrack(proj) or r.GetTrack(proj, t)
          for fx = 0, r.TrackFX_GetCount(tr) - 1 do if L.files[file_of(tr, fx)] then if f(proj, tr, fx, t) then return end end end
        end
      end
      i = i + 1
    end
  end

  local function mon_at(c)
    local m = master()
    if c.idx and r.TrackFX_GetFXGUID(m, c.idx) == c.guid then return c.idx end
    for i = 0, r.TrackFX_GetRecCount(m) - 1 do if r.TrackFX_GetFXGUID(m, i + MON) == c.guid then c.idx = i + MON; return c.idx end end
    c.idx = nil
  end
  local function sweep()
    local m = master()
    for i = r.TrackFX_GetRecCount(m) - 1, 0, -1 do if file_of(m, i + MON) == FILE then r.TrackFX_Delete(m, i + MON) end end
  end
  local function copy()
    local m = master()
    while #W.pool > 0 do local c = table.remove(W.pool); if mon_at(c) then return c end end
    local i = r.TrackFX_AddByName(m, "JS:" .. DIR .. FILE, true, -1); if i < 0 then return end
    if i < MON then i = i + MON end
    if file_of(m, i) ~= FILE then return end
    return { idx = i, guid = r.TrackFX_GetFXGUID(m, i) }
  end

  local function remember(w, open)
    if not w.guid or not r.ValidatePtr(w.proj, "ReaProject*") then return end
    local q = w.rect or w.was; local s = string.format("%d %d %d %d %d", open and 1 or 0, q and q[1] or 0, q and q[2] or 0, q and q[3] or 0, q and q[4] or 0)
    if w.kept ~= s then w.kept = s; r.SetProjExtState(w.proj, KEY, w.guid, s) end
  end
  local function recall(proj, guid)
    local _, s = r.GetProjExtState(proj, KEY, guid)
    local o, x, y, a, b = s:match("^(%d) (%-?%d+) (%-?%d+) (%d+) (%d+)$")
    if not o then return end
    a, b = tonumber(a), tonumber(b)
    return o == "1", a > 0 and { tonumber(x), tonumber(y), a, b } or nil, s
  end

  local function name_of(w)
    local tr = w.tr; local n = ""
    if w.t >= 0 then n = select(2, r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)) end
    return n
  end
  local function tell_name(w)
    local n = name_of(w); local b = WN + w.n * WNW
    local t = w.t < 0 and -1 or floor(r.GetMediaTrackInfo_Value(w.tr, "IP_TRACKNUMBER") + 0.5) - 1
    if gr(b + 40) ~= t then gw(b + 40, t) end
    if n ~= w.name then
      w.name = n; local k = math.min(#n, 120)
      for i = 1, k do gw(b + 895 + i, n:byte(i)) end
      gw(b + 42, k); w.title = nil
    end
    local title = (w.t < 0 and "Master" or n ~= "" and n or "Track " .. (t + 1)) .. " - Dish " .. (ROLE[role(w.tr, w.fx)] or "")
    if title ~= w.title and w.hwnd and JS and not w.docked then w.title = title; r.JS_Window_SetTitle(w.hwnd, title) end
  end
  local function join(w)
    local b = WN + w.n * WNW
    gw(b, 0)
    for i = 1, 63 do gw(b + i, 0) end
    for i = 0, 95 do gw(b + 512 + i, 0) end
    w.cnt, w.moved, w.held, w.hot, w.name, w.title, w.beat, w.still, w.took = {}, 0, {}, false, nil, nil, 0, 0, 0
    w.c6, w.c7 = 0, 0
    gw(b + 1, w.win); gw(MB + (w.win % MBN) * 16 + 9, w.n)
    tell_name(w)
    gw(MB + (w.id % MBN) * 16 + (w.cell or 9), w.n); gw(b, w.id)
  end
  local function part(w)
    local b = WN + w.n * WNW
    gw(b, 0); gw(b + 1, 0); gw(MB + (w.id % MBN) * 16 + (w.cell or 9), 0); gw(MB + ((w.win or 0) % MBN) * 16 + 9, 0)
  end
  local function free_block()
    local used = {}; for _, w in pairs(W.open) do used[w.n] = true end
    for _, s in ipairs(D and D.slot or {}) do if s.n then used[s.n] = true end end
    for n = 1, WNN do if not used[n] then return n end end
  end

  local function real(w)
    if not r.ValidatePtr(w.proj, "ReaProject*") then return false end
    local function anywhere()
      local hit
      each(function(_, tr, fx, t) if r.TrackFX_GetFXGUID(tr, fx) == w.guid then w.tr, w.fx, w.t, w.title, hit = tr, fx, t, nil, true; return true end end, w.proj)
      return hit
    end
    if not r.ValidatePtr2(w.proj, w.tr, "MediaTrack*") then return anywhere() end
    if r.TrackFX_GetFXGUID(w.tr, w.fx) == w.guid then return true end
    for fx = 0, r.TrackFX_GetCount(w.tr) - 1 do if r.TrackFX_GetFXGUID(w.tr, fx) == w.guid then w.fx = fx; return true end end
    if anywhere() then return true end
    for fx = 0, r.TrackFX_GetCount(w.tr) - 1 do
      if L.files[file_of(w.tr, fx)] and role(w.tr, fx) == w.role then
        local g = r.TrackFX_GetFXGUID(w.tr, fx)
        if w.docked then w.guid, w.fx = g, fx; return true end
        if not W.open[g] then remember(w, false); W.open[w.guid] = nil; W.open[g] = w; w.guid, w.fx, w.kept = g, fx, nil; remember(w, true); return true end
      end
    end
    return false
  end

  local function scale()
    local ok, s = r.ThemeLayout_GetLayout("mcp", -3); local v = ok and tonumber(s) or 256
    return (v and v >= 128 and v <= 2048) and v / 256 or 1
  end
  local function rect(h) local ok, x, y, x2, y2 = r.JS_Window_GetRect(h); if ok then return { x, y, x2 - x, math.abs(y2 - y) } end end
  local function onto(q)
    local x, y, x2, y2 = r.JS_Window_GetViewportFromRect(q[1], q[2], q[1] + q[3], q[2] + q[4], true)
    local top, bottom = math.min(y, y2), math.max(y, y2)
    q[3], q[4] = math.min(q[3], x2 - x), math.min(q[4], bottom - top)
    q[1] = math.max(x, math.min(q[1], x2 - q[3])); q[2] = math.max(top, math.min(q[2], bottom - q[4]))
    return q
  end
  local function first(w)
    local s = scale(); local z = SIZE[w.role] or SIZE[0]
    local ok, cw, ch = r.JS_Window_GetClientSize(w.hwnd); local q = rect(w.hwnd)
    local fw, fh = ok and q[3] - cw or 16, ok and q[4] - ch or 39
    local mx, my = r.GetMousePosition()
    return { mx + floor(24 * s), my - floor(z[2] * s * 0.5), floor(z[1] * s) + fw, floor((z[2] + BAR) * s) + fh }
  end
  local FAR = -31000
  local function show(w)
    local m, i = master(), mon_at(w.copy); if not i then return false end
    r.TrackFX_Show(m, i, 3); w.hwnd = r.TrackFX_GetFloatingWindow(m, i)
    if not w.hwnd then return false end
    if JS then local q = rect(w.hwnd); if q then w.size0 = q; r.JS_Window_SetPosition(w.hwnd, FAR, FAR, q[3], q[4]) end end
    w.t0 = r.time_precise(); w.state = "coming"
    return true
  end
  local function place(w)
    if JS then
      local q = onto(w.was or first(w)); r.JS_Window_SetPosition(w.hwnd, q[1], q[2], q[3], q[4]); w.rect = rect(w.hwnd)
    end
    w.t_show = r.time_precise() - w.t0; r.SetExtState("EON_Dish", "win_times", string.format("%.3f %.3f", w.t_add or 0, w.t_show), false)
    w.state = "open"; w.title = nil; tell_name(w); remember(w, true); W.n = W.n + 1
  end

  local function shut(w, forget)
    if forget then remember(w, false) end
    if w.n then part(w) end
    local i = w.copy and mon_at(w.copy)
    if i then
      if w.hwnd and r.TrackFX_GetFloatingWindow(master(), i) then r.TrackFX_Show(master(), i, 2) end
      W.pool[#W.pool + 1] = w.copy
    end
    W.open[w.guid] = nil
  end
  local function open(proj, tr, fx, t, was)
    local guid = r.TrackFX_GetFXGUID(tr, fx); if not guid or W.open[guid] then return end
    local w = { guid = guid, proj = proj, tr = tr, fx = fx, t = t, role = role(tr, fx), id = number(tr, fx), was = was, n = free_block() }
    if w.id < 1 or not w.n then return end
    if not was then w.was = select(2, recall(proj, guid)) end
    local t = r.time_precise(); w.copy = copy(); if not w.copy then return end; w.t_add = r.time_precise() - t
    W.open[guid] = w
    if not show(w) then shut(w) return end
    return w
  end
  function W.toggle(id)
    local w
    for _, q in pairs(W.open) do if q.id == id then w = q break end end
    if w then shut(w, true) return end
    each(function(proj, tr, fx, t) if number(tr, fx) == id then open(proj, tr, fx, t) return true end end)
  end

  local function rows_moved(w)
    local b = WN + w.n * WNW; local c, down = gr(b + 4), gr(b + 5) > 0
    if c == w.moved and not w.hot then return end
    if c ~= w.moved then
      w.moved, w.last = c, L.ticks
      for i = 0, P.id do local k = gr(b + 512 + i); if k ~= (w.cnt[i] or 0) then w.cnt[i] = k; w.held[i] = true; w.hot = true end end
    end
    local over = not down and L.ticks - w.last > 5
    for i in pairs(w.held) do
      if i ~= P.id then
        r.TrackFX_SetParam(w.tr, w.fx, i, gr(b + 160 + i))
        if over then r.TrackFX_EndParamEdit(w.tr, w.fx, i) end
      end
    end
    if over then w.held, w.hot = {}, false end
  end

  local function keep(w)
    local b = WN + w.n * WNW
    rows_moved(w)
    if L.ticks % 8 == 0 then
      local id = number(w.tr, w.fx)
      if id > 0 and id ~= w.id then part(w); w.id = id; join(w) end
      w.role = role(w.tr, w.fx); tell_name(w)
    end

    local beat = gr(b + 2)
    if beat ~= w.beat then w.beat, w.still = beat, 0 else w.still = w.still + 1 end
    if w.still > 6 then for k = 0, P.id - 1 do gw(b + 64 + k, (r.TrackFX_GetParam(w.tr, w.fx, k))) end; if beat < 1 then gw(b + 2, 1); w.beat = 1 end end
  end
  local md = loadfile(here .. "dish_dock.lua")
  D = md and md()(r, L, { WN = WN, WNW = WNW, master = master, mon_at = mon_at, copy = copy, show = show, number = number, role = role, file_of = file_of, free_block = free_block,
    join = join, part = part, keep = keep, alive = real, open = function(...) return open(...) end, keep_copy = function(c) W.pool[#W.pool + 1] = c end })
  W.dock = D

  local function song(proj, path)
    W.songs[proj] = path
    local i, want = 0, {}
    while true do
      local ok, k, v = r.EnumProjExtState(proj, KEY, i); if not ok then break end
      if v:sub(1, 1) == "1" then want[k] = true end
      i = i + 1
    end
    if next(want) == nil then return end
    local list = {}
    each(function(p, tr, fx, t) local g = r.TrackFX_GetFXGUID(tr, fx); if g and want[g] and not W.open[g] then list[#list + 1] = { p, tr, fx, t, select(2, recall(p, g)) } end end, proj)
    for _, q in ipairs(list) do open(q[1], q[2], q[3], q[4], q[5]) end
  end

  local asks
  function W.tick()
    local now, front = r.time_precise(), r.EnumProjects(-1)
    if not asks then asks = gr(WQ); sweep() end
    if gr(WQ + 1) ~= 1 then gw(WQ + 1, 1) end
    local q = gr(WQ)
    if q ~= asks then
      for k = math.max(asks, q - 32), q - 1 do W.toggle(floor(gr(WQ + 8 + k % 32) / 8)) end
      asks = q
    end
    if L.ticks % 15 == 3 then
      local i, seen = 0, {}
      while true do
        local proj, path = r.EnumProjects(i); if not proj then break end
        seen[proj] = true; if W.songs[proj] ~= path then if L.ticks > 20 then song(proj, path) end end
        i = i + 1
      end
      for p in pairs(W.songs) do if not seen[p] then W.songs[p] = nil end end
    end
    local gone, to_dock
    for _, w in pairs(W.open) do
      if not real(w) then gone = gone or {}; gone[#gone + 1] = { w }
      elseif w.state == "coming" then
        if not w.win then
          local i = mon_at(w.copy); local id = i and number(master(), i) or 0
          if id > 0 then w.win = id; join(w) elseif now - w.t0 > 5 then gone = gone or {}; gone[#gone + 1] = { w } end
        elseif gr(WN + w.n * WNW + 3) > 1 or now - w.t0 > 1.5 then place(w) end
      else
        local b = WN + w.n * WNW
        local i = mon_at(w.copy); local h = i and r.TrackFX_GetFloatingWindow(master(), i)
        if not h then gone = gone or {}; gone[#gone + 1] = { w, true }
        else
          keep(w)
          if gr(b + 6) ~= w.c6 then w.c6 = gr(b + 6); if D then to_dock = w end end
          if L.ticks % 8 == 0 then
            if JS and not w.hidden then
              local z = rect(w.hwnd)
              if z and z[1] > FAR + 500 and (not w.rect or z[1] ~= w.rect[1] or z[2] ~= w.rect[2] or z[3] ~= w.rect[3] or z[4] ~= w.rect[4]) then w.rect = z; w.fresh = L.ticks end
              if w.fresh and L.ticks - w.fresh > 15 then w.fresh = nil; remember(w, true) end
            end
          end

          if JS then
            local hide = w.proj ~= front
            if hide ~= (w.hidden or false) then w.hidden = hide; r.JS_Window_Show(w.hwnd, hide and "HIDE" or "SHOWNOACTIVATE") end
          end
        end
      end
    end
    for _, g in ipairs(gone or {}) do shut(g[1], g[2]) end
    if D then
      if to_dock then local tr = to_dock.tr; for _, w in pairs(W.open) do if w.tr == tr then W.late = W.late or {}; W.late[#W.late + 1] = w end end
        for _, w in ipairs(W.late or {}) do shut(w, true) end; W.late = nil; D.open(tr) end
      if r.GetExtState("EON_Dish", "dock_ask") ~= "" then r.SetExtState("EON_Dish", "dock_ask", "", false); if D.on then D.close(true) else D.open() end
      elseif not W.woke then W.woke = true; if r.GetExtState("EON_Dish", "dock_open") == "1" then D.open() end end
      D.tick()
    end
  end
  function W.busy() return next(W.open) ~= nil or (D and D.on) or r.GetExtState("EON_Dish", "dock_ask") ~= "" end
  function W.stop()
    r.gmem_attach("EON_Dish"); gw(WQ + 1, 0); if D then pcall(D.close) end
    for _, w in pairs(W.open) do if w.state == "open" then remember(w, true) end; if w.win then part(w) end end
    W.open = {}; W.pool = {}; sweep()
  end
  return W
end
