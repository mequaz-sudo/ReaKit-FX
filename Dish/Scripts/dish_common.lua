-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local M = {}
M.DIR = "ReaKit FX/Dish/"
M.KEY = "P_EXT:EON_Dish"
M.HPKEY = "P_EXT:EON_Dish_HP"

M.CKEY = "P_EXT:EON_Dish_Kind"
M.KINDS = { track = "Track", bus = "Bus", master = "Master", off = "Leave alone" }
M.SEC = "EON_Dish"

M.HELPER = "EON Dish - Helper (start or stop).lua"

M.FX = { DISH = "EON_Dish.jsfx", TALL = "EON_DishFader.jsfx", ROW = "EON_DishRow.jsfx" }

M.ROOM, M.SENDS = 0.7, 0

M.WIN_W, M.WIN_H, M.WIN_BAR = 489, 760, 27
M.ROLE = { INPUT = 0, FADER = 1, BUS = 2, MASTER = 3 }
local ROLE_NAME = { [0] = "INPUT", "FADER", "BUS", "MASTER" }

M.ROW = { role = "Setting", hp = "HEADPHONES track", clean = "CLEAN (", gain = "GAIN (dB)", vol = "VOLUME (dB)", kind = "This FADER is on",
  ch = "Channel number", song = "Song number", ready = "\"No anticipative FX\"", tied = "Tied to REAPER's fader",
  warm = "WARM", con = "MASTER CONSOLE", trick = "MASTER 2. TRICK", power = "MASTER 3. POWER", leak = "MASTER 4. LEAK", all = "MASTER COMPARE",
  xt = "MASTER 5. CROSSTALK", glue = "MASTER GLUE" }
local get = r.GetMediaTrackInfo_Value

function M.name(tr)
  if tr == r.GetMasterTrack(0) then return "MASTER" end
  local _, n = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  local i = math.floor(get(tr, "IP_TRACKNUMBER"))
  return n ~= "" and string.format("%d \"%s\"", i, n) or string.format("%d", i)
end

