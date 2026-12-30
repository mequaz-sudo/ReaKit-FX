-- EON Dish: a new send from the selected track; also the window of one send, which the three dots on a strip open.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local _, SELF = r.get_action_context()
local here = (SELF or ""):match("^(.*[/\\])") or ""
local O = dofile(here .. "dish_ops.lua")
local M = O.M
local okw, home = pcall(dofile, here .. "eon_startup.lua")
local WN = okw and type(home) == "table" and home.win
if not (WN and WN.begin) then r.MB("A file is missing beside this script: eon_startup.lua.", "EON Dish", 0) return end
local get, info = r.GetMediaTrackInfo_Value, r.GetTrackSendInfo_Value

local C = {
  bg = { 0x16, 0x1F, 0x28 }, raised = { 0x1C, 0x27, 0x32 }, line = { 0x28, 0x36, 0x44 }, line2 = { 0x34, 0x46, 0x5A },
  text = { 0xDB, 0xE3, 0xEA }, muted = { 0x8B, 0x95, 0xA1 }, accent = { 0x3A, 0x86, 0xD0 }, warn = { 0xE0, 0xA0, 0x40 }, on_accent = { 0xFF, 0xFF, 0xFF },
}
local W, H = 300, 462
local ST = { title = "EON Dish send", key = "dish_send", W = W, H = H }
local S, mx, my = 1, 0, 0
local function col(c, a) gfx.set(c[1] / 255, c[2] / 255, c[3] / 255, a or 1) end

