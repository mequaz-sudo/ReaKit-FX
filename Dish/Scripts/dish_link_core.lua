-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") or ""
local L = { files = { ["EON_Dish.jsfx"] = true, ["EON_DishFader.jsfx"] = true, ["EON_DishRow.jsfx"] = true },
  st = {}, set = {}, tabs = {}, ticks = 0 }

local ONE, SETTING, FADER = { ["EON_Dish.jsfx"] = true, ["EON_DishFader.jsfx"] = true, ["EON_DishRow.jsfx"] = true }, "Setting", 1
local EPS_DB, EPS_PAN = 1e-6, 1e-7
local NAME = { vol = "VOLUME (dB)", pan = "PAN", tied = "Tied to REAPER's fader (the link sets it)", slot = "Link slot, 0 = none (the link sets it)", id = "Own number (the plugin sets it)", hp = "HEADPHONES track (BUS and FADER; picking it sets CLEAN once)", song = "Song number (the script sets it)", hide = "Hidden buttons (a FADER's own; on the MASTER: every track's)" }

local GMEM, BAND = "EON_Dish", 17000000
local LK, ST, RQ, SLOTS = BAND + 8192, BAND + 8192, BAND + 12288, 2047
L.owner = {}
r.gmem_attach(GMEM)

local function db(v) return v <= 1e-7 and -150 or 20 * math.log(v, 10) end
local function lin(d) return d <= -150 and 0 or 10 ^ (d / 20) end

local seen_set = {}
local function is_fader(tr, fx)
  local g = r.TrackFX_GetFXGUID(tr, fx); if not g then return false end
  local i = L.set[g]; seen_set[g] = true
  if i == nil then
    i = false
    for k = 0, r.TrackFX_GetNumParams(tr, fx) - 1 do
      local _, n = r.TrackFX_GetParamName(tr, fx, k, ""); if n == SETTING then i = k; break end
    end
    L.set[g] = i
  end
  return i and math.floor(r.TrackFX_GetParam(tr, fx, i) + 0.5) == FADER, g
end
local function find(tr)
  for fx = r.TrackFX_GetCount(tr) - 1, 0, -1 do
    local ok, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
    local file = ok and (id:gsub("\\", "/"):match("([^/]+)$") or "")
    if file and L.files[file] then
      if not ONE[file] then return fx end
      local yes, g = is_fader(tr, fx); if yes then return fx, g end
    end
  end
end

local function params(tr, fx)
  local p = {}
  for i = 0, r.TrackFX_GetNumParams(tr, fx) - 1 do
    local _, n = r.TrackFX_GetParamName(tr, fx, i, "")
    for k, want in pairs(NAME) do if n == want then p[k] = i end end
  end
  return p.vol and p.pan and p.tied and p or nil
end

local function track_now(tr)
  return r.GetMediaTrackInfo_Value(tr, "D_VOL"), r.GetMediaTrackInfo_Value(tr, "D_PAN")
end

local buttons, sends, shape, order, tell_bus

local MB, MBN = BAND + 4227072, 4096
local CM = MB + MBN * 16 + 16
local BIT, CELL = { slot = 1, tied = 2, vol = 4, pan = 8, ch = 16 }, { slot = 2, tied = 3, vol = 4, pan = 5, ch = 8 }
L.mail = {}

local function write(tr, fx, P, key, v)
  local id = not L.once and P.id and math.floor(r.TrackFX_GetParam(tr, fx, P.id) + 0.5) or 0
  if id < 1 then r.TrackFX_SetParam(tr, fx, P[key], v) return true end
  local at = MB + (id % MBN) * 16
  local m = L.mail[id]
  if not m then m = { n = r.gmem_read(at), w = {}, bits = 0 }; L.mail[id] = m end
  m.seen = L.ticks
  local ans = r.gmem_read(at + 6) == m.n and r.gmem_read(at + 7) == id
  if ans then m.bits, m.dead = 0, false; for _, o in pairs(m.w) do o.t = L.ticks end end
  local w = m.w[key]
  if w and (w.v ~= v or L.ticks - w.last > 1) then if L.ticks - w.last > 1 then w = nil else w.v = v; w.sent = false end end
  if not w then w = { v = v, t = L.ticks }; m.w[key] = w end
  w.last = L.ticks
  if not w.sent then
    if m.bits & BIT[key] == 0 then m.bits = m.bits | BIT[key] end
    r.gmem_write(at + 7, id)
    r.gmem_write(at + CELL[key], v)
    r.gmem_write(at + 1, m.bits); m.n = m.n + 1; r.gmem_write(at, m.n); w.sent = true
  end
  if m.dead or L.ticks - w.t > 15 then m.dead = true; r.TrackFX_SetParam(tr, fx, P[key], v) return true end
  return false
