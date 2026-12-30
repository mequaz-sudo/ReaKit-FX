-- EON Dish: the options window: put Dish on the song or take it off, the look of the strips, what each track is, the
-- headphone track, the switches. Start here: it puts all the other actions in the action list.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local _, SELF = r.get_action_context()
local here = (SELF or ""):match("^(.*[/\\])") or ""
local O = dofile(here .. "dish_ops.lua")
local M = O.M
pcall(O.register)

local L
do
  local f = io.open(here .. "eon_startup.lua", "r")
  if f then
    f:close()
    local ok, m = pcall(dofile, here .. "eon_startup.lua")
    if ok and type(m) == "table" and type(m.win) == "table" and m.win.begin then L = m end
  end
end
local WN = L and L.win

if not WN then
  WN = { open = function(st) gfx.ext_retina = 1; gfx.init(st.title, st.W, st.H) end,
    begin = function(st)
      local s = (gfx.ext_retina and gfx.ext_retina > 1) and gfx.ext_retina or 1
      if s ~= st.s then st.s = s; gfx.init("", math.floor(st.W * s + 0.5), math.floor(st.H * s + 0.5)) end
      return s, gfx.mouse_x / s, gfx.mouse_y / s
    end,
    finish = function() end, touch = function() end,
    guard = function(title, f)
      return function()
        local ok, err = xpcall(f, debug.traceback)
        if not ok then gfx.quit(); r.ShowConsoleMsg("\n[" .. title .. "] stopped on an error:\n" .. tostring(err) .. "\n") end
      end
    end }
end

local C = {
  bg = { 0x16, 0x1F, 0x28 }, raised = { 0x1C, 0x27, 0x32 }, line = { 0x28, 0x36, 0x44 }, line2 = { 0x34, 0x46, 0x5A },
  text = { 0xDB, 0xE3, 0xEA }, muted = { 0x8B, 0x95, 0xA1 }, dim = { 0x67, 0x73, 0x80 }, accent = { 0x3A, 0x86, 0xD0 },
  brand = { 0xE8, 0x53, 0x2A }, ok = { 0x58, 0xC8, 0x58 }, warn = { 0xE0, 0xA0, 0x40 }, black = { 0, 0, 0 },
  on_accent = { 0xFF, 0xFF, 0xFF }, on_brand = { 0xFF, 0xFF, 0xFF }, mark = { 0x16, 0x1F, 0x28 },
}
local VU, INK, PAPER = { 0xEE, 0xE0, 0xBC }, { 0x10, 0x15, 0x1B }, { 0xFF, 0xFF, 0xFF }
local S = 1
local function col(c, a) gfx.set(c[1] / 255, c[2] / 255, c[3] / 255, a or 1) end

local function colm(c, b, t)
  gfx.set((b[1] + (c[1] - b[1]) * t) / 255, (b[2] + (c[2] - b[2]) * t) / 255, (b[3] + (c[3] - b[3]) * t) / 255, 1)
