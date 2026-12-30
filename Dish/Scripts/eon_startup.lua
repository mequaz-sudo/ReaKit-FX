-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local EON_STARTUP_VERSION = 2

local r = reaper
local SEC = "EON_Startup"
local SEP = package.config:sub(1, 1)
local SELF = (debug.getinfo(1, "S").source or ""):match("^@?(.*)$") or ""
local M = { VERSION = EON_STARTUP_VERSION }

function eon_write_startup(path, content)
  local tmp, prev = path .. ".eon-tmp", path .. ".eon-prev"

  if not eon_recover_startup(path) then return false end

  local ro = io.open(path, "r")
  if ro then ro:close(); local ap = io.open(path, "a"); if not ap then return false end; ap:close() end
  local f = io.open(tmp, "w")
  if not f then return false end
  local wok = f:write(content)
  local cok = f:close()
  if not wok or not cok then os.remove(tmp) return false end

  os.remove(prev)
  local had_old = os.rename(path, prev)
  if os.rename(tmp, path) then
    os.remove(prev)
    return true
  end
  if had_old then os.rename(prev, path) end
  os.remove(tmp)
  return false
end

function eon_recover_startup(path)
  local f, _, ocode = io.open(path, "r")
  if f then f:close() return true end

  if ocode ~= 2 then return false end

  local ok, _, code = os.rename(path .. ".eon-prev", path)
  return (ok or code == 2) and true or false
end