end
L.write = write
local function one(tr, T)
  local proj = T.proj
  local fx, guid = find(tr); if not fx then return end
  guid = guid or r.TrackFX_GetFXGUID(tr, fx); if not guid then return end
  local s = T.st[guid]
  if not s then
    local p = params(tr, fx); if not p then return end
    s = { p = p, T = T, guid = guid }; T.st[guid] = s; L.st[s] = true
  end
  s.seen = L.ticks; T.by[tr] = s
  local P = s.p
  if T.asked ~= L.ticks then T.asked = L.ticks; T.song = P.song and math.floor(r.TrackFX_GetParam(tr, fx, P.song) + 0.5) or 1 end
  local tv, tp = track_now(tr)
  local pv, pp = r.TrackFX_GetParam(tr, fx, P.vol), r.TrackFX_GetParam(tr, fx, P.pan)
  local tied = r.TrackFX_GetParam(tr, fx, P.tied) > 0.5
  if tied then s.wt = nil elseif s.wt then write(tr, fx, P, "tied", 1) end
  if not tied and not s.wt then

    local function sides(v, p) return v * (p > 0 and 1 - p or 1), v * (p < 0 and 1 + p or 1) end
    local a1, b1 = sides(lin(pv), pp / 100); local a2, b2 = sides(tv, tp)
    local a, b = a1 * a2, b1 * b2
    local nv, np = math.max(a, b), tp
    if nv > 0 then np = a < b and 1 - a / b or b < a and b / a - 1 or 0 end
    if not write(tr, fx, P, "tied", 1) then s.wt = true end
    if math.abs(nv - tv) > 1e-9 then r.SetMediaTrackInfo_Value(tr, "D_VOL", nv) end
    if math.abs(np - tp) > EPS_PAN then r.SetMediaTrackInfo_Value(tr, "D_PAN", np) end
    tv, tp = track_now(tr); s.ev, s.ep = nil, nil
    L.tied = (L.tied or 0) + 1
  end

  if s.ev == nil or s.wv or math.abs(db(tv) - db(s.ev)) > EPS_DB then
    if math.abs(db(tv) - pv) > EPS_DB then s.wv = not write(tr, fx, P, "vol", db(tv)) else s.wv = nil end
    s.ev = tv; s.cv = r.TrackFX_GetParam(tr, fx, P.vol)
  elseif math.abs(pv - s.cv) > EPS_DB then
    r.SetMediaTrackInfo_Value(tr, "D_VOL", lin(pv))
    s.ev = track_now(tr); s.cv = pv
  end

  if s.ep == nil or s.wp or math.abs(tp - s.ep) > EPS_PAN then
    if math.abs(tp * 100 - pp) > EPS_PAN * 100 then s.wp = not write(tr, fx, P, "pan", tp * 100) else s.wp = nil end
    s.ep = tp; s.cp = r.TrackFX_GetParam(tr, fx, P.pan)
  elseif math.abs(pp - s.cp) > EPS_PAN * 100 then
    r.SetMediaTrackInfo_Value(tr, "D_PAN", pp / 100)
    local _, np = track_now(tr); s.ep = np; s.cp = pp
  end
  buttons(proj, tr, fx, s)
  if s.slot and L.once then tell_bus(tr, s) end
  if s.slot and not L.once and s.moved ~= L.ticks then sends(proj, tr, fx, s, T) end
end

