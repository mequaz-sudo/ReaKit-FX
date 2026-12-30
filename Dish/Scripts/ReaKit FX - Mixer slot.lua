-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local D = ...
local r = D.r
local dbg = D.dbg or function() end
local sc = 1
local MAIN = r.GetMainHwnd()
local function in_this_reaper(h)
  local p = h
  for _ = 1, 32 do
    if p == MAIN then return true end
    local up = r.JS_Window_GetParent(p)
    if not up then break end
    p = up
  end
  return p == MAIN or r.JS_Window_GetRelated(p, "OWNER") == MAIN
end

SLOT = { n = 1, max = 2, last = "", pub = nil }
function SLOT.displays()
  if not (r.JS_WindowMessage_Send and r.JS_Mouse_SetPosition and r.GetThingFromPoint and r.JS_Window_ListAllTop) then
    return nil, "needs js_ReaScriptAPI and a newer REAPER"
  end
  if r.GetToggleCommandState(40078) ~= 1 then return nil, "the mixer is not open" end

  local roots = { MAIN }
  local _, tops = r.JS_Window_ListAllTop()
  for a in (tops or ""):gmatch("[^,]+") do
    local h = r.JS_Window_HandleFromAddress(tonumber(a))
    if h and h ~= MAIN and r.JS_Window_IsVisible(h) and r.JS_Window_GetRelated(h, "OWNER") == MAIN then roots[#roots + 1] = h end
  end
  local out = {}
  for _, root in ipairs(roots) do
    local arr = r.new_array({}, 512)
    local got = r.JS_Window_ArrayAllChild(root, arr)
    if got and got < 0 then arr = r.new_array({}, -got + 16); r.JS_Window_ArrayAllChild(root, arr) end
    for _, ad in ipairs(arr.table()) do
      local c = ad ~= 0 and r.JS_Window_HandleFromAddress(ad)
      if c and r.JS_Window_GetClassName(c) == "REAPERMCPDisplay" and r.JS_Window_IsVisible(c) then
        local _, L, T, R, B = r.JS_Window_GetRect(c)
        if R - L > 40 and B - T > 80 then out[#out + 1] = { h = c, L = L, T = T, R = R, B = B } end
      end
    end
  end
  if #out > 0 then return out end
  return nil, "no mixer strips on screen"
end
function SLOT.strips(d)
  local step = math.max(4, math.floor(6 * sc))
  for _, f in ipairs({ 0.72, 0.5, 0.9 }) do
    local out, prev, ptr, start = {}, nil, nil, 0
    local y = d.T + math.floor((d.B - d.T) * f)
    for x = d.L + 1, d.R - 1, step do
      local tr = r.GetTrackFromPoint(x, y)
      local key = tr and r.GetTrackGUID(tr) or ""
      if key ~= prev then
        if prev and prev ~= "" then out[#out + 1] = { tr = ptr, x0 = start, x1 = x - 1 } end
        prev, ptr, start = key, tr, x
      end
    end
    if prev and prev ~= "" then out[#out + 1] = { tr = ptr, x0 = start, x1 = d.R - 1 } end
    if #out > 0 then return out end
  end
  return {}
end
function SLOT.fxrow(x, y, want_tr)

  local tr, info = r.GetThingFromPoint(x, y)
  if tr and info and (not want_tr or tr == want_tr) and (info:find("^mcp%.fxembed") or info:find("^mcp%.fxlist")) then return info end
end
function SLOT.fxtop(d, s)
  local x = math.floor((s.x0 + s.x1) / 2)
  local step = math.max(4, math.floor(8 * sc))

  for y = d.T + 2, d.B - 2, step do
    local info = SLOT.fxrow(x, y, s.tr)
    if info then
      local y0 = y
      while y0 > d.T + 1 and SLOT.fxrow(x, y0 - 1, s.tr) do y0 = y0 - 1 end
      return y0, info
    end
  end
end
function SLOT.cover(d, s, top)

  if not (r.JS_Window_FromPoint and top) then return nil end
  local y = top - math.max(2, math.floor(2 * sc))
  if y <= d.T then return nil end
  local wnd = r.JS_Window_FromPoint(math.floor((s.x0 + s.x1) / 2), y)
  if not wnd or wnd == d.h or r.JS_Window_IsChild(d.h, wnd) then return nil end
  return wnd
end
function SLOT.cover_any(d, s)

  if not r.JS_Window_FromPoint then return nil end
  local cx, step = math.floor((s.x0 + s.x1) / 2), math.max(6, math.floor(10 * sc))
  for y = d.T + 2, d.B - 2, step do
    local wnd = r.JS_Window_FromPoint(cx, y)
    if wnd and wnd ~= d.h and not r.JS_Window_IsChild(d.h, wnd) then return wnd end
  end
  return nil
end
function SLOT.cover_name(wnd)
  local root = wnd
  for _ = 1, 32 do
    local st = r.JS_Window_GetLong(root, "STYLE")
    if not st or (math.floor(st) & 0x40000000) == 0 then break end
    local p = r.JS_Window_GetParent(root)
    if not p then break end
    root = p
  end
  local cls = r.JS_Window_GetClassName(root) or "?"
  local mine = root == MAIN or in_this_reaper(root)
  return mine and ("REAPER's '" .. (r.JS_Window_GetTitle(root) or "") .. "'") or ("another program's window (" .. cls .. ")")
end
function SLOT.scroll(d, s, n, top, once)

  local py = top + math.floor(3 * sc)
  local cx = math.floor((s.x0 + s.x1) / 2)

  local px = s.x0 + math.floor(4 * sc)
  if not SLOT.fxrow(px, py, s.tr) then px = cx end
  if not SLOT.fxrow(px, py, s.tr) then
    local t = r.GetThingFromPoint(cx, py)
    if t and t ~= s.tr then return nil, "another strip at the spot", false, false, false, true end
    return nil, "no list row at the spot", false, true
  end
  local lx, ly = px & 0xFFFF, py & 0xFFFF
  local count = r.TrackFX_GetCount(s.tr)
  local want = math.min(n, count) - 1
  local k, info, atend, valid, moved
  local function read()
    local tr, inf = r.GetThingFromPoint(cx, py)
    local ok = tr == s.tr and inf and (inf:find("^mcp%.fxembed") or inf:find("^mcp%.fxlist")) and true or false

    moved = tr ~= nil and tr ~= s.tr
    return ok and tonumber(inf:match("^mcp%.fxembed (%d+)")) or nil, inf, ok
  end

  for _ = 1, 3 do
    r.JS_Mouse_SetPosition(px, py)
    for _ = 1, count do r.JS_WindowMessage_Send(d.h, "WM_MOUSEWHEEL", 0, 120, lx, ly) end
    for _ = 2, n do r.JS_WindowMessage_Send(d.h, "WM_MOUSEWHEEL", 0, -120, lx, ly) end
    k, info, valid = read()
    if once or moved then break end

    if valid and not k then break end
    if k == want then break end
    if k and k < want then

      local qx, qy = r.GetMousePosition()
      if qx == px and qy == py and r.GetThingFromPoint(px, py) == s.tr then atend = true; break end
    end
  end
  return k, info, atend, false, valid, moved
end
function SLOT.shown()
  local t = {}
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    if r.GetMediaTrackInfo_Value(tr, "B_SHOWINMIXER") == 1 then t[#t + 1] = tr end
  end
  return t
end
function SLOT.longest()
  local m = r.TrackFX_GetCount(r.GetMasterTrack(0))
  for _, tr in ipairs(SLOT.shown()) do m = math.max(m, r.TrackFX_GetCount(tr)) end
  return m
end
function SLOT.run(disps, n)
  local t_start, t_scan, t_wheel, t_paint = r.time_precise(), 0, 0, 0
  local done, missed, norow, tops, strips, pages = 0, 0, 0, {}, 0, 1
  local seen, lines, bad = {}, {}, {}
  local covered, hidden, deferred = 0, {}, {}
  local covered_g, edge_covered = {}, false

  local left0 = r.GetMixerScroll()
  local master = r.GetMasterTrack(0)
  local function page(final, only, last)

    local did, blank, relayout = 0, 0, false
    for _, d in ipairs(disps) do
      local t0 = r.time_precise()
      local list = SLOT.strips(d)
      t_scan = t_scan + r.time_precise() - t0
      for _, s in ipairs(list) do
        local g = r.GetTrackGUID(s.tr)
        if not seen[g] and (not only or g == only) then
          local count = r.TrackFX_GetCount(s.tr)
          t0 = r.time_precise()
          local top, row
          if count > 0 then top, row = SLOT.fxtop(d, s) end
          t_scan = t_scan + r.time_precise() - t0
          local cover = (count > 0 and top) and SLOT.cover(d, s, top) or nil
          if count > 0 and not top and final then cover = SLOT.cover_any(d, s) end

          local cut = count > 0 and not top and final and (s.x0 <= d.L + 2 or s.x1 >= d.R - 2)
          if count > 0 and not top and not final then
            blank = blank + 1
          elseif cut and not cover and left0 and s.tr ~= master and g ~= only then
            deferred[g] = true
          elseif cover and left0 and s.tr ~= master and g ~= only and not edge_covered then

            deferred[g] = true
          elseif count == 0 then
            seen[g] = true; did = did + 1; strips = strips + 1
          else
            local _, nm = r.GetSetMediaTrackInfo_String(s.tr, "P_NAME", "", false)
            if nm == "" then nm = s.tr == master and "MASTER" or "(unnamed)" end
            local mark, info, atend, kind = "-", nil, false, nil
            if not top and cover then kind = "w"
            elseif not top then kind = "norow"
            else
              if SLOT.test_move and nm == SLOT.test_move then
                SLOT.test_move = nil
                local lt = r.GetMixerScroll()
                local ix = lt and math.floor(r.GetMediaTrackInfo_Value(lt, "IP_TRACKNUMBER"))
                local to = ix and (ix >= 2 and r.GetTrack(0, ix - 2) or r.GetTrack(0, ix))
                if to then r.SetMixerScroll(to) end
              end
              t0 = r.time_precise()
              local k, inf, ae, nospot, valid, mv = SLOT.scroll(d, s, n, top, cover ~= nil)
              t_wheel = t_wheel + r.time_precise() - t0
              info, atend = inf, ae
              if mv and not last then kind = "moved"
              elseif nospot then kind = "norow"
              elseif cover then kind = "c"
              elseif not valid then kind = "x"
              elseif k and k ~= math.min(n, count) - 1 and not atend then kind = "k"; mark = tostring(k)
              else kind = "done"; mark = (k and tostring(k) or "?") .. (atend and "e" or "") end
            end
            if kind == "moved" then
              relayout = true
              dbg("   slot: " .. nm .. ": the page moved under it; scanned again")
            else
              seen[g] = true; did = did + 1; strips = strips + 1
              if kind == "w" then missed = missed + 1; bad[#bad + 1] = nm; mark = "w"; covered_g[g] = true
              elseif kind == "norow" then norow = norow + 1; bad[#bad + 1] = nm
              elseif kind == "c" then covered = covered + 1; hidden[#hidden + 1] = nm; mark = "c"; covered_g[g] = true
              elseif kind == "x" then missed = missed + 1; bad[#bad + 1] = nm; mark = "x"
              elseif kind == "k" then missed = missed + 1; bad[#bad + 1] = nm
              else done = done + 1 end
              tops[#tops + 1] = mark
              lines[#lines + 1] = string.format("%s: x %d..%d, %d fx, area top y %s (%s) -> %s%s = %s%s", nm, s.x0, s.x1, count,
                                                tostring(top), tostring(row), tostring(info), atend and " (the end)" or "", mark,
                                                cover and ("; under " .. SLOT.cover_name(cover)) or "")
              dbg("   slot: " .. lines[#lines])
            end
          end
        end
      end
    end
    return did, blank, relayout
  end
  local dc
  local function paint()
    local t0 = r.time_precise()
    for _, d in ipairs(disps) do
      if dc then r.JS_WindowMessage_Send(d.h, "WM_PAINT", dc, 0, 0, 0)
      elseif r.JS_Window_InvalidateRect and r.JS_Window_Update then
        r.JS_Window_InvalidateRect(d.h, 0, 0, d.R - d.L, d.B - d.T, true); r.JS_Window_Update(d.h)
      end
    end
    t_paint = t_paint + r.time_precise() - t0
  end

  if r.JS_LICE_CreateBitmap and r.JS_LICE_GetDC and r.JS_Window_AddressFromHandle then
    local w, h = 1, 1
    for _, d in ipairs(disps) do w, h = math.max(w, d.R - d.L), math.max(h, d.B - d.T) end
    SLOT.bmp = r.JS_LICE_CreateBitmap(true, w, h)
    local hdc = SLOT.bmp and r.JS_LICE_GetDC(SLOT.bmp)
    dc = hdc and r.JS_Window_AddressFromHandle(hdc)
  end
  local function do_page()
    for attempt = 1, 4 do
      local last = attempt == 4 or SLOT.test_norescan
      local _, blank, mv = page(false, nil, last)
      if blank > 0 then
        paint()
        local _, _, mv2 = page(true, nil, last)
        mv = mv or mv2
      end
      if not mv then return end
    end
  end
  do_page()

  if left0 then
    local shown = SLOT.shown()

    for _ = 1, #shown + 1 do
      local nxt
      for _, tr in ipairs(shown) do if not seen[r.GetTrackGUID(tr)] then nxt = tr; break end end
      if not nxt then break end
      r.SetMixerScroll(nxt)
      pages = pages + 1
      local gn = r.GetTrackGUID(nxt)
      do_page()
      if not seen[gn] then page(true, gn, true) end
      if covered_g[gn] then edge_covered = true; page(true, nil, true) end
      if not seen[gn] then
        seen[gn] = true
        if r.TrackFX_GetCount(nxt) > 0 then
          missed = missed + 1
          local _, nm = r.GetSetMediaTrackInfo_String(nxt, "P_NAME", "", false)
          bad[#bad + 1] = nm ~= "" and nm or "(unnamed)"; tops[#tops + 1] = "n"
          lines[#lines + 1] = (nm ~= "" and nm or "(unnamed)") .. ": never came on screen = n"
        end
      end
    end
    for _, tr in ipairs(shown) do
      local g = r.GetTrackGUID(tr)
      if not seen[g] then
        seen[g] = true
        if r.TrackFX_GetCount(tr) > 0 then
          missed = missed + 1
          local _, nm = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
          bad[#bad + 1] = nm ~= "" and nm or "(unnamed)"; tops[#tops + 1] = "n"
          lines[#lines + 1] = (nm ~= "" and nm or "(unnamed)") .. ": not reached = n"
        end
      end
    end
    if r.GetMixerScroll() ~= left0 then r.SetMixerScroll(left0) end
  end
  SLOT.n, SLOT.max = n, math.max(2, math.min(SLOT.longest(), 32))
  local ms = function(t) return math.floor(t * 1000 + 0.5) end
  SLOT.last = string.format("slot %d: %d strips on %d pages, %d scrolled, %d missed, %d no rows, %d behind a window, %d ms (scan %d, wheel %d, paint %d); tops %s",
                            n, strips, pages, done, missed, norow, covered, ms(r.time_precise() - t_start), ms(t_scan), ms(t_wheel), ms(t_paint), table.concat(tops, ","))
  dbg(SLOT.last)

  local tried = done + missed + norow + covered
  local function names(t) return #t > 0 and (": " .. table.concat(t, ", ", 1, math.min(#t, 4)) .. (#t > 4 and " ..." or "")) or "" end
  if strips == 0 then SLOT.say("SLOT: no strips found in the mixer")
  elseif tried > 0 and done + covered == 0 and missed == 0 then SLOT.say("SLOT: nothing scrolled: the strips show no effect rows")
  elseif tried > 0 and done + covered == 0 then SLOT.say("SLOT: nothing scrolled: the lists did not move")
  elseif missed + norow > 0 then SLOT.say(string.format("SLOT: %d of %d strips did not move%s", missed + norow, tried, names(bad)))
  elseif covered > 0 and covered == tried then SLOT.say("SLOT: a window covers the mixer's effect rows: scrolled, not checked")
  elseif covered > 0 then SLOT.say(string.format("SLOT: %d behind a window, scrolled but not checked%s", covered, names(hidden))) end

  SLOT.report(lines)
  return missed + norow == 0
end
function SLOT.report(lines)
  local p = r.GetResourcePath() .. "/Data/ReaKit_FX_slot_report.txt"
  local fh = io.open(p .. ".tmp", "w")
  if not fh then return end
  fh:write(os.date("%Y-%m-%d %H:%M:%S"), "  ", SLOT.last, "\n", table.concat(lines, "\n"), "\n")
  fh:close()
  os.remove(p); os.rename(p .. ".tmp", p)
end
function SLOT.say(msg) SLOT.msg, SLOT.msg_t = msg, r.time_precise(); dbg(msg) end
function SLOT.go(n)
  n = math.max(1, math.floor(tonumber(n) or 1))
  local disps, why = SLOT.displays()
  if not disps then SLOT.last = "slot " .. n .. ": " .. why; SLOT.say("SLOT: " .. why); return false end
  local mx, my = r.GetMousePosition()
  SLOT.msg = nil
  local left = r.GetMixerScroll()
  local ok, res = pcall(SLOT.run, disps, n)
  if SLOT.bmp then pcall(r.JS_LICE_DestroyBitmap, SLOT.bmp); SLOT.bmp = nil end
  r.JS_Mouse_SetPosition(mx, my)
  if left and r.GetMixerScroll() ~= left then r.SetMixerScroll(left); dbg("slot: the mixer had scrolled sideways; put back") end
  SLOT.test_move, SLOT.test_norescan = nil, nil
  if not ok then SLOT.last = "slot " .. n .. ": error " .. tostring(res); SLOT.say("SLOT: something went wrong; see the trace"); dbg(SLOT.last); return false end
  return res
end
function SLOT.step(d) SLOT.pending = (SLOT.pending or 0) + d end
function SLOT.tick()
  local d = SLOT.pending or 0
  if d == 0 then return end
  SLOT.pending = 0
  SLOT.max = math.max(2, math.min(SLOT.longest(), 32))
  SLOT.go(math.max(1, math.min(SLOT.max, SLOT.n + d)))
end
function SLOT.menu(mx, my, forced)
  local disps, why = SLOT.displays()
  SLOT.max = math.max(2, math.min(SLOT.longest(), 32))

  if RMENU and RMENU.show then
    local rows = {}
    if not disps then rows[1] = { why:sub(1, 1):upper() .. why:sub(2), grey = true }
    else for i = 1, SLOT.max do rows[i] = { i == 1 and "Top of every strip" or "Slot " .. i, on = (i == SLOT.n) or nil } end end
    return RMENU.show(mx, my, rows, function(pick) if disps and pick >= 1 then SLOT.go(pick) end end, forced)
  end
  local m = {}
  if not disps then m[1] = "#" .. why:sub(1, 1):upper() .. why:sub(2)
  else for i = 1, SLOT.max do m[i] = (i == SLOT.n and "!" or "") .. (i == 1 and "Top of every strip" or "Slot " .. i) end end
  gfx.x, gfx.y = mx, my
  local pick = forced or gfx.showmenu(table.concat(m, "|"))
  if disps and pick and pick >= 1 then SLOT.go(pick) end
end

local SX = "EON_ReaKitDock"
local go0, tick0, menu0 = SLOT.go, SLOT.tick, SLOT.menu
function SLOT.go(n)
  sc = D.sc and D.sc() or 1
  local res = go0(n)
  r.SetExtState(SX, "slot_n", tostring(SLOT.n), false)
  return res
end
function SLOT.tick()
  if (SLOT.pending or 0) ~= 0 then SLOT.n = tonumber(r.GetExtState(SX, "slot_n")) or SLOT.n end
  return tick0()
end
function SLOT.menu(mx, my, forced)
  sc = D.sc and D.sc() or 1
  SLOT.n = tonumber(r.GetExtState(SX, "slot_n")) or SLOT.n
  return menu0(mx, my, forced)
end
SLOT.n = tonumber(r.GetExtState(SX, "slot_n")) or 1
return SLOT