local function over_col(c, b, t) gfx.set((b[1] + (c[1] - b[1]) * t) / 255, (b[2] + (c[2] - b[2]) * t) / 255, (b[3] + (c[3] - b[3]) * t) / 255, 1) end
local function px(v) return math.floor(v * S + 0.5) end
local function box(x, y, w, h, rad)
  x, y, w, h = px(x), px(y), px(w), px(h)
  local q = math.min(px(rad or 0), w // 2, h // 2)
  if q < 1 then gfx.rect(x, y, w, h, 1) return end
  gfx.rect(x + q, y, w - 2 * q, h, 1); gfx.rect(x, y + q, w, h - 2 * q, 1)
  local x2, y2 = x + w - q - 1, y + h - q - 1
  gfx.circle(x + q, y + q, q, 1, 1); gfx.circle(x2, y + q, q, 1, 1); gfx.circle(x + q, y2, q, 1, 1); gfx.circle(x2, y2, q, 1, 1)
end
local function thick(n) return math.max(1, math.floor((n or 1.6) * S + 0.5)) end
local function ln(x1, y1, x2, y2, t)
  local a, b, c, d, n = px(x1), px(y1), px(x2), px(y2), thick(t)
  local steep = math.abs(d - b) >= math.abs(c - a)
  for k = 0, n - 1 do
    local o = k - (n - 1) // 2
    if steep then gfx.line(a + o, b, c + o, d, 1) else gfx.line(a, b + o, c, d + o, 1) end
  end
end
local FONT = (r.GetOS() or ""):find("Win") and "Segoe UI" or "Helvetica"
local FONTS, font_s, font_n = {}, 0, 0
local function font(size, bold)
  if S ~= font_s then FONTS, font_s, font_n = {}, S, 0 end
  local k = size * 2 + (bold and 1 or 0)
  if FONTS[k] then gfx.setfont(FONTS[k]) return end
  font_n = font_n + 1; FONTS[k] = font_n
  gfx.setfont(font_n, FONT, px(size), bold and string.byte("b") or 0)
end
local function text_w(s) return gfx.measurestr(s) / S end
local function text(s, x, y) gfx.x, gfx.y = px(x), px(y); gfx.drawstr(s) end
local function mid(s, x, y, w, h) local a, b = gfx.measurestr(s); gfx.x, gfx.y = math.floor(px(x) + (px(w) - a) / 2), math.floor(px(y) + (px(h) - b) / 2); gfx.drawstr(s) end
local function fit(s, w)
  if text_w(s) <= w then return s end
  local n = #s
  while n > 1 and text_w(s:sub(1, n) .. "...") > w do n = n - 1; while n > 1 and (s:byte(n + 1) or 0) & 0xC0 == 0x80 do n = n - 1 end end
  return s:sub(1, n) .. "..."
end

local function by_guid(g)
  for i = 0, r.CountTracks(0) - 1 do local t = r.GetTrack(0, i); if r.GetTrackGUID(t) == g then return t end end
end
local function tname(tr)
  local _, n = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  return n ~= "" and n or string.format("Track %d", math.floor(get(tr, "IP_TRACKNUMBER")))
end
local GREY, AMBER = { 158, 168, 184 }, { 255, 190, 85 }
local function tcol(tr)
  if M.is_hp(tr) then return AMBER end
  local c = math.floor(get(tr, "I_CUSTOMCOLOR"))
  if c < 0x1000000 then return GREY end
  local a, b, d = r.ColorFromNative(c & 0xFFFFFF)
  local l = (a * 0.299 + b * 0.587 + d * 0.114) / 255
  if l < 0.38 then local q = (0.38 - l) / (1 - l); a, b, d = a + (255 - a) * q, b + (255 - b) * q, d + (255 - d) * q end
  return { a, b, d }
end

local view, V = nil, {}
local gone = false
local pop
local drag, todo, find, scroll = nil, nil, "", 0
local last_x, last_y

local function nth_of(src, dst, i) local n = 0; for k = 0, i do if info(src, 0, k, "P_DESTTRACK") == dst then n = n + 1 end end return n end
local function find_send()
  V.src, V.dst = by_guid(V.sg), by_guid(V.dg); V.i = nil
  if not (V.src and V.dst) then return false end
  local n = 0
  for k = 0, r.GetTrackNumSends(V.src, 0) - 1 do
    if info(V.src, 0, k, "P_DESTTRACK") == V.dst then n = n + 1; if n == V.nth then V.i = k; return true end end
  end
  return false
end

local function read_list()
  V.src = by_guid(V.sg); if not V.src then return false end
  local feeds, stack = { [V.src] = true }, { V.src }
  local kids = {}
  for i = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, i); local p = r.GetParentTrack(t)
    if p and get(t, "B_MAINSEND") == 1 then kids[p] = kids[p] or {}; kids[p][#kids[p] + 1] = t end
  end
  while #stack > 0 do
    local t = table.remove(stack)
    local function add(x) if x and not feeds[x] then feeds[x] = true; stack[#stack + 1] = x end end
    for k = 0, r.GetTrackNumSends(t, -1) - 1 do add(info(t, -1, k, "P_SRCTRACK")) end
    for _, x in ipairs(kids[t] or {}) do add(x) end
  end
  local has = {}
  for k = 0, r.GetTrackNumSends(V.src, 0) - 1 do has[info(V.src, 0, k, "P_DESTTRACK")] = true end
  V.rows = {}
  for i = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, i)
    if not feeds[t] then V.rows[#V.rows + 1] = { tr = t, name = tname(t), col = tcol(t), has = has[t] } end
  end
  return true
end

local function take_note()
  local a = r.GetExtState("EON_Dish", "send_ask")
  if a == "" then return false end
  r.DeleteExtState("EON_Dish", "send_ask", false)
  local note, x, y, t = a:match("^(.*)@(%-?%d+),(%-?%d+),([%d%.]+)$")
  t = tonumber(t)
  if not t or r.time_precise() - t > 5 or r.time_precise() < t then return false end
  last_x, last_y = tonumber(x), tonumber(y)
  local p = {}; for w in note:gmatch("[^|]+") do p[#p + 1] = w end
  pop, drag, find, scroll = nil, nil, "", 0
  if p[1] == "send" and p[4] then
    V = { sg = p[2], dg = p[3] }; V.src, V.dst = by_guid(p[2]), by_guid(p[3])
    if not (V.src and V.dst) then return false end
    V.nth = nth_of(V.src, V.dst, tonumber(p[4])); view = "send"
    return find_send()
  elseif p[1] == "add" and p[2] then
    V = { sg = p[2] }; view = "add"; return read_list()
  end
  return false
end

local down, pressed, released, click = false, false, false, false
local function over(x, y, w, h) return mx >= x and mx < x + w and my >= y and my < y + h end
local ZONES
local function hit(name, x, y, w, h)
  if ZONES then ZONES[name] = { x, y, w, h } end
  return click and over(x, y, w, h)
end
local function button(name, x, y, w, h, word, on, off)
  local c = on and C.accent or C.line2
  if off then over_col(c, C.bg, 0.4) elseif over(x, y, w, h) and not pop then over_col(C.text, c, 0.10) else col(c) end
  box(x, y, w, h, 5)
  font(12, true); col(on and C.on_accent or C.text, off and 0.4 or 1); mid(word, x, y, w, h)
  return not off and hit(name, x, y, w, h)
end
local function label(s, x, y) font(11, true); col(C.muted); text(s, x, y) end
local function chip(tr, x, y, w)
  col(tcol(tr)); box(x, y + 2, 13, 13, 2)
  font(14, true); col(C.text); local s = fit(tname(tr), w - 19); text(s, x + 19, y - 1)
  return 19 + text_w(s)
end
local function undo(word) r.Undo_OnStateChangeEx2(0, word, 1, -1) end
local function put(key, v, word) r.SetTrackSendInfo_Value(V.src, 0, V.i, key, v); undo(word) end

local TB, ZERO = { { 12, 1 }, { 10, 0.98 }, { 5, 0.86 }, { 0, 0.74 }, { -5, 0.62 }, { -10, 0.50 }, { -20, 0.36 }, { -30, 0.245 }, { -40, 0.15 }, { -60, 0.06 }, { -150, 0 } }, 0.74
local function along(v, from, to)
  if v >= TB[1][from] then return TB[1][to] end
  for i = 2, #TB do
    local a, b = TB[i - 1], TB[i]
    if v >= b[from] then return b[to] + (v - b[from]) / (a[from] - b[from]) * (a[to] - b[to]) end
  end
  return TB[#TB][to]
end
local function pos(v) return v > 0 and along(20 * math.log(v, 10), 1, 2) or 0 end
local function level(p) return p <= 0 and 0 or p == ZERO and 1 or 10 ^ (along(p, 2, 1) / 20) end
local function ui(v) return V.i + r.GetTrackNumSends(V.src, 1) end
local function now_vol() local ok, v, p = r.GetTrackSendUIVolPan(V.src, ui()); if ok then return v, p end return info(V.src, 0, V.i, "D_VOL"), info(V.src, 0, V.i, "D_PAN") end
local function set_knob(what, p, done)
  if what == "level" then r.SetTrackSendUIVol(V.src, ui(), level(p), done) else r.SetTrackSendUIPan(V.src, ui(), p * 2 - 1, done) end
  if done ~= 0 then undo(what == "level" and "Adjust send volume" or "Adjust send pan") end
end
local tap = {}
local function knob(what, cx, cy, rad, p, c, zero)
  local on = drag and drag.what == what
  local a0, a1 = -0.75 * math.pi, 0.75 * math.pi
  col({ 0x10, 0x14, 0x18 }); gfx.circle(px(cx), px(cy), px(rad + 2.5), 1, 1)
  local k = (on or (over(cx - rad, cy - rad, 2 * rad, 2 * rad) and not pop)) and 1.12 or 1
  col({ math.min(255, c[1] * k), math.min(255, c[2] * k), math.min(255, c[3] * k) }); gfx.circle(px(cx), px(cy), px(rad), 1, 1)
  local a = a0 + (a1 - a0) * p
  col({ 0x14, 0x17, 0x1B }); ln(cx + math.sin(a) * rad * 0.42, cy - math.cos(a) * rad * 0.42, cx + math.sin(a) * rad * 0.9, cy - math.cos(a) * rad * 0.9, 3)
  if hit(what, cx - rad - 3, cy - rad - 3, 2 * rad + 6, 2 * rad + 6) then
    local t = r.time_precise()
    if tap.what == what and t - tap.t < 0.35 then tap = {}; drag = nil; set_knob(what, zero, 1)
    else tap = { what = what, t = t }; drag = { what = what, y = gfx.mouse_y, p = p, last = p, fine = gfx.mouse_cap & 12 } end
  end
end
local function run_drag()
  if not drag then return end
  if not down then if drag.moved then set_knob(drag.what, drag.last, 1) end drag = nil return end
  local fine = gfx.mouse_cap & 12
  if fine ~= drag.fine then drag.fine, drag.y, drag.p = fine, gfx.mouse_y, drag.last end
  local p = math.max(0, math.min(1, drag.p + (drag.y - gfx.mouse_y) / (180 * S * ((fine & 4 ~= 0) and 4 or (fine & 8 ~= 0) and 16 or 1))))
  if p ~= drag.last then drag.last = p; drag.moved = true; set_knob(drag.what, p, 0) end
end
local function pan_word(p) local n = math.floor(math.abs(p) * 100 + 0.5); return n == 0 and "C" or n .. (p < 0 and "L" or "R") end
local function audio_items(tr, src)
  local t, n = {}, math.floor(get(tr, "I_NCHAN"))
  if src then t[1] = { "None", -1 } end
  for c = 0, n - 2, 2 do t[#t + 1] = { ("%d / %d"):format(c + 1, c + 2), c } end
  for c = 0, math.min(n, 8) - 1 do t[#t + 1] = { ("%d, mono"):format(c + 1), c + 1024 } end
  return t
end
local function word_of(items, v) for _, it in ipairs(items) do if it[2] == v then return it[1] end end return "Other" end
local function drop(name, x, y, w, items, v, pick, off)
  over_col(C.line2, C.bg, off and 0.4 or 1); box(x, y, w, 26, 5)
  font(13); col(C.text, off and 0.4 or 1); text(fit(word_of(items, v), w - 30), x + 10, y + 4)
  if not off then ln(x + w - 18, y + 11, x + w - 14, y + 15); ln(x + w - 14, y + 15, x + w - 10, y + 11) end
  if not off and hit(name, x, y, w, 26) then pop = { x = x, y = y + 27, w = w, items = items, now = v, pick = pick, at = 0, born = true } end
end
local MIDI_FROM, MIDI_TO = { { "None", 31 }, { "All", 0 } }, { { "As they come", 0 } }
for c = 1, 16 do MIDI_FROM[#MIDI_FROM + 1] = { "Channel " .. c, c }; MIDI_TO[#MIDI_TO + 1] = { "Channel " .. c, c } end

local function draw_send()
  col(C.raised); box(0, 0, W, 46, 0)
  local dc = tcol(V.dst)
  local a = chip(V.src, 12, 14, 122)
  local x = 12 + a + 10
  col(C.text); ln(x, 22, x + 13, 22); ln(x + 13, 22, x + 9, 18); ln(x + 13, 22, x + 9, 26)
  chip(V.dst, x + 23, 14, W - x - 35)
  col(dc); box(0, 44, W, 3, 0)
  local vol, pan = now_vol()
  local p = pos(vol)
  if drag and drag.what == "level" then p = drag.last elseif drag then pan = drag.last * 2 - 1 end
  knob("level", 42, 84, 21, p, dc, ZERO)
  label("LEVEL", 74, 68); font(16, true); col(C.text); text(("%d%%"):format(math.floor(p / ZERO * 100 + 0.5)), 74, 81)
  knob("pan", 184, 84, 21, (pan + 1) / 2, { 0x8A, 0x90, 0xA0 }, 0.5)
  label("PAN", 216, 68); font(16, true); col(C.text); text(pan_word(pan), 216, 81)
  local g = function(k) return info(V.src, 0, V.i, k) end
  for i, b in ipairs({ { "B_MUTE", "MUTE", "Toggle send mute" }, { "B_MONO", "MONO", "Toggle send mono" }, { "B_PHASE", "\195\152", "Toggle send phase" } }) do
    local on = g(b[1]) > 0
    if button(b[1], 12 + (i - 1) * 94, 120, 88, 26, b[2], on) then todo = function() put(b[1], on and 0 or 1, b[3]) end end
  end

  local hp = M.is_hp(V.dst) and M.find(V.src, "FADER") and true or false
  label("WHEN IT LEAVES THE TRACK", 12, 156)
  local m = g("I_SENDMODE")
  for i, b in ipairs({ { 0, "AFTER FADER" }, { 3, "BEFORE FADER" }, { 1, "BEFORE FX" } }) do
    if button("mode" .. b[1], 12 + (i - 1) * 94, 172, 88, 26, b[2], m == b[1] or (m == 2 and b[1] == 3), hp) then todo = function() put("I_SENDMODE", b[1], "Change send mode") end end
  end
  local function arrow(y) col(C.muted); ln(145, y, 155, y); ln(155, y, 151, y - 4); ln(155, y, 151, y + 4) end
  label("AUDIO CHANNELS", 12, 208)
  drop("audio_from", 12, 224, 126, audio_items(V.src, true), g("I_SRCCHAN"), function(v) put("I_SRCCHAN", v, "Change send channels") end, hp)
  arrow(237); drop("audio_to", 162, 224, 126, audio_items(V.dst), g("I_DSTCHAN"), function(v) put("I_DSTCHAN", v, "Change send channels") end, hp)
  label("MIDI CHANNELS", 12, 260)
  local f = math.floor(g("I_MIDIFLAGS"))
  drop("midi_from", 12, 276, 126, MIDI_FROM, f & 31, function(v) put("I_MIDIFLAGS", (f & ~31) | v, "Change send MIDI channels") end)
  arrow(289); drop("midi_to", 162, 276, 126, MIDI_TO, (f >> 5) & 31, function(v) put("I_MIDIFLAGS", (f & ~(31 << 5)) | (v << 5), "Change send MIDI channels") end, f & 31 == 31)
  col(C.line); box(12, 314, W - 24, 1, 0)
  label("ON EVERY TRACK, SENDS SHOW AS", 12, 322)
  local kn = r.GetExtState("EON_Dish", "sends_knobs") == "1"
  if button("sliders", 12, 338, 135, 26, "SLIDERS", not kn) then todo = function() r.SetExtState("EON_Dish", "sends_knobs", "0", true) end end
  if button("knobs", 153, 338, 135, 26, "KNOBS", kn) then todo = function() r.SetExtState("EON_Dish", "sends_knobs", "1", true) end end
  local at = O.size("sends")
  local list = { 0, 1, 3 }
  local bw = (W - 24 - (#list - 1) * 6) / #list
  for i, v in ipairs(list) do
    if button("size" .. v, 12 + (i - 1) * (bw + 6), 370, bw, 26, O.SIZES[v], at == v) then todo = function() O.size("sends", v) end end
  end
  if button("remove", 12, 414, 135, 28, "REMOVE") then
    todo = function() r.Undo_BeginBlock2(0); r.RemoveTrackSend(V.src, 0, V.i); r.Undo_EndBlock2(0, "Remove send to " .. tname(V.dst), 1); gone = true end
  end
  if button("reaper", 153, 414, 135, 28, "OPEN IN REAPER") then
    todo = function()
      local sel = {}
      for i = 0, r.CountSelectedTracks(0) - 1 do sel[#sel + 1] = r.GetSelectedTrack(0, i) end
      r.PreventUIRefresh(1); r.SetOnlyTrackSelected(V.src); r.SetMixerScroll(V.src); r.Main_OnCommand(40914, 0); r.Main_OnCommand(40293, 0)
      r.SetOnlyTrackSelected(V.src); r.SetTrackSelected(V.src, false); for _, t in ipairs(sel) do r.SetTrackSelected(t, true) end
      r.PreventUIRefresh(-1)
    end
  end
end

local ROW, L_TOP = 28, 84
local function draw_add()
  col(C.raised); box(0, 0, W, 46, 0)
  font(14, true); col(C.muted); text("Send", 12, 13); local w = text_w("Send"); chip(V.src, 12 + w + 8, 14, W - w - 60 - 24)
  col(C.muted); font(14, true); text("to", W - 30, 13)
  col(C.line); box(12, 54, W - 24, 24, 5)
  font(13); col(find ~= "" and C.text or C.muted); text(find ~= "" and fit(find, W - 48) or "Type to find a track", 20, 57)
  local list, f = {}, find:lower()
  for _, q in ipairs(V.rows) do if f == "" or q.name:lower():find(f, 1, true) then list[#list + 1] = q end end
  local FT = 42
  local n = math.floor((H - FT - 4 - L_TOP) / ROW)
  local wheel = gfx.mouse_wheel; gfx.mouse_wheel = 0
  if wheel ~= 0 then scroll = scroll - (wheel > 0 and 2 or -2) end
  scroll = math.max(0, math.min(scroll, #list - n))
  V.shown = list
  for i = 1, math.min(n, #list) do
    local q = list[i + scroll]; local y = L_TOP + (i - 1) * ROW
    if over(6, y, W - 20, ROW) and not q.has then over_col(C.accent, C.bg, 0.55); box(6, y, W - 20, ROW - 2, 4) end
    over_col(q.col, C.bg, q.has and 0.5 or 1); box(14, y + 6, 14, 14, 2)
    font(14); col(q.has and C.muted or C.text); text(fit(q.name, W - 90), 38, y + 3)
    if q.has then ln(W - 38, y + 13, W - 33, y + 18, 2); ln(W - 33, y + 18, W - 24, y + 7, 2)
    elseif hit("to:" .. q.name, 6, y, W - 20, ROW) then todo = function() if O.send_to(V.src, q.tr) then gone = true end end end
  end
  if #list == 0 then font(13); col(C.muted); text("No track of that name.", 14, L_TOP + 4) end
  if #list > n then
    local h = n * ROW - 4
    col(C.line); box(W - 9, L_TOP, 4, h, 2); col(C.muted); box(W - 9, L_TOP + h * scroll / #list, 4, h * n / #list, 2)
  end
  col(C.line); box(8, H - FT, W - 16, 1, 0)
  if over(6, H - 38, W - 12, 32) then over_col(C.accent, C.bg, 0.55); box(6, H - 38, W - 12, 32, 4) end
  col(C.text); ln(21, H - 27, 21, H - 16, 2); ln(15, H - 21.5, 27, H - 21.5, 2)
  font(14); text("New track...", 38, H - 32)
  if hit("new", 6, H - 38, W - 12, 32) then view = "name"; V.name = find end
end
local function make_new() local n = V.name; todo = function() if O.send_new(V.src, n) then gone = true end end end
local function draw_name()
  col(C.raised); box(0, 0, W, 46, 0)
  font(14, true); col(C.text); text("A new track with a send on it", 12, 13)
  label("ITS NAME", 12, 62)
  col(C.line); box(12, 78, W - 24, 32, 5)
  font(15); col(C.text)
  local s = V.name; while s ~= "" and text_w(s) > W - 50 do s = s:sub(utf8.offset(s, 2) or 2) end
  text(s, 22, 84); if math.floor(r.time_precise() * 2) % 2 == 0 then box(23 + text_w(s), 85, 1.5, 18, 0) end
  if button("make", 12, 124, 135, 30, "MAKE IT", true) then make_new() end
  if button("back", 153, 124, 135, 30, "BACK") then view = "add" end
  font(13); col(C.muted)
  for i, l in ipairs({ "It comes at the end of the song, with Dish", "on it as a bus. Put your reverb or delay", "between its two Dish plugins." }) do text(l, 12, 166 + i * 18) end
end

local function draw_pop()
  local h = math.min(#pop.items, 8); local y = math.min(pop.y, H - h * 24 - 6)
  col(C.line2); box(pop.x - 1, y - 1, pop.w + 2, h * 24 + 2, 4); col(C.raised); box(pop.x, y, pop.w, h * 24, 4)
  if gfx.mouse_wheel ~= 0 then pop.at = pop.at - (gfx.mouse_wheel > 0 and 2 or -2); gfx.mouse_wheel = 0 end
  pop.at = math.max(0, math.min(pop.at, #pop.items - h))
  for i = 1, h do
    local it = pop.items[i + pop.at]; local yy = y + (i - 1) * 24
    if over(pop.x, yy, pop.w, 24) then over_col(C.accent, C.raised, 0.6); box(pop.x, yy, pop.w, 24, 3) end
    font(13, it[2] == pop.now); col(C.text); text(it[1], pop.x + 10, yy + 3)
    if ZONES then ZONES["pop:" .. it[1]] = { pop.x, yy, pop.w, 24 } end
    if pressed and over(pop.x, yy, pop.w, 24) then local f = pop.pick; todo = function() f(it[2]) end end
  end
  if #pop.items > h then col(C.muted); box(pop.x + pop.w - 5, y + h * 24 * pop.at / #pop.items, 3, h * 24 * h / #pop.items, 1) end
  if pressed then pop = nil end
end

local count, beat, seen = -1, 0, ""
local function fresh()
  local n = r.GetProjectStateChangeCount(0)
  if n == count then return true end
  count = n; WN.touch(ST)
  if view == "send" then return find_send() end
  return read_list()
end
local function typed(s) if view == "name" then V.name = V.name .. s elseif view == "add" then find = find .. s; scroll = 0 end end
local run
local function loop()
  local c = gfx.getchar()
  if c < 0 then return end
  if c == 27 then if pop then pop = nil elseif view == "name" then view = "add"; read_list() else gfx.quit() return end WN.touch(ST)
  elseif c == 13 then
    if view == "name" then make_new()
    elseif view == "add" and find ~= "" and V.shown and #V.shown == 1 and not V.shown[1].has then local t = V.shown[1].tr; todo = function() if O.send_to(V.src, t) then gone = true end end end
    WN.touch(ST)
  elseif c == 8 then
    local wr = view == "name"; local s = wr and V.name or find; s = s:sub(1, (utf8.offset(s, -1) or 1) - 1)
    if wr then V.name = s else find = s end WN.touch(ST)
  elseif c >= 32 and c < 127 then typed(string.char(c)); WN.touch(ST)
  elseif c >> 24 == 117 then typed(utf8.char(c & 0xFFFFFF)); WN.touch(ST) end
  local now = r.time_precise()
  if now - beat > 0.25 or now < beat then beat = now; r.SetExtState("EON_Dish", "send_beat", ("%.6f"):format(now), false) end
  if take_note() then count = -1; WN.touch(ST) end
  if gone or not fresh() then gfx.quit() return end
  if view == "send" and not drag then
    local v, p = now_vol(); local k = v .. " " .. p
    if k ~= seen then seen = k; WN.touch(ST) end
  end
  if view == "name" or drag then WN.touch(ST) end
  WN.look(ST, C)
  local idle
  S, mx, my, idle = WN.begin(ST)
  local d = gfx.mouse_cap & 1 == 1
  pressed, down = d and not down, d
  click = pressed and not pop
  if view == "send" then run_drag() end
  if not idle then
    col(C.bg); gfx.rect(0, 0, ST.bw or gfx.w, ST.bh or gfx.h, 1)
    if view == "send" then draw_send() elseif view == "add" then draw_add() else draw_name() end
    if pop and pop.born then pressed = false; pop.born = nil end
    if pop then draw_pop() end
  end
  WN.finish(ST, C.bg[1] / 255, C.bg[2] / 255, C.bg[3] / 255)
  gfx.update()
  if todo then local t = todo; todo = nil; t(); WN.touch(ST) end
  r.defer(run)
end

if not take_note() then
  local tr = r.GetSelectedTrack(0, 0)
  if not tr then r.MB("Select a track first: this makes a send from it.\n\nOn a Dish strip, the + under the sends opens the same list, and the three dots open one send.", "EON Dish", 0) return end
  V = { sg = r.GetTrackGUID(tr) }; view = "add"; read_list()
end

if last_x then
  local p = WN.parse(r.GetExtState(WN.SEC, ST.key)) or { dock = 0, w = W, h = H }
  if p.dock & 1 == 0 then
    local l, t, rr, b = r.my_getViewport(0, 0, 0, 0, last_x, last_y, last_x + 1, last_y + 1, true)
    local x, y = last_x + 24, last_y - 60
    if x + p.w > rr then x = last_x - 24 - p.w end
    y = math.max(t + 30, math.min(y, b - p.h - 40))
    r.SetExtState(WN.SEC, ST.key, WN.pack(0, math.max(l, x), y, p.w, p.h, 1), false)
  end
end
r.atexit(function() r.DeleteExtState("EON_Dish", "send_beat", false) end)
run = WN.guard(ST.title, loop)
WN.open(ST)
run()
