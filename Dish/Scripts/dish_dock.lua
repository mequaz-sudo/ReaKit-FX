-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

return function(r, L, T)
  local TITLE, SEC = "Dish", "EON_Dish"
  local D = { on = false, slot = { {}, {} }, show = { true, true }, plugs = {} }
  local floor, max, min = math.floor, math.max, math.min
  local JS = r.JS_Window_SetParent ~= nil and r.GetOS():match("^Win") ~= nil
  local function gr(i) return r.gmem_read(i) end
  local C = { bar = { 0.075, 0.08, 0.10 }, pit = { 0.10, 0.11, 0.13 }, on = { 0.95, 0.58, 0.20 }, off = { 0.19, 0.20, 0.23 }, text = { 0.92, 0.93, 0.95 }, dim = { 0.55, 0.57, 0.62 }, ink = { 0.09, 0.09, 0.10 } }

  local function find_dock()
    local _, list = r.JS_Window_ListFind(TITLE, true); local main = r.GetMainHwnd()
    for a in (list or ""):gmatch("[^,]+") do
      local h = r.JS_Window_HandleFromAddress(tonumber(a) or 0); local p = h
      for _ = 1, 12 do if not p then break end; if p == main then break end; p = r.JS_Window_GetParent(p) end
      if h and p == main and r.JS_Window_GetClassName(h) ~= "REAPERdocktabs" and not r.JS_Window_FindChildByID(h, 0x3F9) then return h end
    end
  end
  local function canvas_of(h)
    local ok, list = r.JS_Window_ListAllChild(h); if not ok then return end
    for a in (list or ""):gmatch("[^,]+") do local c = r.JS_Window_HandleFromAddress(tonumber(a) or 0); if c and r.JS_Window_GetClassName(c) == "jsfx_gfx" then return c end end
  end

  local function let_go(s)
    if s.id and s.win then
      if s.held then for i in pairs(s.held) do if r.ValidatePtr2(s.proj, s.tr, "MediaTrack*") then r.TrackFX_EndParamEdit(s.tr, s.fx, i) end end; s.held, s.hot = {}, false end
      T.part(s)
    end
    s.guid, s.id = nil, nil
  end
  local function give_back(s)
    if s.canvas and s.home and r.JS_Window_IsWindow(s.canvas) and r.JS_Window_IsWindow(s.home.parent) then
      r.JS_Window_SetParent(s.canvas, s.home.parent)
      r.JS_Window_SetPosition(s.canvas, s.home.x, s.home.y, s.home.w, s.home.h)
      s.canvas = nil; return true
    end
    s.canvas = nil
  end
  local function drop(s)
    let_go(s)
    if s.copy then
      local whole = give_back(s) or not s.took_canvas
      local i = T.mon_at(s.copy)
      if i then
        if r.TrackFX_GetFloatingWindow(T.master(), i) then r.TrackFX_Show(T.master(), i, 2) end
        if whole then T.keep_copy(s.copy) else r.TrackFX_Delete(T.master(), i) end
      end
    end
    for k in pairs(s) do s[k] = nil end
  end
  local function aim(s, proj, tr, fx, t)
    local guid = r.TrackFX_GetFXGUID(tr, fx); if s.guid == guid and s.proj == proj then s.tr, s.fx, s.t = tr, fx, t return end
    let_go(s)
    local id = T.number(tr, fx); if id < 1 then return end
    s.proj, s.tr, s.fx, s.t, s.guid, s.id, s.role = proj, tr, fx, t, guid, id, T.role(tr, fx)
    if s.win then T.join(s) end
  end
  local function ready(s)
    if not s.copy then
      if s.after and r.time_precise() < s.after then return end
      s.docked, s.cell, s.n = true, 10, T.free_block(); if not s.n then return end
      s.copy = T.copy(); if not s.copy then s.after = r.time_precise() + 4 return end
      if not T.show(s) then drop(s); s.after = r.time_precise() + 4 return end
    end
    local i = T.mon_at(s.copy); local h = i and r.TrackFX_GetFloatingWindow(T.master(), i)
    if not h then
      local g = { s.proj, s.tr, s.fx, s.t, s.guid }; drop(s); s.docked = true
      return
    end
    if not s.canvas then
      s.hwnd = h; local c = canvas_of(h); if not c then return end
      local ok, x, y, x2, y2 = r.JS_Window_GetRect(c); local p = r.JS_Window_GetParent(c) or h
      if ok then local a, b = r.JS_Window_ScreenToClient(p, x, y); s.home = { parent = p, x = a, y = b, w = x2 - x, h = math.abs(y2 - y) } end
      r.JS_Window_Show(h, "HIDE")
      r.JS_Window_SetParent(c, D.hwnd); r.JS_Window_SetZOrder(c, "TOP"); s.canvas, s.took_canvas, s.at = c, true, nil
    end
    if not s.win then local id = T.number(T.master(), i); if id > 0 then s.win = id; if s.id then T.join(s) end end end
  end
  local function fit(s, x, y, w, h)
    if not s.canvas then return end

    if not s.drawn then if s.id and s.win and gr(T.WN + s.n * T.WNW + 3) > 1 then s.drawn = true else x = -(w + 300) end end
    local k = x .. " " .. y .. " " .. w .. " " .. h
    if k ~= s.at then s.at = k; r.JS_Window_SetPosition(s.canvas, x, y, max(2, w), max(2, h)); r.JS_Window_InvalidateRect(s.canvas, 0, 0, w, h, false) end
  end

  local function parts_of(tr)
    local top, fad, plugs = nil, nil, {}
    for fx = 0, r.TrackFX_GetCount(tr) - 1 do
      if L.files[T.file_of(tr, fx)] then if T.role(tr, fx) == 1 then fad = fx else top = top or fx end
      else local ok, n = r.TrackFX_GetFXName(tr, fx, ""); plugs[#plugs + 1] = { fx = fx, name = (n or ""):gsub("^%w+:%s*", ""):gsub("^EON:%s*", ""):gsub("%s*%(.-%)", ""):gsub("%s*%[.-%]", "") } end
    end
    return top, fad, plugs
  end
  local function clicked()
    local m = T.master(); if r.IsTrackSelected(m) then return m, -1 end
    local tr = r.GetLastTouchedTrack(); if not (tr and tr ~= m and r.IsTrackSelected(tr)) then tr = r.GetSelectedTrack(0, 0) end
    if tr then return tr, floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") + 0.5) - 1 end
  end
  local function follow()
    local proj = r.EnumProjects(-1); local tr, t
    if D.pin and (D.pin.proj ~= proj or not r.ValidatePtr2(proj, D.pin.tr, "MediaTrack*")) then D.pin = nil; D.dirty = true end
    if D.pin then tr = D.pin.tr; t = tr == T.master() and -1 or floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") + 0.5) - 1 else tr, t = clicked() end
    local cc = r.GetProjectStateChangeCount(proj)
    if tr == D.want and proj == D.proj and cc == D.cc and L.ticks % 15 ~= 7 then return end
    D.want, D.cc = tr, cc
    if D.proj ~= proj then for i = 1, 2 do let_go(D.slot[i]) end; D.proj, D.tr = proj, nil; D.dirty = true end
    local top, fad, plugs
    if tr then top, fad, plugs = parts_of(tr) end
    if not (top or fad) then
      if not (D.tr and r.ValidatePtr2(proj, D.tr, "MediaTrack*")) then D.tr = nil; for i = 1, 2 do let_go(D.slot[i]) end; D.dirty = true return end
      tr = D.tr; t = tr == T.master() and -1 or floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") + 0.5) - 1; top, fad, plugs = parts_of(tr)
      if not (top or fad) then D.tr = nil; for i = 1, 2 do let_go(D.slot[i]) end; D.dirty = true return end
    end
    if tr ~= D.tr then D.dirty = true end
    D.tr, D.t = tr, t
    local has = { top, fad }; local n = {}
    for i = 1, 2 do
      local on = has[i] and (D.show[i] or not has[3 - i])
      D.has = D.has or {}; if D.has[i] ~= (has[i] ~= nil) then D.has[i] = has[i] ~= nil; D.dirty = true end
      if on then aim(D.slot[i], proj, tr, has[i], t) else let_go(D.slot[i]); D.slot[i].drawn = nil end
      if D.slot[i].lit ~= (on or false) then D.slot[i].lit = on or false; D.dirty = true end
    end
    for i, p in ipairs(plugs) do n[i] = p.name end
    n = table.concat(n, "|"); if n ~= D.pn then D.pn = n; D.dirty = true end
    D.plugs = plugs
    local ok, nm = r.GetTrackName(tr); nm = t < 0 and "Master" or nm; local col = r.GetTrackColor(tr)
    if nm ~= D.name or col ~= D.col then D.name, D.col = nm, col; D.dirty = true end
  end

  local function set(c, a) gfx.set(c[1], c[2], c[3], a or 1) end
  local function font(z) gfx.setfont(1, "Arial", floor(z * D.s + 0.5), string.byte("b")) end
  local function mouse_in(b) return gfx.mouse_x >= b.x and gfx.mouse_x < b.x + b.w and gfx.mouse_y >= 0 and gfx.mouse_y < D.bar end
  local function draw()
    local s, w = D.s, gfx.w; local bar = D.bar
    set(C.bar); gfx.rect(0, 0, w, gfx.h)
    set(C.pit); gfx.rect(0, bar, w, gfx.h - bar)
    if D.tr and D.col and D.col ~= 0 then local a, b, c = r.ColorFromNative(D.col); gfx.set(a / 255, b / 255, c / 255, 1) else set(C.off) end
    gfx.rect(0, bar - floor(2 * s), w, floor(2 * s))
    D.btn = {}
    local pad, x = floor(8 * s), w - floor(26 * s); font(12)
    D.btn[1] = { x = x, w = w - x, kind = "x" }
    local cy, k = floor(bar * 0.5) - floor(s), floor(4.5 * s)
    local hot = D.hot == "x"; set(hot and C.on or C.text)
    for d = 0, max(0, floor(s) - 1) do gfx.line(x + 8 * s - k + d + 4, cy - k, x + 8 * s + k + d + 4, cy + k); gfx.line(x + 8 * s + k + d + 4, cy - k, x + 8 * s - k + d + 4, cy + k) end
    local list = { { "PIN", "pin", D.pin ~= nil } }
    if D.has and D.has[2] and D.tr then list[#list + 1] = { "FADER", 2, D.slot[2].lit } end
    for i = #D.plugs, 1, -1 do list[#list + 1] = { D.plugs[i].name:upper(), "p" .. i, false, true } end
    if D.has and D.has[1] and D.tr then list[#list + 1] = { "DISH", 1, D.slot[1].lit } end
    local room = floor(120 * s)
    local left = {}
    local function wide(q) local a = q[1]; if q[4] and #a > 12 then a = a:sub(1, 11) .. "." end; q.t = a; return gfx.measurestr(a) + 2 * pad end
    local total = 0; for _, q in ipairs(list) do total = total + wide(q) + floor(5 * s) end
    for i = 1, #list do if list[i] and list[i][4] and total > x - room then total = total - wide(list[i]) - floor(5 * s); list[i].no = true end end
    for i, q in ipairs(list) do
      if not q.no then
        local bw = wide(q); x = x - bw - floor(5 * s) - (i == 2 and floor(8 * s) or 0); if x < pad then break end
        local by, bh = floor(4 * s), bar - floor(10 * s)
        set(q[3] and C.on or C.off, D.hot == q[2] and 0.82 or 1); gfx.rect(x, by, bw, bh)
        set(q[3] and C.ink or C.text); local tw, th = gfx.measurestr(q.t); gfx.x, gfx.y = x + (bw - tw) * 0.5, by + (bh - th) * 0.5; gfx.drawstr(q.t)
        D.btn[#D.btn + 1] = { x = x, w = bw, kind = q[2] }
      end
    end
    font(13); set(C.text); local n = D.tr and D.name or "Dish"
    while #n > 1 and gfx.measurestr(n) > x - 2 * pad do n = n:sub(1, -2) end
    local _, th = gfx.measurestr(n); gfx.x, gfx.y = pad, (bar - 2 * s - th) * 0.5; if x > 3 * pad then gfx.drawstr(n) end
    if not D.tr then
      font(14); set(C.dim); local a = "Click a track that has Dish."; local tw, h2 = gfx.measurestr(a); gfx.x, gfx.y = (w - tw) * 0.5, bar + (gfx.h - bar - h2) * 0.5; gfx.drawstr(a)
    end
  end
  local function places()
    local y, w, h, g = D.bar, floor(gfx.w), floor(gfx.h) - D.bar, max(2, floor(3 * D.s)); local a, b = D.slot[1], D.slot[2]
    local two = a.lit and b.lit
    if not two then
      for _, s in ipairs(D.slot) do if s.lit then fit(s, 0, y, w, h) elseif s.canvas then fit(s, -(w + 300), y, w, h) end end
    elseif w >= h then local k = floor(w * 0.6); fit(a, 0, y, k, h); fit(b, k + g, y, w - k - g, h)
    else local k = floor(h * 0.52); fit(a, 0, y, w, k); fit(b, 0, y + k + g, w, h - k - g) end
  end
  local function click(kind)
    if kind == "x" then D.close(true)
    elseif kind == "pin" then D.pin = not D.pin and D.tr and { proj = D.proj, tr = D.tr } or nil; D.want = nil
    elseif kind == 1 or kind == 2 then
      if D.show[kind] and not (D.slot[3 - kind].lit) then return end
      D.show[kind] = not D.show[kind]; r.SetExtState(SEC, "dock_show", (D.show[1] and "1" or "0") .. (D.show[2] and "1" or "0"), true); D.cc = nil
    elseif type(kind) == "string" and kind:sub(1, 1) == "p" then
      local p = D.plugs[tonumber(kind:sub(2))]
      if p and r.ValidatePtr2(D.proj, D.tr, "MediaTrack*") then r.TrackFX_Show(D.tr, p.fx, r.TrackFX_GetFloatingWindow(D.tr, p.fx) and 2 or 3) end
    end
    D.dirty = true
  end

  function D.open(tr)
    if D.on or not JS then return end
    local st = tonumber(r.GetExtState(SEC, "dock_state")) or 1
    local s = r.GetExtState(SEC, "dock_show"); if #s == 2 and s ~= "00" then D.show = { s:sub(1, 1) == "1", s:sub(2, 2) == "1" } end
    gfx.ext_retina = 1; gfx.init(TITLE, 720, 380, st); gfx.clear = -1
    D.on, D.hwnd, D.dirty, D.want, D.cc, D.tr, D.proj, D.t0 = true, nil, true, nil, nil, nil, nil, r.time_precise()
    if tr then
      for i = r.CountSelectedTracks(0) - 1, 0, -1 do r.SetTrackSelected(r.GetSelectedTrack(0, i), false) end
      r.SetTrackSelected(T.master(), tr == T.master()); if tr ~= T.master() then r.SetTrackSelected(tr, true) end
    end
    r.SetExtState(SEC, "dock_open", "1", true)
  end
  function D.close(by_hand)
    if not D.on then return end
    local st = gfx.dock(-1); if st and st >= 0 and not D.lost then r.SetExtState(SEC, "dock_state", tostring(floor(st)), true) end
    for i = 1, 2 do drop(D.slot[i]) end
    D.on, D.hwnd = false, nil
    if not D.lost then gfx.quit() end
    D.lost = nil
    if by_hand then r.SetExtState(SEC, "dock_open", "", true) end
  end
  local function pop(s)
    local a, b, c, d = s.proj, s.tr, s.fx, s.t; D.close(true); if a then T.open(a, b, c, d) end
  end
  function D.tick()
    if not D.on then return end
    if gfx.getchar() < 0 then D.lost = true; D.close(true) return end
    if not D.hwnd then
      D.hwnd = find_dock()
      if not D.hwnd then gfx.update(); if r.time_precise() - D.t0 > 4 then D.close(true) end return end
    end

    local st = r.JS_Window_GetLong(D.hwnd, "STYLE"); if st and floor(st) & 0x02000000 == 0 then r.JS_Window_SetLong(D.hwnd, "STYLE", floor(st) | 0x02000000) end
    follow()
    for i = 1, 2 do
      local s = D.slot[i]
      if s.lit then ready(s) end
      if s.id and s.win then
        if not T.alive(s) then let_go(s); D.cc = nil
        else
          T.keep(s)
          local c6 = gr(T.WN + s.n * T.WNW + 6); if c6 ~= s.c6 then s.c6 = c6; pop(s) return end
        end
      end
    end
    local s = max(1, gfx.ext_retina or 1); if s ~= D.s or gfx.w ~= D.w or gfx.h ~= D.h then D.s, D.w, D.h, D.dirty = s, gfx.w, gfx.h, true end
    D.bar = floor(27 * D.s)
    places()
    local hot; if D.btn and gfx.mouse_y >= 0 and gfx.mouse_y < D.bar then for _, b in ipairs(D.btn) do if mouse_in(b) then hot = b.kind end end end
    if hot ~= D.hot then D.hot, D.dirty = hot, true end
    local down = gfx.mouse_cap & 1 == 1
    if down and not D.down then
      D.down = true
      if gfx.mouse_y >= 0 and gfx.mouse_y < D.bar then
        local now = r.time_precise()
        if hot then click(hot); if not D.on then return end
        elseif now - (D.dbl or 0) < 0.4 then D.dbl = nil; local q = D.slot[1].id and D.slot[1] or D.slot[2]; if q.id then pop(q) return end
        else D.dbl = now end
        r.JS_Window_SetFocus(r.GetMainHwnd())
      end
    elseif not down then D.down = false end
    if D.dirty then D.dirty = false; draw() end
    if L.ticks % 60 == 9 then local q = gfx.dock(-1); if q and q ~= D.dq then D.dq = q; r.SetExtState(SEC, "dock_state", tostring(floor(q)), true) end end
    gfx.update()
  end
  return D
end