end
local function px(v) return math.floor(v * S + 0.5) end
local function box(x, y, w, h, rad)
  x, y, w, h = px(x), px(y), px(w), px(h)
  local q = math.min(px(rad or 0), w // 2, h // 2)
  if q < 1 then gfx.rect(x, y, w, h, 1) return end
  gfx.rect(x + q, y, w - 2 * q, h, 1)
  gfx.rect(x, y + q, w, h - 2 * q, 1)
  local x2, y2 = x + w - q - 1, y + h - q - 1
  gfx.circle(x + q, y + q, q, 1, 1); gfx.circle(x2, y + q, q, 1, 1); gfx.circle(x + q, y2, q, 1, 1); gfx.circle(x2, y2, q, 1, 1)
end
local function thick() return math.max(1, math.floor(1.6 * S + 0.5)) end
local function ln(x1, y1, x2, y2)
  local a, b, c, d, n = px(x1), px(y1), px(x2), px(y2), thick()
  local steep = math.abs(d - b) >= math.abs(c - a)
  for k = 0, n - 1 do
    local o = k - (n - 1) // 2
    if steep then gfx.line(a + o, b, c + o, d, 1) else gfx.line(a, b + o, c, d + o, 1) end
  end
end
local function ring(cx, cy, rad)
  for k = 0, thick() - 1 do gfx.circle(px(cx), px(cy), math.max(1, px(rad) - k), 0, 1) end
end
local function bowl(cx, y, a, b)
  local p = {}
  for k = 0, 10 do
    local t = math.pi * k / 10
    p[#p + 1] = px(cx - a * math.cos(t)); p[#p + 1] = px(y + b * math.sin(t))
  end
  gfx.triangle(table.unpack(p))
end
local FONT = (r.GetOS() or ""):find("Win") and "Segoe UI" or "Helvetica"

local FONTS, font_s, font_n = {}, 0, 0
local function font(size, bold)
  if S ~= font_s then FONTS, font_s, font_n = {}, S, 0 end
  local k = size * 2 + (bold and 1 or 0)
  local slot = FONTS[k]
  if slot then gfx.setfont(slot) return end
  if font_n < 16 then font_n = font_n + 1; FONTS[k] = font_n end
  gfx.setfont(FONTS[k] or 16, FONT, px(size), bold and string.byte("b") or 0)
end
local function text(s, x, y) gfx.x, gfx.y = px(x), px(y); gfx.drawstr(s) end
local function text_w(s) return gfx.measurestr(s) / S end

local function fit(s, w)
  if text_w(s) <= w then return s end
  local n = #s
  while n > 1 and text_w(s:sub(1, n) .. "...") > w do n = n - 1 end
  return s:sub(1, n) .. "..."
end

local BASE_H, MIN_H, MIN_W, DEF_W = 660, 520, 880, 1100
local PAD, GAP = 22, 12
local BTN_Y, BTN_H = 66, 58
local MAIN_Y = BTN_Y + BTN_H + 16
local TOP = MAIN_Y + 26
local FOOT_H = 98
local LEFT_W = 280
local MIX_X = PAD + LEFT_W + 20
local SW, SGAP, MST_W, FOLD = 58, 4, 88, 14
local KORD = { "track", "bus", "master", "off" }
local WORD = { track = "Track", bus = "Bus", master = "Master", off = "Left alone" }
local W, H = DEF_W, BASE_H

local ST = { title = "EON Dish", key = "dish_mixer", W = DEF_W, H = BASE_H }
local function shape()
  local ww, wh = gfx.w, gfx.h
  if not ww or not wh or ww < 1 or wh < 1 then return end
  local ret = (gfx.ext_retina and gfx.ext_retina > 1) and gfx.ext_retina or 1
  local lo, hi = WN.FLOOR or 0.8, WN.CEIL or 4
  local z = math.max(lo, math.min(hi, wh / (BASE_H * ret)))
  if ww / (z * ret) < MIN_W then z = math.max(lo, math.min(z, ww / (MIN_W * ret))) end
  ST.W, ST.H = math.max(MIN_W, ww / (z * ret)), math.max(MIN_H, wh / (z * ret))
end

local function fpos(v)
  if not v or v <= 0 or not r.DB2SLIDER then return 0 end
  return math.max(0, math.min(1, r.DB2SLIDER(20 * math.log(v, 10)) / 1000))
end

local function read()
  local m = O.model()
  for _, row in ipairs(m.rows) do
    local _, p = r.GetSetMediaTrackInfo_String(row.tr, "P_ICON", "", false)
    row.icon = p ~= "" and p or nil
    row.pos = fpos(r.GetMediaTrackInfo_Value(row.tr, "D_VOL"))
  end
  m.mpos = fpos(r.GetMediaTrackInfo_Value(r.GetMasterTrack(0), "D_VOL"))
  return m
end

local ICONS, icon_n = {}, 0
local function icon_of(path)
  if not path then return nil end
  local s = ICONS[path]
  if s == nil then
    s = 0
    if icon_n < 120 then
      local p = path
      if not (p:match("^%a:[/\\]") or p:match("^[/\\]")) then p = r.GetResourcePath() .. "/Data/track_icons/" .. p end
      local got = gfx.loadimg(200 + icon_n, p)
      if got and got >= 0 then s = 200 + icon_n; icon_n = icon_n + 1 end
    end
    ICONS[path] = s
  end
  return s ~= 0 and s or nil
end

local model, model_n, model_t, model_proj = read(), r.GetProjectStateChangeCount(0), r.time_precise(), r.EnumProjects(-1)

local mx, my, down, pressed, CAP = 0, 0, false, false, 0
local click = false
local function over(x, y, w, h) return mx >= x and mx < x + w and my >= y and my < y + h end
local ZONES
local function hit(name, x, y, w, h, live)
  if live == false then return false end
  if ZONES then ZONES[name] = { x, y, w, h } end
  return click and over(x, y, w, h)
end
local scroll, drag = 0, nil
local work, last, ask = nil, nil, false
local frame, ask_frame = 0, -1
local todo

local function refresh(force)
  local n, now, proj = r.GetProjectStateChangeCount(0), r.time_precise(), r.EnumProjects(-1)
  if force or proj ~= model_proj or (n ~= model_n and (now - model_t >= 0.3 or now < model_t)) then
    if proj ~= model_proj then last, scroll = nil, 0 end
    model, model_n, model_t, model_proj = read(), n, now, proj
    WN.touch(ST)
  end
end

local function switch(name, x, y, on)
  local w, h = 34, 18
  col(on and C.accent or C.line2); box(x, y, w, h, 9)
  col(on and C.on_accent or C.text); box(on and (x + w - h + 2) or (x + 2), y + 2, h - 4, h - 4, 7)
  return hit(name, x - 4, y - 4, w + 8, h + 8)
end

local function mark(kind, cx, cy, z)
  z = z or 1
  if kind == "track" then
    box(cx - 0.8 * z, cy - 5.5 * z, 1.6 * z, 11 * z, 0); box(cx - 4 * z, cy - 2.2 * z, 8 * z, 4.4 * z, 1.2 * z)
  elseif kind == "bus" then
    box(cx - 0.8 * z, cy - 5.5 * z, 1.6 * z, 11 * z, 0)
    ln(cx - 4.5 * z, cy - 5.5 * z, cx, cy + 1.5 * z); ln(cx + 4.5 * z, cy - 5.5 * z, cx, cy + 1.5 * z)
  elseif kind == "master" then
    for k = 0, thick() - 1 do gfx.arc(px(cx), px(cy + 4 * z), math.max(2, px(5.5 * z) - k), -math.pi / 2, math.pi / 2, 1) end
    ln(cx, cy + 4 * z, cx + 3 * z, cy - 1.6 * z)
    gfx.circle(px(cx), px(cy + 4 * z), math.max(1, px(1.3 * z)), 1, 1)
  else
    ring(cx, cy, 4.6 * z); ln(cx - 3.2 * z, cy + 3.2 * z, cx + 3.2 * z, cy - 3.2 * z)
  end
end

local function dish_mark(x, y, z)
  for _, f in ipairs({ { 8, 4 }, { 15, 2 }, { 22, 6 } }) do
    box(x + (f[1] - 0.8) * z, y + f[2] * z, 1.6 * z, (13 - f[2]) * z, 0)
    box(x + (f[1] - 2.6) * z, y + (f[2] + 1.2) * z, 5.2 * z, 3.4 * z, 1 * z)
  end
  bowl(x + 15 * z, y + 13.5 * z, 14 * z, 9.5 * z)
  box(x + 10 * z, y + 23.6 * z, 10 * z, 2.2 * z, 1 * z)
end

local function phones(cx, cy, z, sign, tile)
  col(sign); gfx.circle(px(cx), px(cy + 1 * z), px(12 * z), 1, 1)
  col(tile); gfx.circle(px(cx), px(cy + 1 * z), px(9.2 * z), 1, 1); box(cx - 14 * z, cy + 2 * z, 28 * z, 14 * z, 0)
  col(sign); box(cx - 13 * z, cy, 7 * z, 12 * z, 3 * z); box(cx + 6 * z, cy, 7 * z, 12 * z, 3 * z)
end

local function strip_pic(x, y, w, h, mode, o)
  local a, bgc, z = o.a or 1, o.bg or C.raised, w / 46
  local top, bot = y, y + h
  if mode ~= "reaper" then
    colm(o.amber and C.warn or C.brand, bgc, a); box(x, y, w, 11 * z, 3 * z)
    colm(C.on_brand, bgc, 0.9 * a); gfx.circle(px(x + 6 * z), px(y + 5.5 * z), math.max(1, px(2.2 * z)), 1, 1)
    if o.big then font(9, true); text("DISH", x + 12 * z, y + (11 * z - 12) / 2) end
    top = y + 15 * z
  end
  if mode == "master" then
    local vw = (w - 2 * z) / 2
    for k = 0, 1 do
      local vx = x + k * (vw + 2 * z)
      colm(VU, bgc, a); box(vx, top, vw, 15 * z, 2 * z)
      colm(C.black, bgc, 0.7 * a); gfx.arc(px(vx + vw / 2), px(top + 13 * z), math.max(2, px(math.min(vw / 2 - 3 * z, 9 * z))), -1.1, 1.1, 1)
      colm(C.brand, bgc, a); ln(vx + vw / 2, top + 13 * z, vx + vw / 2 + 4 * z, top + 4 * z)
    end
    top = top + 19 * z
  else
    colm(C.line2, bgc, a); box(x, top, w, 2 * z, 0); box(x, top + 5 * z, w, 2 * z, 0)
    top = top + 11 * z
  end

  local function zone(fy, fh, dish, keys)
    colm(dish and C.brand or C.muted, bgc, (dish and 0.14 or 0.10) * a); box(x, fy, w, fh, 4 * z)
    local ct, fb = fy + 5 * z, fy + fh - 5 * z
    if o.big then
      font(9, true); colm(dish and C.brand or C.muted, bgc, a); text(dish and "DISH" or "REAPER", x + 5 * z, fy + 3)
      ct = fy + 18
    end
    if not dish and fh > 70 * z then
      colm(C.muted, bgc, a); ring(x + w / 2, ct + 6 * z, 5 * z); ln(x + w / 2, ct + 1 * z, x + w / 2, ct + 5 * z)
      ct = ct + 15 * z
    end
    if keys then
      local kh = o.big and 14 or 9 * z
      local kw = (w - 12 * z) / 3
      for k = 0, 2 do
        local kx = x + 4 * z + k * (kw + 2 * z)
        colm(dish and C.brand or C.muted, bgc, 0.30 * a); box(kx, fb - kh, kw, kh, 2 * z)
        if o.big then
          local s = ({ "M", "S", "FX" })[k + 1]
          font(9, true); colm(dish and C.brand or C.text, bgc, a); text(s, kx + (kw - text_w(s)) / 2, fb - kh + (kh - 12) / 2)
        end
      end
      fb = fb - kh - 5 * z
    end
    local len = fb - ct
    if len < 14 * z then return end
    colm(C.line2, bgc, a); box(x + 13 * z, ct, 2 * z, len, 0)
    colm(dish and (o.cap or C.brand) or C.muted, bgc, a); box(x + 3 * z, ct + (1 - (o.pos or 0.6)) * (len - 9 * z), 22 * z, 9 * z, 2.5 * z)
    for k = 1, dish and 2 or 1 do
      local bx = x + w - (dish and (k == 1 and 15 or 8) or 11) * z
      colm(C.bg, bgc, a); box(bx, ct, 4 * z, len, 0)
      if o.lit then
        local lv = dish and (k == 1 and 0.62 or 0.55) or 0.5
        colm(C.ok, bgc, a); box(bx, ct + len * (1 - lv), 4 * z, len * lv, 0)
      end
    end
  end
  if mode == "dish" then zone(top, bot - top, true, true)
  elseif mode == "both" then
    local zh = bot - top - 4 * z
    zone(top, zh * 0.44, true, false); zone(top + zh * 0.44 + 4 * z, zh * 0.56, false, true)
  else zone(top, bot - top, false, true) end
end

local function plate(x, y, w, h, c, name, size, rad)
  col(c or C.line2); box(x, y, w, h, rad); gfx.rect(px(x), px(y), px(w), px(h / 2), 1)
  if c then col((c[1] * 0.299 + c[2] * 0.587 + c[3] * 0.114) > 150 and INK or PAPER) else col(C.text) end
  font(size, true)
  local s = fit(name, w - 6)
  text(s, x + (w - text_w(s)) / 2, y + (h - size - 3) / 2)
end

local function glyph(kind, x, y, hot)
  local tile = hot and C.on_brand or kind == "phones" and C.warn or C.brand
  local sign = hot and C.brand or C.mark
  col(tile); box(x, y, 40, 40, 9)
  local cx, cy = x + 20, y + 20
  col(sign)
  if kind == "update" then
    gfx.circle(px(cx), px(cy), px(12), 1, 1); col(tile); gfx.circle(px(cx), px(cy), px(8.8), 1, 1)
    box(cx, cy - 16, 16, 13, 0)
    col(sign); gfx.triangle(px(cx), px(cy - 17), px(cx), px(cy - 5), px(cx + 8), px(cy - 11))
    box(cx - 0.8, cy - 6, 1.6, 12, 0); box(cx - 4, cy - 2.2, 8, 4.4, 1.2)
  elseif kind == "off" then
    bowl(cx, cy + 3, 13, 9)
    box(cx - 1.3, cy - 9, 2.6, 9, 0)
    gfx.triangle(px(cx - 6), px(cy - 8), px(cx + 6), px(cy - 8), px(cx), px(cy - 15))
  elseif kind == "cold" then
    for k = 0, 5 do
      local a = k * math.pi / 3
      local s, c = math.sin(a), -math.cos(a)
      ln(cx, cy, cx + s * 13, cy + c * 13)
      for _, d in ipairs({ -0.75, 0.75 }) do ln(cx + s * 7.5, cy + c * 7.5, cx + s * 7.5 + math.sin(a + d) * 4.5, cy + c * 7.5 - math.cos(a + d) * 4.5) end
    end
  else
    phones(cx, cy, 1, sign, tile)
  end
end

local function button(name, x, w, kind, label, sub, mode)
  local y, hv = BTN_Y, mode ~= "off" and not work and not ask and over(x, BTN_Y, w, BTN_H)
  if mode == "hot" then col(C.brand) elseif hv then col(C.line) else col(C.raised) end
  box(x, y, w, BTN_H, 8)
  if mode == "hot" and hv then colm(C.on_brand, C.brand, 0.10); box(x, y, w, BTN_H, 8) end
  glyph(kind, x + 10, y + 9, mode == "hot")
  font(15, true); col(mode == "hot" and C.on_brand or mode == "off" and C.dim or C.text); text(label, x + 62, y + 9)
  font(12, false); col(mode == "hot" and C.on_brand or mode == "off" and C.dim or C.muted); text(fit(sub, w - 72), x + 62, y + 32)
  return hit(name, x, y, w, BTN_H, mode ~= "off")
end

local function chip(name, right, lit, words, act)
  font(12, false)
  local tw = text_w(words)
  font(12, true)
  local aw = act and text_w(act) or 0
  local w = 12 + 8 + 8 + tw + (act and (10 + aw) or 0) + 14
  local x, y = right - w, 15
  col(C.raised); box(x, y, w, 26, 13)
  col(lit and C.ok or C.dim); gfx.circle(px(x + 16), px(y + 13), px(3.5), 1, 1)
  font(12, false); col(C.text); text(words, x + 28, y + 5)
  local go = false
  if act then
    local ax = x + 28 + tw + 10
    font(12, true); col(C.accent); text(act, ax, y + 5)
    go = hit(name, ax - 5, y, aw + 12, 26)
  end
  return x, go
end

local function card(name, x, y, w, h, on, hv, mode, title, l1, l2, warn, plate_of)
  if on then col(C.brand); box(x - 2, y - 2, w + 4, h + 4, 11) end
  local bgc = (on or hv) and C.line or C.raised
  col(bgc); box(x, y, w, h, 9)
  local pw, ph = 82, h - 72
  local qx = x + (w - pw) / 2
  col(C.bg); box(qx - 5, y + 8, pw + 10, ph + 4, 6)
  strip_pic(qx, y + 13, pw, ph - 26, mode, { bg = C.bg, big = true, lit = true, cap = plate_of and plate_of.col or C.brand, pos = 0.56 })
  plate(qx - 5, y + 8 + ph + 4 - 18, pw + 10, 18, plate_of and plate_of.col or C.line2, plate_of and plate_of.name or "Track", 9, 6)
  font(11, true); col(C.text); text(title, x + (w - text_w(title)) / 2, y + h - 52)
  font(10, false); col(C.muted); text(l1, x + (w - text_w(l1)) / 2, y + h - 34)
  col(warn and C.warn or C.muted); text(l2, x + (w - text_w(l2)) / 2, y + h - 20)
  if on then
    col(C.brand); gfx.circle(px(x + w - 5), px(y + 5), px(10), 1, 1)
    col(C.on_brand); ln(x + w - 10, y + 5, x + w - 6.5, y + 8.5); ln(x + w - 6.5, y + 8.5, x + w - 0.5, y + 1.5)
  end
  return hit(name, x, y, w, h)
end

local function strip(x, y, h, row, look, hv, can)
  local sbg = hv and C.line or C.raised
  col(sbg); box(x, y, SW, h, 7)
  local num = tostring(row.i)
  font(10, false); col(C.dim); text(num, x + (SW - text_w(num)) / 2, y + 3)
  if row.wait then col(C.brand); gfx.circle(px(x + 9), px(y + 10), px(3), 1, 1) end
  if #row.notes > 0 then col(C.warn); gfx.circle(px(x + SW - 9), px(y + 10), px(3), 1, 1) end

  local tx, ty = x + (SW - 24) / 2, y + 19
  colm(row.col or C.line2, sbg, row.col and 0.45 or 1); box(tx, ty, 24, 24, 6)
  local pic = icon_of(row.icon)
  local iw, ih = 0, 0
  if pic then iw, ih = gfx.getimgdim(pic) end
  if pic and iw > 0 and ih > 0 then
    local k = math.min(20 / iw, 20 / ih)
    gfx.a, gfx.mode = 1, 0
    gfx.blit(pic, 1, 0, 0, 0, iw, ih, px(tx + 12 - iw * k / 2), px(ty + 12 - ih * k / 2), px(iw * k), px(ih * k))
  else
    local ch = (row.name:match("^[\1-\127\194-\244][\128-\191]*") or "?"):upper()
    font(12, true); col(C.text); text(ch, tx + (24 - text_w(ch)) / 2, ty + 4)
  end

  local gx, gy = x + 4, y + 48
  if row.hp then
    phones(x + SW / 2, gy + 20, 1, C.warn, sbg)
  else
    col(C.bg); box(gx, gy, 50, 48, 6)
    for k, kind in ipairs(KORD) do
      local bx, by = gx + 2 + ((k - 1) % 2) * 24, gy + 2 + ((k - 1) // 2) * 23
      local lit = row.want == kind
      local hw = hv and can and over(bx, by, 22, 21)
      if lit then col(row.wait and C.brand or C.line2); box(bx, by, 22, 21, 4)
      elseif hw then col(C.line); box(bx, by, 22, 21, 4) end
      col(lit and (row.wait and C.on_brand or C.text) or hw and C.text or C.dim)
      mark(kind, bx + 11, by + 10.5)
      if hit("r" .. row.i .. "." .. kind, bx, by, 22, 21, can) and not lit then todo = { "choose", row.tr, kind ~= row.guess and kind or nil } end
    end
  end
  local wd = row.hp and "Phones" or WORD[row.want] or ""
  font(10, true); col(row.hp and C.warn or row.wait and C.brand or row.want == "off" and C.muted or C.text)
  text(wd, x + (SW - text_w(wd)) / 2, y + 100)
  local mode = row.hp and look or row.want == "off" and "reaper" or row.want == "master" and "master" or look
  strip_pic(x + 6, y + 118, 46, h - 118 - 28, mode,
    { bg = sbg, a = mode == "reaper" and 0.6 or 1, cap = row.hp and C.warn or row.col or C.brand, pos = row.pos, amber = row.hp })
  plate(x, y + h - 22, SW, 22, row.col, row.name, 10, 7)
end

local function about(row)
  local who = string.format("%d \"%s\"", row.i, row.name)
  local a
  if row.hp then a = who .. " is the headphone track: not part of the mix."
  else
    local kw = ({ track = "a Track", bus = "a Bus", master = "the Master", off = "left alone" })[row.want] or "?"
    a = who .. " is " .. kw .. ((row.reason or "") ~= "" and (": " .. row.reason) or "") .. "."
  end
  local b = ""
  if #row.notes == 1 then b = row.name .. " " .. row.notes[1]
  elseif #row.notes > 1 then b = row.name .. " " .. row.notes[1] .. " (and " .. (#row.notes - 1) .. " more: the report in REAPER's console has them all)" end
  return a, b
end

local function draw()
  local m = model
  local LW = W - 2 * PAD
  local bot = H - FOOT_H
  local sy, sh = TOP + FOLD, bot - TOP - FOLD - 12
  local mst_x = W - PAD - MST_W
  local clip = mst_x - 8
  local view = clip - MIX_X
  if ZONES then ZONES = {} end
  click = pressed and not work and not ask
  local free = not work and not ask
  col(C.bg); gfx.rect(0, 0, px(W) + 2, px(H) + 2, 1)
  local helper = M.link_running()
  local sw_on, theme = M.sw("strip"), M.theme_has()

  local PH = 140
  local gk = m.gk or 0
  local cw, chh = (LEFT_W - 12) / 2, bot - TOP - 10 - PH - (gk > 0 and 40 or 0)
  local hv_own, hv_dish = free and over(PAD, TOP, cw, chh), free and over(PAD + cw + 12, TOP, cw, chh)
  local hv_gk = false
  local look = hv_own and "both" or (hv_dish and theme) and "dish" or (sw_on and theme) and "dish" or "both"

  local n = #m.rows
  local content = n * (SW + SGAP) - SGAP
  local inmix = free and over(MIX_X, TOP, view, bot - TOP)
  if gfx.mouse_wheel ~= 0 then
    if inmix then scroll = scroll - gfx.mouse_wheel / 120 * (SW + SGAP) end
    gfx.mouse_wheel = 0
  end
  local most = math.max(0, content - view)
  if drag then
    if down then scroll = (mx - drag) / math.max(1, view) * content else drag = nil end
  end
  scroll = math.max(0, math.min(scroll, most))
  local hover, hover_master
  for i = 1, n do
    local row = m.rows[i]
    local x = MIX_X + (i - 1) * (SW + SGAP) - scroll
    if x + SW > MIX_X and x < clip then
      local hv = inmix and mx >= x and mx < x + SW and my >= sy
      if hv then hover = row end
      strip(x, sy, sh, row, look, hv, x >= MIX_X and x + SW <= clip)
    end

    local nx = m.rows[i + 1]
    if nx and nx.depth > row.depth then
      local j = i + 1
      while m.rows[j + 1] and m.rows[j + 1].depth > row.depth do j = j + 1 end
      local bw = (j - i + 1) * (SW + SGAP) - SGAP
      if x + bw > MIX_X and x < clip then
        local c = row.col or C.line2
        if row.depth == 0 then
          colm(c, C.bg, 0.28); box(x, TOP, bw, FOLD - 2, 3)
          col(c); box(x, TOP, bw, 2, 0)
          font(9, true); colm(c, C.text, 0.45); text(fit(row.name .. " folder", bw - 12), x + 6, TOP + 1)
        else
          col(c); box(x, TOP + FOLD - 4, bw, 2, 0)
        end
      end
    end
  end
  if most > 0 then
    local bw = math.max(30, view * view / content)
    local bx = MIX_X + (view - bw) * scroll / most
    col(C.raised); box(MIX_X, bot - 7, view, 5, 2)
    col(C.line2); box(bx, bot - 7, bw, 5, 2)
    if free and pressed and over(MIX_X, bot - 12, view, 14) then drag = mx - scroll / content * view end
  end
  col(C.bg); gfx.rect(0, px(MAIN_Y), px(MIX_X), px(H - MAIN_Y) + 2, 1); gfx.rect(px(clip), px(MAIN_Y), px(W - clip) + 2, px(bot - MAIN_Y), 1)

  do
    local x, hv = mst_x, free and over(mst_x, sy, MST_W, sh)
    local sbg = hv and C.line or C.raised
    hover_master = hv
    col(sbg); box(x, sy, MST_W, sh, 7)
    col(C.line2); box(x + (MST_W - 24) / 2, sy + 19, 24, 24, 6)
    col(C.brand); mark("master", x + MST_W / 2, sy + 30)
    col(C.bg); box(x + 8, sy + 48, MST_W - 16, 48, 6)
    font(10, false); col(C.muted)
    local a, b = m.master and "REAPER's own" or "Master,", m.master and "master" or "always"
    text(a, x + (MST_W - text_w(a)) / 2, sy + 58); text(b, x + (MST_W - text_w(b)) / 2, sy + 72)
    font(10, true); col(C.text); text("Master", x + (MST_W - text_w("Master")) / 2, sy + 100)
    strip_pic(x + 8, sy + 118, MST_W - 16, sh - 118 - 28, "master", { bg = sbg, pos = m.mpos })
    plate(x, sy + sh - 22, MST_W, 22, nil, "MASTER", 10, 7)
  end

  font(22, true); col(C.brand); text("EON", PAD, 18)
  local ew = text_w("EON")
  col(C.line2); box(PAD + ew + 10, 20, 1, 24, 0)
  col(C.brand); dish_mark(PAD + ew + 22, 18, 1)
  font(22, false); col(C.muted); text("DISH", PAD + ew + 60, 18)
  local cx, go = chip("helper", W - PAD, helper, helper and "Helper running" or "Helper stopped", helper and "Stop" or "Start")
  if go then todo = { "helper", not helper } end
  local auto = M.auto_is()
  cx, go = chip("auto", cx - 8, auto, auto and "It starts with REAPER" or "It starts by hand", auto and "Turn off" or "Turn on")
  if go then todo = { "auto", not auto } end
  chip("song", cx - 8, m.has, m.has and "Dish is on this song" or "Dish is not on this song")
  col(C.line); box(PAD, 54, LW, 1, 0)

  local bw = (LW - 3 * GAP) / 4
  local one = not m.has and "Put on" or "Update"
  local sub = not m.has and "Dish on the tracks below" or m.waiting == 0 and "nothing is waiting"
    or m.waiting == 1 and "1 change waiting" or (m.waiting .. " changes waiting")
  if m.err then sub = "see the line over the strips" end
  if button("update", PAD, bw, "update", one, sub, m.err and "off" or (not m.has or m.waiting > 0) and "hot" or "on") then
    if O.first_time() then ask, ask_frame = true, frame else todo = { "update" } end
  end
  if button("take_off", PAD + bw + GAP, bw, "off", "Take off", "the song as it was", m.has and "on" or "off") then todo = { "take_off" } end
  if button("phones", PAD + 2 * (bw + GAP), bw, "phones", "Headphone track", not m.has and "put Dish on first" or m.hp and "remove it" or "make one", m.has and "on" or "off") then
    todo = { "phones", not m.hp }
  end

  if button("cold", PAD + 3 * (bw + GAP), bw, "cold", m.cold and "Turn it back on" or "Turn cold", m.cold == nil and "put Dish on first" or m.cold and "all as it was set" or "everything Dish does, off",
      m.cold == nil and "off" or m.cold and "hot" or "on") then
    todo = { "cold", not m.cold }
  end

  font(14, true); col(C.text); text("Pick the strip", PAD, MAIN_Y)
  font(12, false); col(C.muted); text("click a picture", PAD + 104, MAIN_Y + 2)
  local first
  for _, row in ipairs(m.rows) do
    if not row.hp and row.want == "track" then first = row; break end
    if not row.hp and row.want == "bus" and not first then first = row end
  end
  local go_own = card("strip_own", PAD, TOP, cw, chh, not sw_on, hv_own, "both", "REAPER's fader stays", "two faders a track", "works in any theme", false, first)
  local go_dish = card("strip_dish", PAD + cw + 12, TOP, cw, chh, sw_on, hv_dish, "dish", "All Dish",
    theme and "one fader a track" or "needs the theme", theme and "REAPER's own is hidden" or "Dish 7", not theme, first)
  if (go_own and sw_on) or (go_dish and not sw_on) then todo = { "switch", "strip" } end
  if ZONES then ZONES.sw_strip = ZONES[sw_on and "strip_own" or "strip_dish"] end
  do
    local y = TOP + chh + 10
    col(C.raised); box(PAD, y, LEFT_W, PH, 8)
    font(13, true); col(C.text); text("Blank tracks get Dish", PAD + 14, y + 10)
    if switch("sw_blank", PAD + LEFT_W - 48, y + 9, M.sw("blank")) then todo = { "switch", "blank" } end
    font(13, true); col(sw_on and C.text or C.muted); text("Record row at the bottom", PAD + 14, y + 36)
    if switch("sw_row", PAD + LEFT_W - 48, y + 35, M.sw("row")) then todo = { "switch", "row" } end
    font(13, true); col(C.text); text("Start with the color on", PAD + 14, y + 62)
    if switch("sw_color", PAD + LEFT_W - 48, y + 61, M.sw("color")) then todo = { "switch", "color" } end
    font(13, true); col(C.text); text("New tracks get Dish", PAD + 14, y + 88)
    if switch("sw_new", PAD + LEFT_W - 48, y + 87, M.sw("new")) then todo = { "switch", "new" } end

    local function sizes(what, word, yy, list)
      font(13, true); col(C.text); text(word, PAD + 14, yy + 2)
      local at, x1 = O.size(what), PAD + 72
      local sw = (PAD + LEFT_W - 10 - x1 - (#list - 1) * 4) / #list
      for i, v in ipairs(list) do
        local xx = x1 + (i - 1) * (sw + 4)
        col(at == v and C.accent or (free and over(xx, yy, sw, 21)) and C.line2 or C.line); box(xx, yy, sw, 21, 5)
        font(10, true); col(at == v and C.on_accent or C.muted); text(O.SIZES[v], xx + (sw - text_w(O.SIZES[v])) / 2, yy + 4)
        if hit("size_" .. what .. v, xx, yy, sw, 21) then todo = { "size", what, v } end
      end
    end
    sizes("sends", "Sends", y + 111, { 0, 1, 3 })
    if gk > 0 then
      local by, hv = y + PH + 8, free and over(PAD, y + PH + 8, LEFT_W, 32)
      col(hv and C.line2 or C.line); box(PAD, by, LEFT_W, 32, 8)
      font(13, true); col(C.text)
      local s = gk == 1 and "Make the GainKit here Dish" or string.format("Make the %d GainKits here Dish", gk)
      text(s, PAD + (LEFT_W - text_w(s)) / 2, by + 7)
      if hit("gainkit", PAD, by, LEFT_W, 32, free) then todo = { "gainkit" } end
      hv_gk = hv
    end
  end

  font(14, true); col(C.text); text("Tracks", MIX_X, MAIN_Y)
  local tw = text_w("Tracks")
  local room = W - PAD - MIX_X - tw - 14
  font(12, false)
  if m.err then col(C.warn); text(fit(m.err, room), MIX_X + tw + 14, MAIN_Y + 2)
  else
    local s = m.waiting > 0 and ((m.waiting == 1 and "1 changed" or (m.waiting .. " changed")) .. ", press Update") or ""
    font(12, true)
    local w = text_w(s)
    if m.waiting > 0 then
      col(C.brand); gfx.circle(px(W - PAD - w - 9), px(MAIN_Y + 10), px(3), 1, 1); text(s, W - PAD - w, MAIN_Y + 2)
      room = room - w - 26
    end
    font(12, false); col(C.muted); text(fit("click a mark to change what a track is", room), MIX_X + tw + 14, MAIN_Y + 2)
  end

  local fy = bot + 8
  col(C.raised); box(PAD, fy, LW, 52, 8)
  local l1, l2, l2warn
  if work and work.live and work.i > 0 then
    font(13, false); col(C.text)
    text(fit(string.format("%s: track %d of %d, %s", work.verb, work.i, math.max(1, work.n), work.name), LW - 28), PAD + 14, fy + 8)
    col(C.bg); box(PAD + 14, fy + 35, LW - 28, 6, 2)
    col(C.brand); box(PAD + 14, fy + 35, math.max(6, (LW - 28) * work.i / math.max(1, work.n)), 6, 2)
  elseif work then
    l1 = string.format(work.n == 1 and "%s: %d track." or "%s: %d tracks.", work.verb, work.n)
    l2 = "REAPER waits until it is done. It is one undo step."
  elseif hover then
    l1, l2 = about(hover); l2warn = true
  elseif hover_master then
    l1 = m.master and ("REAPER's own master: the console ends at " .. m.master_name .. ".") or "REAPER's master is the Master, always."
    l2 = m.master and "Pick another mark on that track, and the Master comes back here." or "Or click the needle mark on a track: the console then ends there."
  elseif free and over(PAD + 3 * (bw + GAP), BTN_Y, bw, BTN_H) and m.cold ~= nil then
    l1 = m.cold and "Everything of Dish is off: the song plays as it would without it." or "One switch for the whole console: the color, the blending, GLUE and the leak go off on every track."
    l2 = m.cold and "One press brings it all back as it was set." or "Nothing you set is touched: one more press brings it all back. Dish's faders and meters keep working."
  elseif hv_gk then
    l1 = "Each GainKit that stands first on its track becomes Dish, with all that is set on it."
    l2 = m.has and "One undo step. A GainKit further down the track stays where it is." or "Dish goes on the song at the same time. One undo step."
  elseif hv_own then
    l1 = "REAPER's fader stays: Dish's fader sits above REAPER's own fader. It works in any theme."
    l2 = sw_on and "Click to pick it. It changes every Dish track at once, as one undo step." or "This is what the song has now."
  elseif hv_dish then
    l1 = "All Dish: Dish's fader takes the place of REAPER's fader, pan and buttons on every Dish track."
    l2 = not theme and "The theme Dish 7 is not in use: until you pick it in Options > Themes, REAPER's fader stays."
      or sw_on and "This is what the song has now." or "Click to pick it. It changes every Dish track at once, as one undo step."
    l2warn = not theme
  else
    l1 = last or (m.has and "Dish is on this song. Click a mark on a strip, then press Update."
      or "Press Put on. The song sounds the same until you turn Dish on.")
    l2 = m.has and "A dot at the top right of a strip: rest the mouse there to read what to know about that track."
      or "Every WARM starts off, and so does CONSOLE on the master."
  end
  if l1 then

    local right = PAD + LW - 12
    if not work then
      local cnt = { track = 0, bus = 0, master = 0, off = 0 }
      for _, row in ipairs(m.rows) do if not row.hp and cnt[row.want] then cnt[row.want] = cnt[row.want] + 1 end end
      font(12, false)
      for _, e in ipairs({ { "off", cnt.off .. " left alone", cnt.off > 0 }, { "master", "the master", true },
                           { "bus", cnt.bus .. (cnt.bus == 1 and " bus" or " buses"), cnt.bus > 0 },
                           { "track", cnt.track .. (cnt.track == 1 and " track" or " tracks"), cnt.track > 0 } }) do
        if e[3] then
          local w = 10 + 14 + 6 + text_w(e[2]) + 10
          right = right - w
          col(C.bg); box(right, fy + 12, w, 28, 7)
          col(e[1] == "off" and C.muted or C.brand); mark(e[1], right + 17, fy + 26)
          col(C.text); text(e[2], right + 30, fy + 18)
          right = right - 6
        end
      end
    end
    local tw2 = right - PAD - 20
    font(13, false); col(C.text); text(fit(l1, tw2), PAD + 14, fy + 8)
    font(12, false); col((l2warn and l2 ~= "") and C.warn or C.muted); text(fit(l2 or "", tw2), PAD + 14, fy + 29)
  end
  font(11, false); col(C.dim)
  text(fit("Every button and switch here is also an action in REAPER's action list: search it for \"EON Dish\".", LW), PAD, fy + 64)

  if ask then
    col(C.black, 0.55); gfx.rect(0, 0, px(W) + 2, px(H) + 2, 1)
    local w, h = 500, 292
    local x, y = (W - w) / 2, math.max(20, (H - h) / 2 - 20)
    col(C.line2); box(x - 1, y - 1, w + 2, h + 2, 11)
    col(C.raised); box(x, y, w, h, 10)
    font(16, true); col(C.text); text("Put Dish on this song?", x + 22, y + 18)
    font(12, false); col(C.muted)
    text("Best tried on a copy of your song first. It is one undo step.", x + 22, y + 48)
    local name = O.song_name():match("([^/\\]+)$") or O.song_name()
    text(fit("Song in front: " .. name, w - 44), x + 22, y + 66)
    local shown = {}
    for _, row in ipairs(m.rows) do if not row.hp and #shown < 5 then shown[#shown + 1] = row end end
    if #shown > 0 then
      local gw = #shown * 30 - 4
      local after = (sw_on and theme) and "dish" or "both"
      for g = 0, 1 do
        local gx = x + 22 + g * (gw + 16 + 58)
        col(C.bg); box(gx, y + 94, gw + 16, 100, 8)
        for k, row in ipairs(shown) do
          local mode = g == 0 and "reaper" or row.want == "off" and "reaper" or row.want == "master" and "master" or after
          strip_pic(gx + 8 + (k - 1) * 30, y + 102, 26, 84, mode, { bg = C.bg, a = (g == 1 and mode == "reaper") and 0.55 or 1, cap = row.col or C.brand, pos = row.pos })
        end
        font(11, false); col(C.muted)
        local s = g == 0 and "now" or "with Dish"
        text(s, gx + (gw + 16 - text_w(s)) / 2, y + 198)
      end
      local ax = x + 22 + gw + 16 + 14
      col(C.brand); box(ax, y + 142, 22, 3, 0); gfx.triangle(px(ax + 20), px(y + 135), px(ax + 20), px(y + 152), px(ax + 31), px(y + 143.5))
    end
    local by = y + h - 50
    local a = pressed and frame ~= ask_frame and over(x + 22, by, 130, 32)
    local b = pressed and frame ~= ask_frame and over(x + 164, by, 110, 32)
    if ZONES then ZONES.ask_yes, ZONES.ask_no = { x + 22, by, 130, 32 }, { x + 164, by, 110, 32 } end
    col(C.brand); box(x + 22, by, 130, 32, 7)
    font(13, true); col(C.on_brand); text("Put it on", x + 22 + (130 - text_w("Put it on")) / 2, by + 7)
    col(C.line2); box(x + 164, by, 110, 32, 7)
    col(C.text); text("Not now", x + 164 + (110 - text_w("Not now")) / 2, by + 7)
    if a then ask = false; todo = { "update" } elseif b then ask = false end
  end
end

local function own_window(title)
  if not (r.JS_Window_ListFind and r.JS_Window_HandleFromAddress and r.JS_Window_AddressFromHandle and r.JS_Window_GetParent) then return nil end
  local main = r.JS_Window_AddressFromHandle(r.GetMainHwnd())
  local _, list = r.JS_Window_ListFind(title, true)
  for a in tostring(list or ""):gmatch("[^,]+") do
    local h = r.JS_Window_HandleFromAddress(tonumber(a) or 0)
    if h then
      local up = r.JS_Window_GetParent(h)
      if up and r.JS_Window_AddressFromHandle(up) == main then return h end
      up = r.JS_Window_GetRelated and r.JS_Window_GetRelated(h, "OWNER")
      if up and r.JS_Window_AddressFromHandle(up) == main then return h end
    end
  end
  return nil
end

local function bgc() return C.bg[1] / 255, C.bg[2] / 255, C.bg[3] / 255 end

local function paint()
  WN.touch(ST)
  if L then shape() end
  local idle
  S, mx, my, idle = WN.begin(ST)
  W, H = ST.W, ST.H
  pressed = false
  if not idle then draw() end
  WN.finish(ST, bgc())
  gfx.update()
end

local function run_update()
  local hw = r.JS_Window_Update and r.JS_Window_InvalidateRect and own_window(ST.title) or nil
  work.live = hw
  local res = O.update({ progress = function(i, n, name)
    local row = model.rows[i]
    work.i, work.n, work.name = i, n, row and row.name or name
    if hw then paint(); r.JS_Window_InvalidateRect(hw, 0, 0, gfx.w, gfx.h, false); r.JS_Window_Update(hw) end
  end })
  work = nil
  last = res and res.short or "Nothing was changed."
  refresh(true)
end

local function act(t)
  local what = t[1]
  local res
  if what == "choose" then
    if r.ValidatePtr2(0, t[2], "MediaTrack*") then O.choose(t[2], t[3]) end
  elseif what == "switch" then O.switch(t[2])
  elseif what == "helper" then O.helper(t[2])
  elseif what == "size" then O.size(t[2], t[3])
  elseif what == "cold" then res = O.set_cold(t[2]); last = res and res.short or "Nothing was changed."
  elseif what == "auto" then
    last = O.auto(t[2]) and "The helper starts with REAPER from now on." or "The helper no longer starts with REAPER: start it here, or with its action."
  elseif what == "update" then

    work = { i = 0, n = math.max(1, #model.rows), name = "", verb = model.has and "Updating" or "Putting Dish on", wait = 2 }
    WN.touch(ST)
    return
  elseif what == "take_off" then
    res = O.take_off(); last = res and res.short or "Nothing was changed."
  elseif what == "gainkit" then
    res = O.gainkit(); last = res and res.short or "Nothing was changed."
  elseif what == "phones" then
    res = O.headphones(t[2]); last = res and res.short or "Nothing was changed."
  end
  refresh(true)
end

local run
local function loop()
  local c = gfx.getchar()
  if c < 0 or c == 27 then return end
  if c > 0 then WN.touch(ST) end
  refresh(false)
  if WN.look then WN.look(ST, C) end
  if L then shape() end
  local idle
  S, mx, my, idle = WN.begin(ST)
  W, H = ST.W, ST.H
  CAP = gfx.mouse_cap
  frame = frame + 1
  local d = (CAP & 1) == 1
  pressed, down = d and not down, d
  if not idle then draw() end
  WN.finish(ST, bgc())
  gfx.update()
  if todo then local t = todo; todo = nil; act(t)
  elseif work then
    WN.touch(ST)
    work.wait = work.wait - 1
    if work.wait < 0 then run_update() end
  end
  r.defer(run)
end
run = WN.guard(ST.title, loop)

WN.open(ST)
run()