local function file_of(tr, fx)
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
  if not ok then return nil end
  id = id:gsub("\\", "/")
  for k, f in pairs(M.FX) do
    local want = M.DIR .. f
    if id:sub(-#want) == want then return k end
  end
end

local rows

function M.rows(tr, fx)
  if rows then return rows end
  local p = {}
  for i = 0, r.TrackFX_GetNumParams(tr, fx) - 1 do
    local _, n = r.TrackFX_GetParamName(tr, fx, i, "")
    for k, want in pairs(M.ROW) do if p[k] == nil and n:sub(1, #want) == want then p[k] = i end end
  end
  for k, want in pairs(M.ROW) do
    if p[k] == nil then error("This Dish plugin has no row \"" .. want .. "\": the plugin and the scripts are not from the same build.", 0) end
  end
  rows = p
  return p
end

function M.ours(tr, fx)
  local k = file_of(tr, fx)
  if k ~= "DISH" and k ~= "TALL" and k ~= "ROW" then return k end
  return ROLE_NAME[math.floor(r.TrackFX_GetParam(tr, fx, M.rows(tr, fx).role) + 0.5)]
end
function M.find(tr, kind)
  for fx = 0, r.TrackFX_GetCount(tr) - 1 do if M.ours(tr, fx) == kind then return fx end end
end
function M.set(tr, fx, key, v) r.TrackFX_SetParam(tr, fx, M.rows(tr, fx)[key], v) end
function M.val(tr, fx, key) return r.TrackFX_GetParam(tr, fx, M.rows(tr, fx)[key]) end

function M.add(tr, kind, at, shape)
  local key = kind == "METER" and "METER" or kind == "FADER" and (shape or M.first_shape()) or "DISH"
  local file = M.FX[key]
  local fx = r.TrackFX_AddByName(tr, "JS:" .. M.DIR .. file, false, at and (-1000 - at) or -1)
  if fx < 0 or file_of(tr, fx) ~= key then
    error("REAPER could not load " .. file .. ". Is it in Effects/" .. M.DIR .. " and was REAPER restarted since?", 0)
  end
  if kind ~= "METER" then M.set(tr, fx, "role", M.ROLE[kind]) end
  if r.TrackFX_GetOpen(tr, fx) then r.TrackFX_Show(tr, fx, 2); r.TrackFX_Show(tr, fx, 0) end
  return fx
end

local function scale()
  local ok, s = r.ThemeLayout_GetLayout("mcp", -3)
  local v = ok and tonumber(s) or 256
  return (v and v >= 128 and v <= 2048) and v / 256 or 1
end

local function size_line(pad)
  local s = scale()
  return string.format("%sJS_DIMS %d %d", pad, math.floor(M.WIN_W * s + 0.5), math.floor((M.WIN_H + M.WIN_BAR) * s + 0.5))
end

function M.show_in_mixer(tr, list, sized)
  local want, size, n = {}, {}, 0
  for _, fx in ipairs(list) do local g = r.TrackFX_GetFXGUID(tr, fx); if g then want[g] = true; n = n + 1 end end
  for _, fx in ipairs(sized or {}) do local g = r.TrackFX_GetFXGUID(tr, fx); if g then size[g] = true; n = n + 1 end end
  if n == 0 then return end
  local ok, chunk = r.GetTrackStateChunk(tr, "", false)
  if not ok or not chunk then return end
  local out, hit, done = {}, false, false
  local dims, float = false, nil
  for ln in (chunk .. "\n"):gmatch("(.-)\n") do
    local line = ln
    local id = line:match("^%s*FXID%s+(%S+)")
    if line:match("^%s*JS_DIMS%s") then dims = true
    elseif line:match("^%s*FLOATPOS%s") then float = #out + 1 end
    if id then
      hit = want[id] == true
      if size[id] and not dims and float then
        table.insert(out, float, size_line(out[float]:match("^(%s*)") or ""))
        done = true
      end
      dims, float = false, nil
    elseif hit then
      local w = line:match("^%s*WAK%s+%-?%d+%s+(%d+)")
      if w then
        local v = tonumber(w) or 0
        if math.floor(v / 2) % 2 == 0 then line = (line:gsub("^(%s*WAK%s+%-?%d+%s+)(%d+)", "%1" .. (v + 2), 1)); done = true end
        hit = false
      end
    end
    out[#out + 1] = line
  end
  if done then r.SetTrackStateChunk(tr, table.concat(out, "\n"), false) end
end

M.LAYOUT, M.LAYOUT_BUS, M.LKEY = "Dish full", "Dish bus", "P_EXT:EON_Dish_Layout"
function M.wear(tr)
  local _, now = r.GetSetMediaTrackInfo_String(tr, "P_MCP_LAYOUT", "", false)
  local _, kept = r.GetSetMediaTrackInfo_String(tr, M.LKEY, "", false)
  local want = M.find(tr, "BUS") and M.LAYOUT_BUS or M.LAYOUT
  local ours = now == M.LAYOUT or now == M.LAYOUT_BUS
  if now == want or (kept ~= "" and not ours) then return end
  if kept == "" then r.GetSetMediaTrackInfo_String(tr, M.LKEY, (now == "" or ours) and "-" or now, true) end
  r.GetSetMediaTrackInfo_String(tr, "P_MCP_LAYOUT", want, true)
end
function M.unwear(tr)
  local _, kept = r.GetSetMediaTrackInfo_String(tr, M.LKEY, "", false)
  if kept == "" then return false end
  local _, now = r.GetSetMediaTrackInfo_String(tr, "P_MCP_LAYOUT", "", false)
  if now == M.LAYOUT or now == M.LAYOUT_BUS then r.GetSetMediaTrackInfo_String(tr, "P_MCP_LAYOUT", kept == "-" and "" or kept, true) end
  r.GetSetMediaTrackInfo_String(tr, M.LKEY, "", true)
  return true
end

M.file_of = file_of

local function insides(L, from, to)
  local at, txt, i, off = {}, {}, 1, false
  while i <= #L do
    local w, n = L[i]:match("^%s*(%S+)%s*%S*%s*(%S*)")
    if w == "BYPASS" then off = n ~= "0"
    elseif (w == "<VST" or w == "<JS_SER") and not (from and i >= from and i <= to) then
      local a = i + 1
      while i <= #L and not L[i]:match("^%s*>%s*$") do i = i + 1 end
      at[#at + 1] = { a, i - 1, off }; txt[#txt + 1] = table.concat(L, "\n", a, i - 1)
    end
    i = i + 1
  end
  return at, txt
end
local function lines_of(s) local L = {}; for l in (s .. "\n"):gmatch("(.-)\r?\n") do L[#L + 1] = l end; return L end
local function turn(tr, fx, key, first)
  local guid = r.TrackFX_GetFXGUID(tr, fx)
  if not guid or not r.file_exists(r.GetResourcePath() .. "/Effects/" .. M.DIR .. M.FX[key]) then return false end
  local ok, chunk = r.GetTrackStateChunk(tr, "", false); if not ok then return false end
  local L, id, js = lines_of(chunk), nil, nil
  for i = 1, #L do if L[i]:find("FXID " .. guid, 1, true) then id = i; break end end
  if not id then return false end
  for i = id - 1, 1, -1 do
    if L[i]:match("^%s*FXID%s") then return false end
    if L[i]:match("^%s*<JS%s") then js = i; break end
  end
  local line = js and first(L[js]); if not line then return false end
  L[js] = line
  local float, sized
  for i = js, id do if L[i]:match("^%s*JS_DIMS%s") then sized = true elseif L[i]:match("^%s*FLOATPOS%s") then float = i end end
  if float and not sized then L[float] = size_line(L[float]:match("^(%s*)")) .. "\n" .. L[float] end
  local at, had = insides(L, js, id)
  local out, i = {}, 1
  for _, p in ipairs(at) do
    if not p[3] then
      if p[1] > i then out[#out + 1] = table.concat(L, "\n", i, p[1] - 1) end
      i = p[2] + 1
    end
  end
  out[#out + 1] = table.concat(L, "\n", i)
  local n = r.TrackFX_GetCount(tr)
  r.SetTrackStateChunk(tr, table.concat(out, "\n"), true)
  local same = r.TrackFX_GetCount(tr) == n and file_of(tr, fx) == key
  if same and #had > 0 then
    local _, c = r.GetTrackStateChunk(tr, "", false)
    local N = lines_of(c); local p, q
    for k = 1, #N do if N[k]:match("^%s*<JS%s") then p = k elseif N[k]:find("FXID " .. guid, 1, true) then q = k; break end end
    local _, now = insides(N, p, q)
    same = #now == #had
    for k = 1, #had do if now[k] ~= had[k] then same = false; break end end
  end
  if not same then r.SetTrackStateChunk(tr, table.concat(L, "\n"), true); M.rewrote = (M.rewrote or 0) + 1 end
  return file_of(tr, fx) == key
end
function M.shape(tr, fx, key)
  local was = file_of(tr, fx)
  if not was or was == key or was == "METER" or was == "OLD" then return false end
  return turn(tr, fx, key, function(s)
    local a, b = s:find(M.FX[was], 1, true); return a and s:sub(1, a - 1) .. M.FX[key] .. s:sub(b + 1)
  end)
end

local GK = { ["ChannelTool_ReaKit.jsfx"] = true, ["GainKitPro_ReaKit.jsfx"] = true }
function M.is_gk(tr, fx)
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
  return ok and GK[id:gsub("\\", "/"):match("([^/]+)$") or ""] or false
end

local REST = { ["hp freq (hz)"] = 20, ["lp freq (hz)"] = 20000, ["l trim (db)"] = 0, ["r trim (db)"] = 0, ["gain (db)"] = 0, ["format"] = 0 }
function M.gk_works(tr, fx)
  for i = 0, math.min(12, r.TrackFX_GetNumParams(tr, fx)) - 1 do
    local _, n = r.TrackFX_GetParamName(tr, fx, i, ""); local want = REST[n:lower()]
    if want and (math.abs(r.TrackFX_GetParam(tr, fx, i) - want) > 1e-6 or r.GetFXEnvelope(tr, fx, i, false)) then return true end
  end
  return false
end
function M.gk_turn(tr, fx)
  if not M.is_gk(tr, fx) then return false end
  return turn(tr, fx, "DISH", function(s)
    local pad, rest = s:match('^(%s*<JS )"[^"]*"(.*)$')
    if not pad then pad, rest = s:match("^(%s*<JS )%S+(.*)$") end
    return pad and pad .. M.DIR .. M.FX.DISH .. rest
  end)
end

function M.first_shape() return M.sw("strip") and M.theme_has() and "TALL" or "ROW" end

function M.room(tr)
  if get(tr, "F_MCP_FXSEND_SCALE") < M.ROOM then M.change(tr, "F_MCP_FXSEND_SCALE", M.ROOM) end
  if get(tr, "F_MCP_SENDRGN_SCALE") > M.SENDS then M.change(tr, "F_MCP_SENDRGN_SCALE", M.SENDS) end
end

function M.old_here()
  for i = 0, r.CountTracks(0) do
    local tr = i == 0 and r.GetMasterTrack(0) or r.GetTrack(0, i - 1)
    for fx = 0, r.TrackFX_GetCount(tr) - 1 do if file_of(tr, fx) == "OLD" then return true end end
  end
  return false
end

function M.recall(tr)
  local _, s = r.GetSetMediaTrackInfo_String(tr, M.KEY, "", false)
  if s == "" then return nil end
  local t = {}
  for k, v in s:gmatch("([%w_]+)=([^;]+)") do t[k] = tonumber(v) end
  return t
end
function M.change(tr, key, v)
  local old = get(tr, key)
  if old == v then return end
  local t = M.recall(tr) or {}
  if t[key] == nil then t[key] = old end
  local s = {}
  for k, x in pairs(t) do s[#s + 1] = string.format("%s=%.17g", k, x) end
  table.sort(s)
  r.GetSetMediaTrackInfo_String(tr, M.KEY, table.concat(s, ";"), true)
  r.SetMediaTrackInfo_Value(tr, key, v)
end

function M.unchange(tr, keys)
  local t = M.recall(tr); if not t then return end
  local s = {}
  for _, k in ipairs(keys) do if t[k] ~= nil then r.SetMediaTrackInfo_Value(tr, k, t[k]); t[k] = nil end end
  for k, x in pairs(t) do s[#s + 1] = string.format("%s=%.17g", k, x) end
  table.sort(s)
  r.GetSetMediaTrackInfo_String(tr, M.KEY, table.concat(s, ";"), true)
end
function M.is_hp(tr)
  local _, s = r.GetSetMediaTrackInfo_String(tr, M.HPKEY, "", false)
  return s == "1"
end

function M.strip(tr, keep)
  local gone = 0
  for fx = r.TrackFX_GetCount(tr) - 1, 0, -1 do
    local k = M.ours(tr, fx)
    if k and k ~= keep then r.TrackFX_Delete(tr, fx); gone = gone + 1 end
  end
  if tr == r.GetMasterTrack(0) then return gone, false end
  M.unwear(tr)
  for s = r.GetTrackNumSends(tr, 0) - 1, 0, -1 do
    local dst = r.GetTrackSendInfo_Value(tr, 0, s, "P_DESTTRACK")
    if dst and M.is_hp(dst) then r.RemoveTrackSend(tr, 0, s) end
  end
  local t = M.recall(tr)
  if t then
    for k, v in pairs(t) do r.SetMediaTrackInfo_Value(tr, k, v) end
    r.GetSetMediaTrackInfo_String(tr, M.KEY, "", true)
  end
  return gone, t ~= nil
end

function M.choice(tr)
  local _, s = r.GetSetMediaTrackInfo_String(tr, M.CKEY, "", false)
  return M.KINDS[s] and s or nil
end
function M.set_choice(tr, kind) r.GetSetMediaTrackInfo_String(tr, M.CKEY, M.KINDS[kind] and kind or "", true) end

function M.sw(key)
  if key == "row" then return r.GetExtState(M.SEC, "row_bottom") == "1" end
  if key == "color" then return r.GetExtState(M.SEC, "start_color") ~= "0" end
  if key == "new" then return r.GetExtState(M.SEC, "new_tracks") == "1" end
  local _, v = r.GetProjExtState(0, M.SEC, key)
  if v == "" then v = r.GetExtState(M.SEC, "sw_" .. key) end
  return v ~= "0"
end
function M.set_sw(key, on)
  if key == "row" then r.SetExtState(M.SEC, "row_bottom", on and "1" or "0", true) return end
  if key == "color" then r.SetExtState(M.SEC, "start_color", on and "1" or "0", true) return end
  if key == "new" then r.SetExtState(M.SEC, "new_tracks", on and "1" or "0", true) return end
  local v = on and "1" or "0"
  r.SetProjExtState(0, M.SEC, key, v); r.SetExtState(M.SEC, "sw_" .. key, v, true)
  r.MarkProjectDirty(0)
end

function M.once(title, work, quiet)
  r.Undo_BeginBlock2(0); r.PreventUIRefresh(1)
  local ok, res = xpcall(work, function(e) return tostring(e) end)
  r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, title, -1)
  r.TrackList_AdjustWindows(false); r.UpdateArrange()
  if not ok then
    if r.Undo_CanUndo2(0) == title then r.Undo_DoUndo2(0) end
    if not quiet then r.MB("Nothing was changed.\n\n" .. res, "EON Dish", 0) end
    return nil
  end
  return res
end

local ENV = { VOLENV2 = 1, VOLENV3 = 1, PANENV2 = 0, WIDTHENV2 = 1, DUALPANENV2 = false, DUALPANENVL2 = false }

local function automated(tr)
  for i = 0, r.CountTrackEnvelopes(tr) - 1 do
    local env = r.GetTrackEnvelope(tr, i)
    local _, c = r.GetEnvelopeStateChunk(env, "", false)
    local tag = c:match("^<(%w+)")
    local rest = ENV[tag]
    if rest ~= nil and c:match("\nACT 1") then
      if r.CountAutomationItems(env) > 0 then return true end
      local mode = r.GetEnvelopeScalingMode(env)
      for k = 0, r.CountEnvelopePoints(env) - 1 do
        local _, _, v = r.GetEnvelopePoint(env, k)
        if not rest or math.abs(r.ScaleFromEnvelopeMode(mode, v) - rest) > 1e-9 then return true end
      end
    end
  end
  return false
end

local js_inst = {}
local function last_instrument(tr)
  local last = -1
  for fx = 0, r.TrackFX_GetCount(tr) - 1 do
    local _, ty = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_type")
    if ty:sub(-1) == "i" then last = fx
    elseif ty == "JS" and not file_of(tr, fx) then
      local _, ins = r.TrackFX_GetIOSize(tr, fx)
      local _, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
      local tagged = js_inst[id]
      if tagged == nil then
        local f = io.open(r.GetResourcePath() .. "/Effects/" .. id, "r")
        local head = f and f:read(4096) or ""
        if f then f:close() end
        local tags = ("\n" .. head):match("\n/?/?%s*tags:([^\n]*)") or ""
        tagged = tags:lower():find("instrument", 1, true) ~= nil
        js_inst[id] = tagged
      end
      if ins == 0 or tagged then last = fx end
    end
  end
  return last
end
M.last_instrument = last_instrument

local function top_place(tr, bus)
  local top = M.find(tr, bus and "BUS" or "INPUT"); if not top then return end
  local inst = bus and -1 or last_instrument(tr)
  return top, inst < 0 and 0 or (top < inst and inst or inst + 1)
end
function M.top_right(tr, bus) local top, want = top_place(tr, bus); return top == want end
function M.order(tr, bus)
  local n = 0
  local top, want = top_place(tr, bus)
  if top and top ~= want then r.TrackFX_CopyToTrack(tr, top, tr, want, true); n = n + 1 end
  local f = M.find(tr, "FADER")
  if f and f ~= r.TrackFX_GetCount(tr) - 1 then r.TrackFX_CopyToTrack(tr, f, tr, r.TrackFX_GetCount(tr) - 1, true); n = n + 1 end
  return n
end

local function items(tr)
  local audio, midi = false, false
  for i = 0, r.CountTrackMediaItems(tr) - 1 do
    local tk = r.GetActiveTake(r.GetTrackMediaItem(tr, i))
    if tk then if r.TakeIsMIDI(tk) then midi = true else audio = true end end
  end
  return audio, midi
end

local function level_notes(t, law0, mode0)
  local tr = t.tr
  if automated(tr) then t.notes[#t.notes + 1] = "has a volume or pan line: the level follows it, the color stays where the fader itself stands" end
  if r.GetSetTrackGroupMembership(tr, "VOLUME_VCA_FOLLOW", 0, 0) ~= 0 or r.GetSetTrackGroupMembershipHigh(tr, "VOLUME_VCA_FOLLOW", 0, 0) ~= 0 then
    t.notes[#t.notes + 1] = "follows a VCA fader: the level follows it, the color stays where the track's own fader stands"
  end
  local mode = get(tr, "I_PANMODE"); if mode < 0 then mode = mode0 end
  local law = get(tr, "D_PANLAW"); if law < 0 then law = law0 end
  local odd = (mode == 6 and (get(tr, "D_DUALPANL") ~= -1 or get(tr, "D_DUALPANR") ~= 1))
    or (mode == 5 and (get(tr, "D_WIDTH") ~= 1 or get(tr, "D_PAN") ~= 0))
    or (mode ~= 5 and mode ~= 6 and get(tr, "D_PAN") ~= 0 and math.abs(law - 1) > 1e-9)
  if odd then t.notes[#t.notes + 1] = "is panned with something other than REAPER's plain pan at 0 dB: the level is right, the color's left and right are only roughly right" end
  if get(tr, "D_VOL") > 15.85 then t.notes[#t.notes + 1] = "has its fader above +24 dB: the color stops following there" end
end

function M.plan(only)
  local n = r.CountTracks(0)
  local T, idx = {}, {}
  local _, l0 = r.get_config_var_string("panlaw"); local _, m0 = r.get_config_var_string("panmode")
  local law0, mode0 = tonumber(l0) or 1, tonumber(m0) or 3
  local depth = 0
  local new_master = false
  for tr in pairs(only or {}) do if M.choice(tr) == "master" then new_master = true end end
  for i = 1, n do
    local tr = r.GetTrack(0, i - 1)
    local t = { tr = tr, i = i, notes = {}, from = {}, depth = depth }
    depth = math.max(0, depth + math.floor(get(tr, "I_FOLDERDEPTH")))
    idx[r.GetTrackGUID(tr)] = t; T[i] = t
    t.hp = M.is_hp(tr)
    local fad = M.find(tr, "FADER")
    t.has = fad ~= nil
    t.cur = M.find(tr, "MASTER") and "master" or (fad and (M.val(tr, fad, "kind") > 0.5 and "bus" or "track")) or "off"
    t.choice = M.choice(tr)
    if only and not only[tr] then t.choice, t.fixed = (t.cur == "master" and new_master) and "off" or t.cur, true end
    if t.choice == "master" then
      if T.master then t.choice, t.twice = nil, true else T.master = t end
    end
    t.audio, t.midi = items(tr)
    t.inst = last_instrument(tr)
    t.own = t.audio or t.inst >= 0 or (t.midi and r.TrackFX_GetCount(tr) > 0)
      or (get(tr, "I_RECARM") == 1 and get(tr, "I_RECINPUT") >= 0 and get(tr, "I_RECINPUT") < 4096)
    if not t.has and get(tr, "I_FXEN") == 0 then t.why = "its FX chain is switched off" end
    t.hear = t.own
  end

  for _, t in ipairs(T) do
    local par = r.GetParentTrack(t.tr)
    if par and get(t.tr, "B_MAINSEND") == 1 then t.par = idx[r.GetTrackGUID(par)] end
  end
  for _, t in ipairs(T) do
    if t.par and not t.par.hp then t.par.from[#t.par.from + 1] = { src = t, via = "folder", bent = get(t.tr, "C_MAINSEND_OFFS") == 0 } end
    for s = 0, r.GetTrackNumSends(t.tr, -1) - 1 do
      local g = function(k) return r.GetTrackSendInfo_Value(t.tr, -1, s, k) end
      local ch, dst, how = math.floor(g("I_SRCCHAN")), math.floor(g("I_DSTCHAN")), g("I_SENDMODE")
      local src = idx[r.GetTrackGUID(r.GetTrackSendInfo_Value(t.tr, -1, s, "P_SRCTRACK"))]
      if ch >= 0 and src and not t.hp then
        if dst & 1023 == 0 then t.from[#t.from + 1] = { src = src, via = "send", bent = (ch & 1023) == 0 and how ~= 1 } end
        if how == 1 then src.notes[#src.notes + 1] = "has a send taken BEFORE its effects: that send skips Dish" end
        if how == 3 then src.notes[#src.notes + 1] = "has a send taken before its fader: with TRICK on, that send carries the trick's bend. For headphones use Dish's headphone track" end
      end
    end
    if r.GetTrackNumSends(t.tr, 1) > 0 and not t.hp then t.notes[#t.notes + 1] = "goes straight to a hardware output: with TRICK on, that output hears it slightly rounded off" end
  end
  local moved = true
  while moved do
    moved = false
    for _, t in ipairs(T) do
      if not t.hear then for _, f in ipairs(t.from) do if f.src.hear then t.hear = true; moved = true; break end end end
    end
  end

  local blank_too = M.sw("blank")
  for _, t in ipairs(T) do
    local g = true
    if t.why then g = false; t.reason = "its plugins are switched off"
    elseif not t.hear and not blank_too then g = false; t.reason = "blank" end
    t.g_on = g
    if t.hp then t.on, t.choice = false, nil
    elseif t.choice then t.on = t.choice ~= "off"
    else t.on = g end
  end
  for _, t in ipairs(T) do
    local bent, plain, nf, ns = false, false, 0, 0
    for _, f in ipairs(t.from) do

      if f.src.on and f.bent and f.src.choice ~= "master" then
        bent = true
        if f.via == "folder" then nf = nf + 1 else ns = ns + 1 end
      elseif f.src.hear then plain = true end
    end
    t.wired = bent and "bus" or "track"
    t.guess = t.g_on and t.wired or "off"
    t.want = t.hp and "off" or t.choice or t.guess
    t.kind = t.want
    if t.guess == "bus" then
      t.reason = ns == 0 and string.format(nf == 1 and "%d track feeds it" or "%d tracks feed it", nf)
        or nf == 0 and string.format(ns == 1 and "%d track sends to it" or "%d tracks send to it", ns)
        or string.format("%d tracks feed it", nf + ns)
    elseif t.guess == "track" then
      t.reason = t.inst >= 0 and "instrument: Dish sits after it" or t.audio and "audio" or t.midi and "MIDI"
        or not t.hear and "blank for now" or t.own and "records" or "takes tracks without Dish"
    end
    if t.on then
      if t.want ~= "master" then level_notes(t, law0, mode0) end
      local bus = t.want == "bus"
      if bus and bent and t.own then t.notes[#t.notes + 1] = "is a folder or return that also makes sound of its own: that sound skips INPUT, and TRICK changes it a little" end
      if bus and bent and plain then t.notes[#t.notes + 1] = "is fed by tracks with and without Dish: with TRICK on, the ones without come out a little louder on peaks" end
      if bus and not bent then t.notes[#t.notes + 1] = "is set to Bus, but no track with Dish feeds it: with TRICK on, a Bus changes plain sound a little" end
      if t.want == "track" and bent then t.notes[#t.notes + 1] = "is set to Track, but tracks with Dish feed it: with TRICK on, their sound is not taken back here" end
      if t.want ~= "master" and get(t.tr, "C_MAINSEND_OFFS") ~= 0 then t.notes[#t.notes + 1] = "does not go to channels 1/2 of its folder or the master: TRICK is not taken back there" end
    end
    if t.twice then t.notes[#t.notes + 1] = "was picked as Master too: a song has one, and \"" .. M.name(T.master.tr) .. "\" is it" end
  end

  local mt = T.master
  if mt then
    local through = { [mt] = true }
    local grew = true
    while grew do
      grew = false
      for _, t in ipairs(T) do
        if through[t] then for _, f in ipairs(t.from) do if not through[f.src] then through[f.src] = true; grew = true end end end
      end
    end
    for _, t in ipairs(T) do
      if t.on and t ~= mt and (not through[t] or (not t.par and get(t.tr, "B_MAINSEND") == 1)) then
        t.notes[#t.notes + 1] = "reaches REAPER's master without passing the track picked as Master: with TRICK on, it is not taken back"
      end
    end
  end

  local m = r.GetMasterTrack(0)
  T.m_has = M.find(m, "MASTER") ~= nil
  T.has, T.waiting = T.m_has, 0
  for _, t in ipairs(T) do
    if t.hp then T.hp = true else
      if t.cur ~= "off" then T.has = true end
      t.wait = t.cur ~= t.want
      if t.wait then T.waiting = T.waiting + 1 end
    end
  end
  T.m_wait = T.has and (T.m_has ~= (mt == nil))
  return T
end

function M.any_left()
  local i = 0
  while true do
    local p = r.EnumProjects(i); if not p then return false end
    for t = 0, r.CountTracks(p) do
      local tr = t == 0 and r.GetMasterTrack(p) or r.GetTrack(p, t - 1)
      for fx = 0, r.TrackFX_GetCount(tr) - 1 do if file_of(tr, fx) then return true end end
    end
    i = i + 1
  end
end

function M.link_running() return r.GetExtState(M.SEC, "link_id") ~= "" end
function M.start_link(here)
  r.SetExtState(M.SEC, "link_stop", "", false)
  if M.link_running() then return true end
  local id = r.AddRemoveReaScript(true, 0, here .. M.HELPER, true)
  if id and id ~= 0 then r.Main_OnCommand(id, 0); return true end
  return false
end
function M.stop_link() if M.link_running() then r.SetExtState(M.SEC, "link_stop", "1", false) end end

M.AUTO = "dish_helper"
function M.auto_is()
  return (r.GetExtState("EON_Startup", "item." .. M.AUTO):match("^v1|[^|]*|(%d)")) == "1"
end
function M.auto_set(here, on, version)
  local ok, L = pcall(dofile, here .. "eon_startup.lua")
  if not ok or type(L) ~= "table" or not L.register then return false end
  local did = pcall(L.register, { id = M.AUTO, order = 60, product = "EON Dish", label = "Dish helper", version = version or "",
    script = here .. M.HELPER, section = M.SEC, on = on })
  return did
end

local th_file, th_has
function M.theme_has()
  local f = r.GetLastColorThemeFile() or ""
  if f ~= th_file then
    th_file, th_has = f, false
    for k = 0, 4000 do
      local name, d = r.ThemeLayout_GetParameter(k)
      if not name or name == "" then break end
      if d == "EON Dish - helper running" then th_has = true; break end
    end
  end
  return th_has
end
return M