local get = r.GetMediaTrackInfo_Value

local function colour(tr) local c = get(tr, "I_CUSTOMCOLOR"); return c >= 0x1000000 and c or 0 end
local function put_slot(tr, fx, P, k)
  if not L.once and P.id and not write(tr, fx, P, "slot", k) then return end
  if math.floor(r.TrackFX_GetParam(tr, fx, P.slot) + 0.5) == k then return end
  local mode = r.GetTrackAutomationMode(tr)
  if mode > 1 then r.SetTrackAutomationMode(tr, 0) end
  r.TrackFX_SetParam(tr, fx, P.slot, k)
  if mode > 1 then r.SetTrackAutomationMode(tr, mode) end
end

local function slot_of(tr, fx, s)
  local P = s.p; if not P.slot then return nil end
  local have = math.floor(r.TrackFX_GetParam(tr, fx, P.slot) + 0.5)
  if have >= 1 and have <= SLOTS and (L.owner[have] == nil or L.owner[have] == s) then L.owner[have] = s; return have end

  if r.GetGlobalAutomationOverride() >= 2 and r.GetGlobalAutomationOverride() <= 5 then return nil end
  for k = s.slot or 1, SLOTS do
    if L.owner[k] == nil or L.owner[k] == s then put_slot(tr, fx, P, k); L.owner[k] = s; return k end
  end
end

local function others(tr, s)
  local n = r.TrackFX_GetCount(tr)
  if s.nfx ~= n then
    s.nfx, s.any, s.first = n, false, nil
    for i = 0, n - 1 do
      local ok, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
      local file = ok and (id:gsub("\\", "/"):match("([^/]+)$") or "")
      if not (file and L.files[file]) then s.any = true; s.first = s.first or i end
    end
  end
  return s.any
end