function eon_strip_startup_block(text, name)
  local B, E, OLD = "-- EON:" .. name .. " BEGIN", "-- EON:" .. name .. " END", "-- EON:" .. name
  local out, pend, skip, hit = {}, nil, false, false
  local nl = text:sub(-1) == "\n"
  for l in (nl and text or text .. "\n"):gmatch("([^\n]*)\n") do
    local k = l:gsub("\r$", "")
    if skip then
      skip, hit = false, true
    elseif pend then
      if k == E then
        if out[#out] and out[#out]:gsub("\r$", "") == "" then out[#out] = nil end
        pend, hit = nil, true
      elseif k == B then
        for _, x in ipairs(pend) do out[#out + 1] = x end
        pend = { l }
      else
        pend[#pend + 1] = l
      end
    elseif k == B then
      pend = { l }
    elseif k == OLD then
      skip = true
    else
      out[#out + 1] = l
    end
  end
  if pend then for _, x in ipairs(pend) do out[#out + 1] = x end end
  local s = table.concat(out, "\n")
  if nl and #out > 0 then s = s .. "\n" end
  return s, hit
end

function eon_startup_selfclean_src(name, section, key)
  return
    "  local p=reaper.GetResourcePath()..\"/Scripts/__startup.lua\"\n" ..

    "  do local pb=io.open(p..'.eon-prev','r'); if pb then pb:close(); local pf=io.open(p,'r'); if pf then pf:close() else os.rename(p..'.eon-prev',p) end end end\n" ..
    "  local f=io.open(p,'r'); local c=f and f:read('*a'); if f then f:close() end\n" ..
    "  local w=c and io.open(p,'a'); if w then w:close()\n" ..

    "    local N='-- EON:'..'" .. name .. "'; local B,E,o,q=N..' BEGIN',N..' END',{}\n" ..
    "    local nl=c:sub(-1)=='\\n'\n" ..
    "    for l in (nl and c or c..'\\n'):gmatch('([^\\n]*)\\n') do local k=l:gsub('\\r$','')\n" ..
    "      if q then\n" ..
    "        if k==E then if o[#o] and o[#o]:gsub('\\r$','')=='' then o[#o]=nil end q=nil\n" ..
    "        elseif k==B then for _,x in ipairs(q) do o[#o+1]=x end q={l}\n" ..
    "        else q[#q+1]=l end\n" ..
    "      elseif k==B then q={l} else o[#o+1]=l end\n" ..
    "    end\n" ..
    "    if q then for _,x in ipairs(q) do o[#o+1]=x end end\n" ..
    "    c=table.concat(o,'\\n')..((nl and #o>0) and '\\n' or '')\n" ..
    "    local t,b=p..'.eon-tmp',p..'.eon-prev'; local fw=io.open(t,'w'); local ok=false\n" ..
    "    if fw then ok=fw:write(c) and true or false; if not fw:close() then ok=false end end\n" ..
    "    if ok then os.remove(b); local h=os.rename(p,b); if os.rename(t,p) then os.remove(b) elseif h then os.rename(b,p) end end\n" ..
    "    os.remove(t) end\n" ..

    "  do local pf=io.open(p,'r'); if pf then pf:close(); reaper.SetExtState('" .. section .. "','" .. key .. "','',true) end end\n"
end

local LEGACY = {
  ["swing.bridge"]       = { eon = "Swing Kit Bridge" },
  ["swing.strip_sync"]   = { eon = "EON_Swing_Strip_Sync" },
  ["swing.fxpicker"]     = { eon = "EON_FXPicker_Bridge" },
  ["swing.update_check"] = { eon = "EON_UpdateCheck" },
  ["steppa.helper"]      = { eon = "EON Steppa Helper" },
  ["floatter"]           = { eon = "EON_Floatter" },
  ["gainkit_plus"]       = { open = "-- >>> GainKit Plus: start with REAPER", close = "-- <<< GainKit Plus <<<" },
  ["gumbo.helper"]       = { open = "-- >>> Gumbo helper: start with REAPER", close = "-- <<< Gumbo helper <<<" },
}

local function fwd(p) return (tostring(p or ""):gsub("\\", "/")) end
local function res() return (fwd(r.GetResourcePath()):gsub("/+$", "")) end
local function to_rel(path)
  local p, R = fwd(path), res() .. "/"
  if #p > #R and p:sub(1, #R):lower() == R:lower() then return "~/" .. p:sub(#R + 1) end
  return tostring(path)
end
local function to_abs(rel)
  local p = rel:sub(1, 2) == "~/" and (res() .. "/" .. rel:sub(3)) or rel
  return (p:gsub("[/\\]+", SEP))
end
local function exists(p) local f = io.open(p, "r"); if f then f:close() return true end return false end
local function startup_path() return r.GetResourcePath() .. "/Scripts/__startup.lua" end

local function read_startup()
  local f, _, code = io.open(startup_path(), "r")
  if not f then return (code == 2) and "" or nil end
  local t = f:read("*a"); f:close()
  return t
end

local function get(k) return r.GetExtState(SEC, k) end
local function set(k, v) r.SetExtState(SEC, k, v, true) end
local function del(k) if r.DeleteExtState then r.DeleteExtState(SEC, k, true) else r.SetExtState(SEC, k, "", true) end end
local function clean(s) return (tostring(s == nil and "" or s):gsub("[|\r\n]", " ")) end
local function split(s) local t = {}; for x in tostring(s or ""):gmatch("[^,]+") do t[#t + 1] = x end; return t end
local function has(t, x) for _, v in ipairs(t) do if v == x then return true end end return false end
local function without(t, x) local o = {}; for _, v in ipairs(t) do if v ~= x then o[#o + 1] = v end end return o end

local function parse(id)
  local v = get("item." .. id)
  if v == "" then return nil end
  local f = {}
  for x in (v .. "|"):gmatch("(.-)|") do f[#f + 1] = x end
  if f[1] ~= "v1" or not f[7] or f[7] == "" then return nil end
  return { id = id, order = tonumber(f[2]) or 50, on = f[3] == "1", product = f[4] or "", label = f[5] or "",
           version = f[6] or "", script = f[7], section = f[8] or "" }
end
local function write_item(it)
  set("item." .. it.id, table.concat({ "v1", tostring(math.floor(it.order or 50)), it.on and "1" or "0", clean(it.product),
                                       clean(it.label), clean(it.version), clean(it.script), clean(it.section) }, "|"))
end
local function drop(id)
  del("item." .. id)
  set("ids", table.concat(without(split(get("ids")), id), ","))
end

local function each_line(text)
  return ((text:sub(-1) == "\n") and text or (text .. "\n")):gmatch("([^\n]*)\n")
end
local function legacy_present(id, text)
  local L = LEGACY[id]
  if not L or not text then return false end
  for l in each_line(text) do
    local k = l:gsub("\r$", "")
    if L.eon and (k == "-- EON:" .. L.eon .. " BEGIN" or k == "-- EON:" .. L.eon) then return true end
    if L.open and k:sub(1, #L.open) == L.open then return true end
  end
  return false
end

local function strip_legacy(id, text)
  local L = LEGACY[id]
  if not L then return text, false end
  if L.eon then return eon_strip_startup_block(text, L.eon) end
  local out, pend, hit = {}, nil, false
  local nl = text:sub(-1) == "\n"
  for l in each_line(text) do
    local k = l:gsub("\r$", "")
    if pend then
      if k == L.close then pend, hit = nil, true
      elseif k:sub(1, #L.open) == L.open then for _, x in ipairs(pend) do out[#out + 1] = x end; pend = { l }
      else pend[#pend + 1] = l end
    elseif k:sub(1, #L.open) == L.open then pend = { l }
    else out[#out + 1] = l end
  end
  if pend then for _, x in ipairs(pend) do out[#out + 1] = x end end
  local s = table.concat(out, "\n")
  if nl and #out > 0 then s = s .. "\n" end
  return s, hit
end

local function block_core()
  return "-- EON:Startup BEGIN\n" ..
    "do local r=reaper; local R=r.GetResourcePath(); local done\n" ..
    "for p in (r.GetExtState('EON_Startup','launchers')):gmatch('[^,]+') do\n" ..
    "  local q=p:sub(1,2)=='~/' and (R..'/'..p:sub(3)) or p\n" ..
    "  local f=io.open(q,'r'); if f then f:close(); done=true\n" ..
    "    local ok,L=pcall(dofile,q); if ok and type(L)=='table' and L.launch then pcall(L.launch) end\n" ..
    "    break end\n" ..
    "end\n" ..
    "if not done then\n" ..

    "  for h in (r.GetExtState('EON_Startup','holds')):gmatch('[^,]+') do local s,k=h:match('^(.-)|(.+)$')\n" ..
    "    if s then r.DeleteExtState(s,k,true) end end\n" ..
    "  r.DeleteExtState('EON_Startup','holds',true)\n" ..
    eon_startup_selfclean_src("Startup", SEC, "block") ..
    "end end\n" ..
    "-- EON:Startup END\n"
end

function M.ensure_block()
  local path = startup_path()
  if not eon_recover_startup(path) then return false end
  local text = read_startup()
  if not text then return false end
  local core = block_core()
  if text:find(core, 1, true) then return true end
  local stripped = eon_strip_startup_block(text, "Startup")
  if not eon_write_startup(path, stripped .. "\n" .. core) then return false end
  local back = read_startup()
  return (back and back:find(core, 1, true)) and true or false
end

function M.register(a)
  local id = tostring(a.id or "")
  if id == "" or id:find("[,|%s]") then error("eon_startup: bad id '" .. id .. "'") end
  local old = parse(id)
  local on
  if a.on ~= nil then on = a.on and true or false
  elseif old then on = old.on
  else on = a.default_on ~= false end
  write_item({ id = id, order = a.order or (old and old.order) or 50, on = on, product = a.product or (old and old.product) or "",
               label = a.label or (old and old.label) or id, version = a.version or (old and old.version) or "",
               script = to_rel(a.script or (old and to_abs(old.script)) or ""), section = a.section or (old and old.section) or "" })
  local ids = split(get("ids"))
  if not has(ids, id) then ids[#ids + 1] = id; set("ids", table.concat(ids, ",")) end
  local me = to_rel(a.launcher or SELF)
  local ls = split(get("launchers"))
  if me ~= "" and not has(ls, me) then ls[#ls + 1] = me; set("launchers", table.concat(ls, ",")) end
  return M.ensure_block()
end

function M.migrate(a)
  local id = tostring(a.id or "")
  local had = legacy_present(id, read_startup())
  if a.on == nil and had then a.on = true end
  if not M.register(a) then return false end
  if had then
    local text = read_startup()
    if not text then return false end
    local new, hit = strip_legacy(id, text)
    if hit and not eon_write_startup(startup_path(), new) then return false end
    if legacy_present(id, read_startup()) then return false end
  end
  return true
end

function M.set_on(id, on)
  local it = parse(id)
  if not it then return false end
  it.on = on and true or false
  write_item(it)
  return true
end

function M.unregister(id) drop(id) end

function M.has_old_block(id) return legacy_present(tostring(id or ""), read_startup()) end

function M.hold(sec, key)
  sec, key = tostring(sec), tostring(key)
  r.SetExtState(sec, key, "1", true)
  local hs, e = split(get("holds")), sec .. "|" .. key
  if not has(hs, e) then hs[#hs + 1] = e; set("holds", table.concat(hs, ",")) end
end

function M.old_block_text(id)
  local Lg, text = LEGACY[tostring(id or "")], read_startup()
  if not Lg or not text then return nil end
  local open_, close_ = Lg.eon and ("-- EON:" .. Lg.eon .. " BEGIN") or Lg.open, Lg.eon and ("-- EON:" .. Lg.eon .. " END") or Lg.close
  local got
  for l in each_line(text) do
    local k = l:gsub("\r$", "")
    if got then
      got[#got + 1] = k
      if k == close_ then return table.concat(got, "\n") end
    elseif (Lg.eon and k == open_) or (Lg.open and k:sub(1, #open_) == open_) then got = { k } end
  end
  return nil
end

function M.get(id)
  local it = parse(id)
  if not it then return nil end
  local abs = to_abs(it.script)
  return { id = it.id, order = it.order, on = it.on, product = it.product, label = it.label, version = it.version,
           script = abs, section = it.section, installed = exists(abs),
           legacy = legacy_present(it.id, read_startup()) }
end

function M.list()
  local text, out = read_startup(), {}
  for _, id in ipairs(split(get("ids"))) do
    local it = parse(id)
    if it then
      local abs = to_abs(it.script)
      out[#out + 1] = { id = id, order = it.order, on = it.on, product = it.product, label = it.label, version = it.version,
                        script = abs, section = it.section, installed = exists(abs), legacy = legacy_present(id, text) }
    end
  end
  table.sort(out, function(x, y) if x.order ~= y.order then return x.order < y.order end return x.id < y.id end)
  return out
end

local function copy_version(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local head = f:read(4096) or ""; f:close()
  return tonumber(head:match("EON_STARTUP_VERSION%s*=%s*(%d+)"))
end

function M.launch()

  local alive, best, best_v = {}, nil, M.VERSION
  for _, rel in ipairs(split(get("launchers"))) do
    local abs = to_abs(rel)
    if exists(abs) then
      alive[#alive + 1] = rel
      local v = copy_version(abs)
      if v and v > best_v then best, best_v = abs, v end
    end
  end
  if table.concat(alive, ",") ~= get("launchers") then set("launchers", table.concat(alive, ",")) end
  if best and not EON_STARTUP_HANDED then
    EON_STARTUP_HANDED = true
    local ok, L = pcall(dofile, best)
    local rep
    if ok and type(L) == "table" and L.launch then
      local ok2, got = pcall(L.launch)
      if ok2 then rep = got or {} end
    end
    EON_STARTUP_HANDED = nil
    if rep then return rep end
  end

  local rep = { started = {}, skipped = {}, dropped = {} }
  local text = read_startup()
  if not text then

    r.ShowConsoleMsg("[EON] start-up file could not be read: nothing was started (not checked).\n")
    return rep
  end
  if get("launched") ~= "" then rep.already = true; return rep end
  r.SetExtState(SEC, "launched", "1", false)
  local items = {}
  for _, id in ipairs(split(get("ids"))) do
    local it = parse(id)
    local abs = it and to_abs(it.script)
    if not it or not exists(abs) then
      drop(id); rep.dropped[#rep.dropped + 1] = id
    else
      it.abs = abs; items[#items + 1] = it
    end
  end
  table.sort(items, function(x, y) if x.order ~= y.order then return x.order < y.order end return x.id < y.id end)
  for _, it in ipairs(items) do
    if not it.on then
      rep.skipped[it.id] = "off"
    elseif legacy_present(it.id, text) then
      rep.skipped[it.id] = "its own block starts it"
    else
      local ok, err = pcall(function()
        if it.section ~= "" then r.SetExtState(it.section, "launch_src", "startup:" .. r.time_precise(), false) end
        local cmd = r.AddRemoveReaScript(true, 0, it.abs, true)
        if not cmd or cmd <= 0 then error("REAPER did not register the script") end
        r.Main_OnCommand(cmd, 0)
      end)
      if ok then rep.started[#rep.started + 1] = it.id
      else
        rep.skipped[it.id] = "failed"
        r.ShowConsoleMsg("[EON] could not start " .. it.label .. ": " .. tostring(err) .. "\n")
      end
    end
  end
  return rep
end

local WN = { FLOOR = 0.8, CEIL = 4, BUF = 1000, SEC = "EON_Window", IDLE_HOT = 3, IDLE_EVERY = 0.5 }
M.win = WN
local function rnd(v) return math.floor(v + 0.5) end

function WN.fit(ww, wh, W, H, ret)
  ret = (ret and ret > 1) and ret or 1
  local z = math.min((ww or 0) / (W * ret), (wh or 0) / (H * ret))
  if z ~= z then z = 1 end
  z = math.max(WN.FLOOR, math.min(WN.CEIL, z))
  local S = z * ret
  local bw, bh = rnd(W * S), rnd(H * S)
  return S, bw < ww and (ww - bw) // 2 or 0, bh < wh and (wh - bh) // 2 or 0, bw, bh
end

function WN.pack(dock, x, y, w, h, ret)
  ret = (ret and ret > 1) and ret or 1
  return ("v1|%d|%d|%d|%d|%d"):format(rnd(dock or 0), rnd(x), rnd(y), rnd(w / ret), rnd(h / ret))
end
function WN.parse(s)
  local d, x, y, w, h = tostring(s or ""):match("^v1|(%-?%d+)|(%-?%d+)|(%-?%d+)|(%d+)|(%d+)$")
  d, x, y, w, h = tonumber(d), tonumber(x), tonumber(y), tonumber(w), tonumber(h)
  if not h or w < 100 or h < 100 then return nil end
  return { dock = d, x = x, y = y, w = w, h = h }
end

local function retina() return (gfx.ext_retina and gfx.ext_retina > 1) and gfx.ext_retina or 1 end

local function light(on)
  if r.set_action_options then pcall(r.set_action_options, on and (1 | 4) or 8) end
end

function WN.open(st)
  local p = WN.parse(r.GetExtState(WN.SEC, st.key))
  local w, h, dock, x, y = st.W, st.H, 0, nil, nil
  if p then
    w, h, dock, x, y = p.w, p.h, p.dock, p.x, p.y
    if r.my_getViewport then
      local l, t, rr, b = r.my_getViewport(0, 0, 0, 0, x, y, x + w, y + h, true)
      if l and rr and rr > l and b > t then
        w, h = math.min(w, rr - l), math.min(h, b - t)
        if x > rr - 60 or x + w < l + 60 or y > b - 60 or y < t - 4 then x, y = nil, nil end
      end
    end
  end
  st.ret, st.bw, st.bh, st.saved, st.save_t = 1, nil, nil, p and r.GetExtState(WN.SEC, st.key) or nil, 0
  st.hot, st.drawn_t, st.pmx, st.pmy, st.pcap, st.pww, st.pwh, st.touched = nil, nil, nil, nil, nil, nil, nil, nil
  st.fw, st.fh = w, h
  gfx.ext_retina = 1
  light(true)
  if not WN.exit_set and r.atexit then WN.exit_set = pcall(r.atexit, function() light(false) end) end
  local ok, err
  if x then ok, err = pcall(gfx.init, st.title, w, h, dock, x, y) else ok, err = pcall(gfx.init, st.title, w, h, dock) end
  if not ok then light(false); error(err, 0) end
end

function WN.begin(st)
  local ret, ww, wh = retina(), gfx.w, gfx.h
  if ret ~= st.ret then
    ww, wh = rnd(ww * ret / st.ret), rnd(wh * ret / st.ret)
    st.ret = ret
    if r.my_getViewport then
      local _, x, y = gfx.dock(-1, 0, 0, 0, 0)
      local l, t, rr, b = r.my_getViewport(0, 0, 0, 0, x or 0, y or 0, (x or 0) + ww, (y or 0) + wh, true)
      if l and rr and rr > l and b > t then ww, wh = math.min(ww, rr - l), math.min(wh, b - t) end
    end
    gfx.init("", ww, wh)
  end
  if st.flex then
    local z = math.max(WN.FLOOR, math.min(WN.CEIL, ww / (st.W * ret)))
    st.H = math.max(st.min_h or 200, wh / (z * ret))
  end
  local S, ox, oy, bw, bh = WN.fit(ww, wh, st.W, st.H, ret)
  st.S, st.ox, st.oy, st.ww, st.wh = S, ox, oy, ww, wh
  local resized = bw ~= st.bw or bh ~= st.bh or ww ~= st.pww or wh ~= st.pwh
  if bw ~= st.bw or bh ~= st.bh then st.bw, st.bh = bw, bh; gfx.setimgdim(WN.BUF, bw, bh) end

  local px_, py_, cap = gfx.mouse_x, gfx.mouse_y, gfx.mouse_cap or 0
  local inside = px_ >= 0 and py_ >= 0 and px_ < ww and py_ < wh
  local moved = (px_ ~= st.pmx or py_ ~= st.pmy) and (inside or st.pinside or cap ~= 0)
  if resized or moved or cap ~= st.pcap or (gfx.mouse_wheel or 0) ~= 0 or st.touched then st.hot = WN.IDLE_HOT end
  st.pmx, st.pmy, st.pcap, st.pinside, st.pww, st.pwh, st.touched = px_, py_, cap, inside, ww, wh, nil
  local now = r.time_precise() or 0
  local idle = true
  if (st.hot or WN.IDLE_HOT) > 0 or now - (st.drawn_t or -1) >= WN.IDLE_EVERY or now < (st.drawn_t or 0) then
    idle = false
    st.hot, st.drawn_t = math.max(0, (st.hot or WN.IDLE_HOT) - 1), now
    gfx.dest = WN.BUF
  end
  return S, (gfx.mouse_x - ox) / S, (gfx.mouse_y - oy) / S, idle
end

function WN.touch(st) st.touched = true end

function WN.finish(st, cr, cg, cb)
  gfx.dest = -1
  gfx.mode = 0
  gfx.set(cr or 0, cg or 0, cb or 0, 1)
  gfx.rect(0, 0, st.ww, st.wh, 1)
  gfx.a = 1
  gfx.blit(WN.BUF, 1, 0, 0, 0, st.bw, st.bh, st.ox, st.oy, st.bw, st.bh)
  local now = r.time_precise() or 0
  if now - (st.save_t or 0) >= 0.5 or now < (st.save_t or 0) then
    st.save_t = now
    local dock, x, y, w, h = gfx.dock(-1, 0, 0, 0, 0)
    if w and h and w > 0 and h > 0 then
      if (dock or 0) & 1 == 1 then w, h = st.fw * st.ret, st.fh * st.ret
      else st.fw, st.fh = w / st.ret, h / st.ret end
      local s = WN.pack(dock or 0, x or 0, y or 0, w, h, st.ret)
      if s ~= st.saved and WN.parse(s) then st.saved = s; r.SetExtState(WN.SEC, st.key, s, true) end
    end
  end
end

WN.BAND = { "Swing_Media_Transfer", 2649, 2650 }
WN.BRAND = { 0xE8, 0x53, 0x2A }
local function luma(c) return (0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3]) / 255 end
local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
local function lin(v) v = v / 255; return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
function WN.contrast(a, b)
  local x = 0.2126 * lin(a[1]) + 0.7152 * lin(a[2]) + 0.0722 * lin(a[3])
  local y = 0.2126 * lin(b[1]) + 0.7152 * lin(b[2]) + 0.0722 * lin(b[3])
  if x < y then x, y = y, x end
  return (x + 0.05) / (y + 0.05)
end

function WN.dress(P)
  local bg, panel, text, dimt, accent, accent2 = P[1], P[2], P[3], P[4], P[5], P[6]
  local light = luma(bg) > 0.5
  local function ink(on)
    local c = (WN.contrast(text, on) >= WN.contrast(bg, on)) and text or bg
    if WN.contrast(c, on) >= 3 then return c end
    local k, w = { 0, 0, 0 }, { 255, 255, 255 }
    return (WN.contrast(k, on) >= WN.contrast(w, on)) and k or w
  end
  local raised = (WN.contrast(panel, bg) < 1.04) and mix(bg, text, 0.06) or panel
  if WN.contrast(text, raised) < 3 then raised = mix(bg, text, 0.06) end
  local muted = (WN.contrast(dimt, bg) < 2.6) and mix(text, bg, 0.35) or dimt
  local brand = WN.BRAND
  local dim = muted
  for _, t in ipairs({ 0.35, 0.25, 0.15, 0.08 }) do
    local d = mix(muted, bg, t)
    if WN.contrast(d, bg) >= 3 and WN.contrast(d, raised) >= 3 then dim = d; break end
  end
  local function signal(c)
    local far = light and { 0, 0, 0 } or { 255, 255, 255 }
    local best, most = c, 0
    for t = 0, 20 do
      local s = mix(c, far, t / 20)
      local m = math.min(WN.contrast(s, bg), WN.contrast(s, raised))
      if m >= 3 then return s end
      if t <= 10 and m > most then best, most = s, m end
    end
    return best
  end
  return { bg = bg, raised = raised, line = mix(raised, text, 0.10), line2 = mix(raised, text, 0.22),
           text = text, muted = muted, dim = dim, accent = accent, brand = brand,
           ok = signal(light and { 0x2E, 0x9E, 0x3A } or { 0x58, 0xC8, 0x58 }),
           warn = signal(light and { 0xB0, 0x70, 0x10 } or { 0xE0, 0xA0, 0x40 }), black = { 0, 0, 0 },
           on_accent = ink(accent), on_brand = ink(brand), mark = ink(brand) }
end
function WN.look(st, C)
  if not st.own then st.own, st.look_gen = {}, -1; for k, v in pairs(C) do st.own[k] = v end end
  r.gmem_attach(WN.BAND[1])
  local g = r.gmem_read(WN.BAND[2]) or 0
  if g == st.look_gen then return false end
  st.look_gen = g
  local P
  if g ~= 0 then
    P = {}
    for i = 0, 7 do
      local c = {}
      for j = 0, 2 do
        local v = r.gmem_read(WN.BAND[3] + i * 3 + j) or 0
        if v ~= v then v = 0 end
        c[j + 1] = math.max(0, math.min(1, v)) * 255
      end
      P[i + 1] = c
    end
    if math.abs(luma(P[1]) - luma(P[3])) < 0.25 then P = nil end
  end
  local N = P and WN.dress(P) or st.own
  for k in pairs(st.own) do C[k] = N[k] or st.own[k] end
  st.touched = true
  return true
end

function WN.quiet_knob(C)
  if WN._qk_of ~= C.muted then
    WN._qk_of, WN._qk = C.muted, (WN.contrast(C.muted, C.line2) >= 3) and C.muted or C.text
  end
  return WN._qk
end

function WN.guard(title, fn)
  local dead = false
  return function()
    if dead then return end
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then
      dead = true
      gfx.dest = -1
      gfx.quit()
      light(false)
      r.ShowMessageBox(title .. " ran into a problem and closed. Open it again to carry on.\n\n" ..
        "If it keeps happening, send this to EON Audio:\n\n" .. tostring(err):sub(1, 900), title, 0)
    end
  end
end

do
  local me = r.get_action_context and select(2, r.get_action_context()) or ""
  if me ~= "" and to_abs(me):lower() == to_abs(SELF):lower() then M.launch() end
end

return M