local function ask(proj, tr, s, code)
  local what
  if code == 1 then r.CSurf_OnMuteChangeEx(tr, -1, true); what = "Toggle track mute"
  elseif code == 2 then r.CSurf_OnSoloChangeEx(tr, -1, true); what = "Toggle track solo"
  elseif code == 3 then r.SetMediaTrackInfo_Value(tr, "B_PHASE", get(tr, "B_PHASE") > 0 and 0 or 1); what = "Toggle track phase"
  elseif code == 4 then
    others(tr, s)
    if r.TrackFX_GetChainVisible(tr) ~= -1 then r.TrackFX_Show(tr, s.first or 0, 0) else r.TrackFX_Show(tr, s.first or 0, 1) end
  elseif code == 5 then
    local sel = {}
    for i = 0, r.CountSelectedTracks2(proj, true) - 1 do sel[#sel + 1] = r.GetSelectedTrack2(proj, i, true) end
    r.PreventUIRefresh(1)
    r.SetOnlyTrackSelected(tr); r.Main_OnCommandEx(40914, 0, proj)
    r.Main_OnCommandEx(40293, 0, proj)
    r.SetOnlyTrackSelected(sel[1] or tr); if not sel[1] then r.SetTrackSelected(tr, false) end
    for i = 2, #sel do r.SetTrackSelected(sel[i], true) end
    r.PreventUIRefresh(-1)
  elseif code >= 16 and code <= 21 then r.SetTrackAutomationMode(tr, code - 16); what = "Set track automation mode"
  end
  if what then r.Undo_OnStateChangeEx2(proj, what, 1, -1) end
  L.asked = (L.asked or 0) + 1
end
local SB, SBW = BAND + 32768, 2048
local function let_go(s)
  if s.slot and L.owner[s.slot] == s then
    L.owner[s.slot] = nil; r.gmem_write(ST + s.slot, 0)
    r.gmem_write(SB + s.slot * SBW + 1, 0); r.gmem_write(SB + s.slot * SBW + 2, 0)
  end
end
buttons = function(proj, tr, fx, s)
  local slot = slot_of(tr, fx, s); if not slot then return end
  if slot ~= s.slot then let_go(s); s.slot, s.q, s.v, s.sn = slot, nil, nil, nil end
  local q = r.gmem_read(RQ + slot)
  if s.q == nil then s.q = q
  elseif q ~= s.q then s.q = q; ask(proj, tr, s, math.floor(q + 0.5) % 64) end
  local v = 1
  if get(tr, "B_MUTE") > 0 then v = v + 2 end
  if get(tr, "I_SOLO") ~= 0 then v = v + 4 end
  if get(tr, "B_PHASE") > 0 then v = v + 8 end
  if others(tr, s) then v = v + 16 end
  v = v + 32 * math.max(0, math.min(5, r.GetTrackAutomationMode(tr)))
  if get(tr, "I_RECARM") > 0 then v = v + 256 end
  v = v + 512 * math.max(0, math.min(2, math.floor(get(tr, "I_RECMON"))))

  if s.lay == nil or (L.ticks + slot) % 10 == 0 then
    local _, n = r.GetSetMediaTrackInfo_String(tr, "P_MCP_LAYOUT", "", false); s.lay = n == "Dish full" or n == "Dish bus"
    order(proj, tr, fx, s); shape(proj, tr, fx, s)
  end
  if not (L.theme_on and s.lay) then v = v + 2048 end
  if v ~= s.v then s.v = v; r.gmem_write(ST + slot, v) end

  local at = CM + slot * 32; local a = r.gmem_read(at + 17)
  if a > 0 and L.ticks >= a and L.ticks - a < 15 then
    if not s.nch or (L.ticks + slot) % 10 == 0 then s.nch = math.floor(get(tr, "I_NCHAN")); r.gmem_write(at, s.nch)

      local m = math.floor(get(tr, "I_VUMODE")); if s.nch > 2 and m & 30 ~= 2 then r.SetMediaTrackInfo_Value(tr, "I_VUMODE", (m & ~31) | 2) end
    end
    for k = 2, math.min(16, s.nch) - 1 do r.gmem_write(at + 1 + k, r.Track_GetPeakInfo(tr, k)) end
  elseif s.nch then s.nch = nil; r.gmem_write(at, 0) end
end

local KIT
local function kit()
  if KIT == nil then
    local ok, M = pcall(dofile, HERE .. "dish_common.lua")
    KIT = ok and type(M) == "table" and M.shape and M or false
  end
  return KIT
end
local function loud(tr) return r.GetPlayState() & 5 ~= 0 or r.Track_GetPeakInfo(tr, 0) > 0.0003 or r.Track_GetPeakInfo(tr, 1) > 0.0003 end
shape = function(proj, tr, fx, s)
  if not kit() or s.moved == L.ticks then return end
  local h = s.p.hide and math.floor(r.TrackFX_GetParam(tr, fx, s.p.hide) + 0.5) or 0
  local want = ((L.theme_on and s.lay) or h & 4096 ~= 0) and "TALL" or h & 16384 ~= 0 and "DISH" or "ROW"
  local is = KIT.file_of(tr, fx)
  if not is or is == want then s.want = nil return end
  if s.want ~= want then s.want, s.no = want, nil return end
  if s.no or L.shaped == L.ticks or proj ~= r.EnumProjects(-1) or r.TrackFX_GetOpen(tr, fx) or loud(tr) then return end
  L.shaped = L.ticks
  if KIT.shape(tr, fx, want) then s.want = nil; L.shapes = (L.shapes or 0) + 1 else s.no = true end
end

order = function(proj, tr, fx, s)
  if not kit() then return end
  local n, g0 = r.TrackFX_GetCount(tr), r.TrackFX_GetFXGUID(tr, 0)
  local bad = fx ~= n - 1
  if not bad and (s.on ~= n or s.og ~= g0) then
    if s.bus == nil or s.on ~= n then s.bus = KIT.find(tr, "BUS") ~= nil end
    if KIT.top_right(tr, s.bus) then s.on, s.og = n, g0 else bad = true end
  end
  if not bad then s.ow = nil return end
  if s.ow ~= n then s.ow = n return end
  if proj ~= r.EnumProjects(-1) or r.GetPlayState() & 4 ~= 0 or r.Undo_CanRedo2(proj) then return end
  s.ow, s.on, s.moved = nil, nil, L.ticks
  r.Undo_BeginBlock2(proj); r.PreventUIRefresh(1)
  local k = KIT.order(tr, KIT.find(tr, "BUS") ~= nil)
  r.PreventUIRefresh(-1); r.Undo_EndBlock2(proj, "EON Dish: plugins in order", -1)
  L.moves = (L.moves or 0) + k
end

local S_AT, S_MAX, R_AT, R_MAX = 16, 32, 528, 95
local OPEN = "P_EXT:EON_Dish_Lists"
local info = r.GetTrackSendInfo_Value
local function track_name(tr)
  local _, n = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  if n == "" then n = string.format("Track %d", math.floor(get(tr, "IP_TRACKNUMBER"))) end
  if #n > 32 then local k = 32; while k > 0 and n:byte(k + 1) & 0xC0 == 0x80 do k = k - 1 end; n = n:sub(1, k) end
  return n
end
local function phones(tr, T)
  local _, e = r.GetSetMediaTrackInfo_String(tr, "P_EXT:EON_Dish_HP", "", false)
  return e == "1" or (T.by[tr] and T.by[tr].hp) or false
end
local function send_level(tr, e)
  local ok, v
  if e.cat == 0 then ok, v = r.GetTrackSendUIVolPan(tr, e.i + r.GetTrackNumSends(tr, 1)) else ok, v = r.GetTrackReceiveUIVolPan(tr, e.i) end
  return ok and v or info(tr, e.cat, e.i, "D_VOL")
end
local function put(s, at, v)
  if s.c[at] ~= v then s.c[at] = v; r.gmem_write(SB + s.slot * SBW + at, v); s.dirty = true end
end
local function read_list(tr, s, T, cat)
  local list, n = {}, r.GetTrackNumSends(tr, cat)
  local who, at0, most = cat == 0 and "P_DESTTRACK" or "P_SRCTRACK", cat == 0 and S_AT or R_AT, cat == 0 and S_MAX or R_MAX
  for i = 0, n - 1 do
    local o = info(tr, cat, i, who)
    if o and r.ValidatePtr2(T.proj, o, "MediaTrack*") then
      local m = info(tr, cat, i, "I_SENDMODE")
      list[#list + 1] = { cat = cat, i = i, o = o, m = m == 1 and 8 or (m == 2 or m == 3) and 4 or 0 }
    end
  end

  if cat == 0 then table.sort(list, function(a, b) if a.m ~= b.m then return a.m > b.m end return a.i < b.i end) end
  while #list > most do list[#list] = nil end
  for k, e in ipairs(list) do
    local at = at0 + (k - 1) * 16
    e.at = at
    local hp = cat == 0 and phones(e.o, T)
    local c, v = colour(e.o), 0
    if c ~= 0 then local a, b, d = r.ColorFromNative(math.floor(c) & 0xFFFFFF); v = a * 65536 + b * 256 + d + 1 end
    put(s, at + 1, v)
    put(s, at + 2, (info(tr, cat, e.i, "B_MUTE") > 0 and 1 or 0) + (hp and 2 or 0) + (cat == 0 and e.m or 0))
    local nm = track_name(e.o)
    if e.o and s.nm[at] ~= nm then
      s.nm[at] = nm; put(s, at + 4, #nm)
      local p = nm .. string.rep("\0", 32 - #nm)
      for q = 0, 7 do put(s, at + 5 + q, (string.unpack("<I4", p, q * 4 + 1))) end
    end
    put(s, at, send_level(tr, e))
  end
  return list
end
local function changed(s) if s.dirty then s.dirty = false; s.ver = (s.ver or 0) + 1; r.gmem_write(SB + s.slot * SBW, s.ver) end end

tell_bus = function(tr, s)
  if s.p.slot and not (r.GetGlobalAutomationOverride() >= 2 and r.GetGlobalAutomationOverride() <= 5) then
    for fx = 0, r.TrackFX_GetCount(tr) - 1 do
      local g = r.TrackFX_GetFXGUID(tr, fx); local at = g and L.set[g]
      if at == nil and g then
        local ok, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
        if ok and ONE[id:gsub("\\", "/"):match("([^/]+)$") or ""] then is_fader(tr, fx); at = L.set[g] end
      end
      if at then
        seen_set[g] = true
        if math.floor(r.TrackFX_GetParam(tr, fx, at) + 0.5) == 2 and math.floor(r.TrackFX_GetParam(tr, fx, s.p.slot) + 0.5) ~= s.slot then put_slot(tr, fx, s.p, s.slot) end
      end
    end
  end
end

local function open_window(proj, tr, s, what, e)
  if proj ~= r.EnumProjects(-1) then return end
  local x, y = r.GetMousePosition()
  local note = what .. "|" .. r.GetTrackGUID(tr)
  if e then
    local src, dst = e.cat == 0 and tr or e.o, e.cat == 0 and e.o or tr
    local i = e.i
    if e.cat ~= 0 then
      local nth = 0
      for k = 0, e.i do if info(tr, -1, k, "P_SRCTRACK") == src then nth = nth + 1 end end
      i = nil
      for k = 0, r.GetTrackNumSends(src, 0) - 1 do
        if info(src, 0, k, "P_DESTTRACK") == dst then nth = nth - 1; if nth == 0 then i = k; break end end
      end
      if not i then return end
    end
    note = what .. "|" .. r.GetTrackGUID(src) .. "|" .. r.GetTrackGUID(dst) .. "|" .. i
  end
  r.SetExtState("EON_Dish", "send_ask", string.format("%s@%d,%d,%.6f", note, x, y, r.time_precise()), false)
  L.asked_window = note
  local beat = tonumber(r.GetExtState("EON_Dish", "send_beat")) or 0
  if r.time_precise() - beat < 1 and r.time_precise() >= beat then return end
  local id = r.AddRemoveReaScript(true, 0, HERE .. "EON Dish - Send window.lua", true)
  if id and id ~= 0 then r.Main_OnCommand(id, 0) end
end
local function looked(at) local d = L.ticks - r.gmem_read(at); return d >= 0 and d < 20 end
sends = function(proj, tr, fx, s, T)
  local base = SB + s.slot * SBW
  local read = r.gmem_read
  local n12 = read(base + 12)
  if s.sn == nil then
    s.sn, s.s5, s.s6, s.c, s.nm, s.ver, s.sc = read(base + 4), read(base + 5), read(base + 6), {}, {}, read(base), nil
    s.s12 = n12
    s.S, s.R = {}, {}
    for i = 0, S_MAX - 1 do r.gmem_write(base + S_AT + 16 * i + 3, 0) end
    for i = 0, R_MAX - 1 do r.gmem_write(base + R_AT + 16 * i + 3, 0) end
  end
  if n12 ~= s.s12 then
  s.s12 = n12
  local n4, n5, n6 = read(base + 4), read(base + 5), read(base + 6)
  if n4 ~= s.sn then
    s.sn = n4
    for _, l in ipairs({ s.S, s.R }) do
      for _, e in ipairs(l) do
        if read(base + e.at + 3) > 0 then
          r.gmem_write(base + e.at + 3, 0)
          local v = math.max(0, math.min(4, read(base + e.at)))
          if info(tr, e.cat, e.i, e.cat == 0 and "P_DESTTRACK" or "P_SRCTRACK") == e.o then

            r.SetTrackSendUIVol(tr, e.cat == 0 and e.i + r.GetTrackNumSends(tr, 1) or -1 - e.i, v, 0)
            s.c[e.at] = v; s.held = e
          end
        end
      end
    end
  end
  if n5 ~= s.s5 then
    s.s5 = n5
    local e = s.held; s.held = nil
    if e and info(tr, e.cat, e.i, e.cat == 0 and "P_DESTTRACK" or "P_SRCTRACK") == e.o then
      r.SetTrackSendUIVol(tr, e.cat == 0 and e.i + r.GetTrackNumSends(tr, 1) or -1 - e.i, s.c[e.at] or 1, 1)
      r.Undo_OnStateChangeEx2(proj, "Adjust send volume", 1, -1)
    end
  end
  if n6 ~= s.s6 then
    s.s6 = n6
    local code, arg, all = math.floor(read(base + 7) + 0.5), math.floor(read(base + 8) + 0.5), read(base + 9) > 0
    if code >= 1 and code <= 4 then
      local bit = 1 << (code - 1)
      local to = (s.open or 0) ~ bit
      for t, q in pairs(all and T.by or { [tr] = s }) do
        if q.T == T and r.ValidatePtr2(proj, t, "MediaTrack*") then
          local v = ((q.open or 0) & ~bit) | (to & bit)
          if v ~= q.open then r.GetSetMediaTrackInfo_String(t, OPEN, tostring(v), true); q.open = v; q.sc = nil; T.lists = true end
        end
      end
      if T.lists then T.lists = nil; r.MarkProjectDirty(proj) end
    elseif code == 5 then
      local l = arg >= 1000 and s.R or s.S
      local e = l[arg % 1000 + 1]; if e then open_window(proj, tr, s, "send", e) end
    elseif code == 6 then open_window(proj, tr, s, "add")
    end
  end
  end
  if s.sc ~= T.count or (L.ticks + s.slot) % 128 == 0 then
    s.sc = T.count
    s.hp = s.p.hp and r.TrackFX_GetParam(tr, fx, s.p.hp) > 0.5 or false
    local _, o = r.GetSetMediaTrackInfo_String(tr, OPEN, "", false); s.open = math.floor(tonumber(o) or 0) & 15
    s.S, s.R = read_list(tr, s, T, 0), read_list(tr, s, T, -1)
    put(s, 1, #s.S); put(s, 2, #s.R); put(s, 3, s.open)
    tell_bus(tr, s)
  else
    if s.S[1] and looked(base + 10) then for _, e in ipairs(s.S) do put(s, e.at, send_level(tr, e)) end end
    if s.R[1] and looked(base + 11) then for _, e in ipairs(s.R) do put(s, e.at, send_level(tr, e)) end end
  end
  changed(s)
end

local function style()
  local v = r.GetExtState("EON_Dish", "sends_knobs") == "1" and 1 or 0
  if v ~= L.knobs then L.knobs = v; r.gmem_write(SB, v) end

  local a = tonumber(r.GetExtState("EON_Dish", "sends_size")) or 0
  if a == 2 then a = 1 end
  if a ~= L.size_s then L.size_s = a; r.gmem_write(SB + 9, a) end
end

local TC, TCW, MASTER = BAND + 16384, 1024, 1023
L.col = {}
local function cell(C, base, i, c)
  if C[i] == c then return end
  C[i] = c
  local v = 0
  if c ~= 0 then local a, b, d = r.ColorFromNative(math.floor(c) & 0xFFFFFF); v = a * 65536 + b * 256 + d + 1 end
  r.gmem_write(base + i, v)
end
local function bank(n, proj)
  local C, base = L.col[n], TC + (n - 1) * TCW
  if not C then C = {}; L.col[n] = C end
  local cnt = math.min(r.CountTracks(proj), MASTER)
  for i = 0, cnt - 1 do cell(C, base, i, colour(r.GetTrack(proj, i))) end
  for i = cnt, (C.n or MASTER) - 1 do cell(C, base, i, 0) end
  C.n = cnt
  cell(C, base, MASTER, colour(r.GetMasterTrack(proj)))
end

local function colours()
  local front, done = r.EnumProjects(-1), {}
  for pass = 1, 3 do
    for _, T in ipairs(L.tabs) do
      local n = T.song and math.max(1, math.min(4, T.song)) or T.proj == front and 1
      if T.seen == L.ticks and n and not done[n] and (pass == 3 or T.song and (pass == 2 or T.proj == front)) then done[n] = true; bank(n, T.proj) end
    end
  end
end

local THEME_WORD = "EON Dish - helper running"
local TH = { file = false, at = nil, t = -10 }
local function theme_at()
  local f = r.GetLastColorThemeFile() or ""
  local desc = TH.at and select(2, r.ThemeLayout_GetParameter(TH.at))
  if f ~= TH.file or (TH.at and desc ~= THEME_WORD) then
    TH.file, TH.at = f, nil
    for k = 0, 4000 do
      local name, d = r.ThemeLayout_GetParameter(k)
      if not name or name == "" then break end
      if d == THEME_WORD then TH.at = k; break end
    end
  end
  return TH.at
end

local function theme_set(on)
  local at = theme_at(); L.theme_on = on and at ~= nil; if not at then return end
  local want = not on and 0 or r.GetExtState("EON_Dish", "row_bottom") == "1" and 2 or 1
  local _, _, v = r.ThemeLayout_GetParameter(at)
  if v == want then return end
  r.ThemeLayout_SetParameter(at, want, false)
  r.ThemeLayout_RefreshAll(); r.TrackList_AdjustWindows(false)
end

function L.of(tr) for _, T in ipairs(L.tabs) do if T.by[tr] then return T.by[tr] end end end
function L.hovers(slot) local v = r.gmem_read(SB + slot * SBW + 13); return v > 0 and L.ticks - v >= 0 and L.ticks - v < 12 end
function L.wheel(slot, n) local at = SB + slot * SBW + 14; r.gmem_write(at, r.gmem_read(at) + n) end

function L.stop()
  theme_set(false)
  for n, C in pairs(L.col) do
    for i = 0, (C.n or 0) - 1 do cell(C, TC + (n - 1) * TCW, i, 0) end
    cell(C, TC + (n - 1) * TCW, MASTER, 0)
  end
end

function L.after(T)
  local song = math.max(1, math.min(4, T.song or 1)); local n
  if T.proj ~= r.EnumProjects(-1) then return end
  local function look(tr)
    for fx = 0, r.TrackFX_GetCount(tr) - 1 do
      local g = r.TrackFX_GetFXGUID(tr, fx); local at = g and L.set[g]
      if n then if r.TrackFX_GetEnabled(tr, fx) and not r.TrackFX_GetOffline(tr, fx) then n = n + 1 end
      elseif at == nil and g then
        local ok, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
        if ok and ONE[id:gsub("\\", "/"):match("([^/]+)$") or ""] then is_fader(tr, fx); at = L.set[g] end
      end
      if g then seen_set[g] = true end
      if not n and at and math.floor(r.TrackFX_GetParam(tr, fx, at) + 0.5) == 3 then n = 0 end
    end
  end
  look(r.GetMasterTrack(T.proj))
  r.gmem_write(SB + 4 + song, n or 0)
end

function L.tick(once)
  L.once = once
  local now = r.time_precise()
  if now - TH.t >= 1 then TH.t = now; theme_set(true) end
  local i = 0
  seen_set = {}
  while true do
    local proj = r.EnumProjects(i); if not proj then break end
    local T
    for _, t in ipairs(L.tabs) do if t.proj == proj then T = t; break end end
    if not T then T = { proj = proj, st = {}, by = {} }; L.tabs[#L.tabs + 1] = T end
    T.seen = L.ticks; T.song = nil; T.count = r.GetProjectStateChangeCount(proj)
    for t, s in pairs(T.by) do if s.seen ~= L.ticks - 1 then T.by[t] = nil end end
    for t = 0, r.CountTracks(proj) - 1 do one(r.GetTrack(proj, t), T) end
    if not once and L.ticks % 16 == 0 then L.after(T) end
    i = i + 1
  end
  for s in pairs(L.st) do
    if s.seen ~= L.ticks then let_go(s); s.T.st[s.guid] = nil; L.st[s] = nil end
  end
  for k = #L.tabs, 1, -1 do if L.tabs[k].seen ~= L.ticks then table.remove(L.tabs, k) end end
  for g in pairs(L.set) do if not seen_set[g] then L.set[g] = nil end end
  if not once then colours(); style() end
  if L.ticks % 64 == 0 then for id, m in pairs(L.mail) do if L.ticks - m.seen > 64 then L.mail[id] = nil end end end
  L.ticks = L.ticks + 1
  r.gmem_write(LK, L.ticks)
end

return L
