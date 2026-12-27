-- GainKit Plus -- feeds every GainKit in the project its track's name, colour and icon, and
-- keeps them current while it runs. GainKit draws them: the name as the meter's legend (a name
-- you typed on the meter still wins), the colour as a thin bar, the icon beside the name. The
-- master's GainKit gets the PROJECT's name (MASTER while the project is unsaved), and a GainKit
-- inside an FX container counts for its track. It also does what the free plugins' EMBED row asks:
-- shows that plugin in the mixer strip, in the track panel or in neither, and opens new copies of
-- the seven there; and what the long-view arrow on a GainKit's or a Filter's strip asks: swaps that
-- plugin for its tall copy, or back (LONG VIEW, below). A paid plugin's EMBED word (Spice) asks for
-- one thing more, which REAPER's own menu cannot do: its strip in the mixer AND the track panel.
--
-- A background script: run it once to start, run it again to stop. It costs one pass over the
-- tracks every 0.3 s and writes only when something changed.
--
-- Protocol: the EON_GKPLUS band in the Swing_Media_Transfer shared-memory segment (declared in
-- .refs/gmem_regions_supplement.tsv): one 320-cell slot per track index, +0 GEN written LAST,
-- +1 colour (r*65536 + g*256 + b + 1; 0 = none), +2 name length, +3.. name (24 bytes, UTF-8),
-- +27 icon path length, +28.. icon path (absolute, <= 259 bytes). GainKit reads its own slot by
-- the track index REAPER gives it (get_host_placement()); the master, whose index is -1, reads
-- slot 512, after the tracks'. EON Free Licence 1.0, EON Studios, 2026.
local r = reaper
local BASE, STRIDE, MAXT = 31195136, 320, 512
local MASTER = 512
local NAME_MAX, PATH_MAX = 24, 259

-- A toggle: run it again to stop. set_action_options(1): a relaunch ends the running instance (its
-- atexit runs first, no task-control dialog) and the new launch runs (wiki 6, measured; REAPER's
-- flag 1 = terminate on relaunch, flag 2 = relaunch after), so the running instance stamps a heartbeat (EXT/alive) every tick, and
-- a launch that finds a fresh one, newer than the last stop request (EXT/stop), is the user's
-- second press: it writes the stop request and ends at once. The running instance sees the
-- request at its next tick and quits WITHOUT stamping again (REAPER terminates it anyway), so a
-- start right after a stop is a start, not a second stop. Its atexit zeroes the GENs and the
-- toggle state.
local EXT = "EON_GainKitPlus"
local _, _, sec, cmd = r.get_action_context()
local now0 = r.time_precise()
local hb = tonumber(r.GetExtState(EXT, "alive")) or 0
local st = tonumber(r.GetExtState(EXT, "stop")) or 0
if hb > st and now0 - hb < 1.0 then
  r.SetExtState(EXT, "stop", tostring(now0), false)
  if sec and cmd and cmd > 0 then r.SetToggleCommandState(sec, cmd, 0); r.RefreshToolbar2(sec, cmd) end
  return
end
if r.set_action_options then r.set_action_options(1) end
if sec and cmd and cmd > 0 then r.SetToggleCommandState(sec, cmd, 1); r.RefreshToolbar2(sec, cmd) end

r.gmem_attach("Swing_Media_Transfer")

local last, gen = {}, {}
-- req_seen[idx]: the rename mailbox counter (slot +290) as last read. A GainKit that gets a name typed on its meter
-- writes the name into its slot (+291 length, +292.. bytes) and bumps the counter; rename_tick renames the TRACK
-- (one undo step), so the meter, the dock and REAPER hold ONE name (the user, 2026-10-07). The counter is taken as
-- read when a slot is first published in this run, so a request from before this run never fires.
local req_seen = {}
local REQ, REQLEN, REQNAME = 290, 291, 292
-- This run's GENs start past every earlier run's in this REAPER session. GainKit rereads a slot only
-- when the GEN (or its track) changed, and every run used to count from 1 again: a GainKit whose window
-- was closed while Plus stopped and started kept generation 1 from the old run, took the new run's 1
-- for the same data and showed an old colour or icon (outside audit 2026-10-02). A session counter,
-- not saved: the GainKits' caches and the shared memory both start empty with REAPER.
local run = math.floor(tonumber(r.GetExtState(EXT, "run")) or 0) + 1
r.SetExtState(EXT, "run", string.format("%d", run), false)
local GEN0 = run * 1000000000

-- The ReaKit FX dock opens again with REAPER (the user, 2026-10-03). GainKit Plus and the dock each stamp the
-- wall clock every few seconds, saved with REAPER's settings. GainKit Plus's first run in a REAPER session
-- compares last time's two stamps: the dock alive within 10 s of GainKit Plus's last stamp = it was open when
-- REAPER closed, so it opens again, a few seconds in (the project loaded first). Closing the dock with its tab
-- clears its stamp; one turned off with its action stays shut unless REAPER closed within 10 s of that.
local DOCK_EXT = "EON_ReaKitDock"
local DOCK_FILE = "ReaKit FX - Dock following the selected track.lua"
-- The one-plugin dock tabs (2026-11-02, the user's list: "your tabs reopen with REAPER", "double-click goes to the
-- plugin's own tab"): each tab is "ReaKit FX - Dock <name>.lua" with its own EXT (DOCK_EXT_<key>), stamping its own
-- wall clock, so the same rule reopens each one that was open; a double-click on a plugin's name goes to its own tab
-- when that tab is up (else to the full dock, as before). { key, name, file } as the dock's KINDS.
local DOCK = { tabs = {
  { "gk", "GainKit", "channeltool_reakit.jsfx" }, { "flt", "Filter", "filter_reakit.jsfx" },
  { "des", "De-Esser", "deesser_reakit.jsfx" }, { "sat", "Saturation", "saturation_reakit.jsfx" },
  { "eq3", "3-Band EQ", "3bandeq_reakit.jsfx" }, { "qzy", "Quezy", "quezy_reakit.jsfx" },
  { "ddc", "DDC", "ddc_reakit.jsfx" }, { "wid", "Stereo Width", "stereowidth_reakit.jsfx" },
  -- the Gate, the 1175 and the Limiter (free since 2026-12-10): their tabs reopen with REAPER as the others', and
  -- a double-click on the name reaches dock_request (rkth_dock_name, their 1.1.1 / 1.0.1)
  { "gat", "Gate", "gate_reakit.jsfx" }, { "c75", "1175 Compressor", "1175_reakit.jsfx" },
  { "lim", "Limiter", "limiter_reakit.jsfx" },
  -- Dirt Squeeze and Express Bus (free since ReaKit FX 1.6.8, 2026-12-14), the same way (their 1.1.0)
  { "dsq", "Dirt Squeeze", "dirtsqueeze_reakit.jsfx" }, { "ebs", "Express Bus", "expressbus_reakit.jsfx" },
  -- the 4-Band EQ (back, and free, since ReaKit FX 1.6.8, 2026-12-15; its 1.5.2)
  { "eq4", "4-Band EQ", "4bandeq_reakit.jsfx" } }, again = {} }
local dock_reopen_at
if run == 1 then
  local dw = tonumber(r.GetExtState(DOCK_EXT, "wall")) or 0
  local pw = tonumber(r.GetExtState(EXT, "wall")) or 0
  if dw > 0 and pw > 0 and dw >= pw - 10 then dock_reopen_at = now0 + 3; DOCK.full = true end
  for _, t in ipairs(DOCK.tabs) do
    local tw = tonumber(r.GetExtState(DOCK_EXT .. "_" .. t[1], "wall")) or 0
    if tw > 0 and pw > 0 and tw >= pw - 10 then DOCK.again[#DOCK.again + 1] = t; dock_reopen_at = now0 + 3 end
  end
end
-- run a dock script beside this one (file = its name in this folder; ext = its EXT, skipped when already up)
function DOCK.run(file, ext)
  if r.time_precise() - (tonumber(r.GetExtState(ext, "alive")) or 0) < 1.0 then return end   -- already up
  local _, me = r.get_action_context()
  local p = (me or ""):match("^(.*[/\\])")
  p = p and (p .. file)
  if not (p and r.file_exists(p)) then return end
  local id = r.AddRemoveReaScript(true, 0, p, true)
  if id and id ~= 0 then r.Main_OnCommand(id, 0) end
end
local function reopen_dock() DOCK.run(DOCK_FILE, DOCK_EXT) end
local wall_t = 0

-- names and icon paths go as UTF-8 bytes, control bytes dropped. They were folded to printable ASCII,
-- so accents vanished from names and an icon in a folder with one never loaded, REAPER's own icons
-- included when the Windows user folder has one (outside audit, 2026-10-02).
local function clean(s) return (tostring(s or ""):gsub("[\0-\31\127]", "")) end   -- fixed bytes, not %c (locale-dependent)

-- GainKit by its FILE: a GainKit renamed in the FX chain still counts, and another plugin with
-- "GainKit" in its name does not. A REAPER that cannot tell an FX's file finds none: these scripts
-- delete, bypass and move what they find, so they never guess from a name. The file NAME must match
-- exactly: a plugin called ChannelTool_ReaKit_v2.jsfx, or one in a folder named after GainKit's
-- file, is another plugin (outside audit, 2026-10-02).
local function is_gainkit(tr, f)
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, f, "fx_ident")
  return ok and (id:match("[^/\\]+$") or ""):lower() == "channeltool_reakit.jsfx"
end

-- A GainKit anywhere on the track, FX containers included: REAPER 7 reaches a container's items
-- through its container_count / container_item.N (nested containers too). On a REAPER without
-- containers only the chain itself is searched.
local function has_gainkit(tr)
  local function walk(f)
    if is_gainkit(tr, f) then return true end
    local ok, n = r.TrackFX_GetNamedConfigParm(tr, f, "container_count")
    if ok then
      for i = 0, (tonumber(n) or 0) - 1 do
        local ok2, c = r.TrackFX_GetNamedConfigParm(tr, f, "container_item." .. i)
        if ok2 and tonumber(c) and walk(tonumber(c)) then return true end
      end
    end
    return false
  end
  for f = 0, r.TrackFX_GetCount(tr) - 1 do
    if walk(f) then return true end
  end
  return false
end

-- The master's name: the project's, without its extension; MASTER while it has never been saved.
local function project_name()
  local nm = (r.GetProjectName(0) or ""):gsub("%.[^.]*$", "")
  return nm ~= "" and nm or "MASTER"
end

-- the icon as REAPER keeps it: a full path for a file you chose, a bare name for one of its own
local function icon_path(tr)
  local _, icon = r.GetSetMediaTrackInfo_String(tr, "P_ICON", "", false)
  icon = clean(icon)
  if icon == "" then return "" end
  if icon:match("^%a:[\\/]") or icon:match("^[\\/]") then return icon end
  local res = r.GetResourcePath()
  if icon:find("track_icons", 1, true) then return res .. "/Data/" .. icon end
  return res .. "/Data/track_icons/" .. icon
end

-- at most cap bytes, never ending inside a UTF-8 letter (a continuation byte is 10xxxxxx)
local function write_str(base, lenidx, chidx, s, cap)
  local n = math.min(#s, cap)
  while n > 0 and n < #s and s:byte(n + 1) >= 0x80 and s:byte(n + 1) < 0xC0 do n = n - 1 end
  r.gmem_write(base + lenidx, n)
  for i = 1, n do r.gmem_write(base + chidx + i - 1, s:byte(i)) end
end

local function publish(idx, tr, name)
  local base = BASE + idx * STRIDE
  if not name then name = select(2, r.GetTrackName(tr)) end
  name = clean(name)
  local col, packed = r.GetTrackColor(tr), 0
  if col ~= 0 then
    local rr, gg, bb = r.ColorFromNative(col)
    packed = rr * 65536 + gg * 256 + bb + 1          -- +1: black is a colour, 0 is "none"
  end
  local icon = icon_path(tr)
  local key = name .. "|" .. packed .. "|" .. icon
  if req_seen[idx] == nil then req_seen[idx] = r.gmem_read(base + REQ) end   -- first sight: as read, nothing old fires
  if last[idx] ~= key then
    last[idx] = key
    r.gmem_write(base + 1, packed)
    write_str(base, 2, 3, name, NAME_MAX)
    write_str(base, 27, 28, icon, PATH_MAX)
    gen[idx] = (gen[idx] or GEN0) + 1
    r.gmem_write(base, gen[idx])                       -- GEN last: the JSFX takes the slot whole
  end
end

local function clear(idx)
  if last[idx] then last[idx] = nil; req_seen[idx] = nil; r.gmem_write(BASE + idx * STRIDE, 0) end
end

-- A name typed on a GainKit's meter: its slot's counter moved -> the track takes the name (every defer, so it lands
-- within a frame or two; one gmem read per published slot). The master's slot is not a track: left alone.
local function rename_tick()
  for idx in pairs(last) do
    if idx < MASTER then
      local base = BASE + idx * STRIDE
      local c = r.gmem_read(base + REQ)
      if c ~= req_seen[idx] then
        req_seen[idx] = c
        local n, t = math.max(0, math.min(NAME_MAX, math.floor(r.gmem_read(base + REQLEN)))), {}
        for i = 0, n - 1 do
          local v = math.floor(r.gmem_read(base + REQNAME + i))
          if v >= 32 and v ~= 127 and v <= 255 then t[#t + 1] = string.char(v) end
        end
        local name, tr = clean(table.concat(t)), r.GetTrack(0, idx)
        if tr then
          local _, cur = r.GetTrackName(tr)
          if name ~= cur then
            r.Undo_BeginBlock()
            r.GetSetMediaTrackInfo_String(tr, "P_NAME", name, true)
            r.Undo_EndBlock("GainKit: track renamed " .. (name ~= "" and ("to " .. name) or "(cleared)"), -1)
            r.TrackList_AdjustWindows(false)
          end
        end
      end
    end
  end
end

-- EMBED: the THEME panel's EMBED row (MCP / TCP / OFF) in the free plugins. A JSFX cannot move its
-- own embed, so it asks here, in the EON_RKFX_EMBED band (declared in
-- .refs/gmem_regions_supplement.tsv): +8 mode (1 MCP, 2 TCP, 3 OFF), +9 track (get_host_placement:
-- 0-based, -1 master), +10 chain position (the API's own index, a container address inside one),
-- +11 flags (1 = take FX), +12 a counter bumped LAST. The plugin moves with REAPER's own "Show last
-- focused FX embedded UI in MCP / TCP" when it is the focused one (each toggles: into its panel, or
-- out of it when it is already there; measured 2026-10-01), else through the WAK line after its
-- FXID in the track chunk (field 2: TCP 1, MCP 2; that reloads the track). Then new copies of all
-- seven are set to open there (reaper-fxoptions.ini [defcfg]: bit 4 MCP, bit 2 TCP, neither = OFF;
-- REAPER reads it at every insert, and 6 would mean TCP). Published back: +0 a heartbeat (os.time,
-- the clock a JSFX's time() reads; 0 at exit), +1 that default (GainKit's line decides), +2 the
-- request served last, +3 the long view served (6: modes 4 DOCK and 5 / 6 LONG VIEW for GainKit;
-- 7: the Filter's too; each plugin offers its arrow only at the level it needs, so a Plus that would
-- mark its request served and do nothing shows no arrow; 0 at exit, and 0 from a Plus older than the
-- long view), +4 1 while a long-view swap waits for the transport to stop (LONG VIEW's writing()).
local EMB = 31365504
local SEVEN = { "ChannelTool_ReaKit.jsfx", "Saturation_ReaKit.jsfx", "3BandEQ_ReaKit.jsfx",
                "DDC_ReaKit.jsfx", "DeEsser_ReaKit.jsfx", "StereoWidth_ReaKit.jsfx",
                "Filter_ReaKit.jsfx",                  -- the seventh (ReaKit FX 1.5.0, 2026-10-07)
                "Quezy_ReaKit.jsfx",                   -- the eighth, the free EQ (joining the set: Quezy step 8, 2026-10-30)
                "GrandTour_ReaKit.jsfx",               -- EON Grand Tour (the owner, 2026-11-06: its theme EMBED row must work, and it
                                                       -- opens embedded in the mixer by default; before, Plus ignored its row)
                -- the Gate, the 1175 and the Limiter (free since 2026-12-10; the owner, asked whether they open in the
                -- mixer strip by default like the others: "yes they should"). They have no EMBED row of their own, so
                -- they never ask; new copies open where the set opens (fill_new_paths, and write_default when another
                -- plugin's row moves the set). A path that already has a line of the user's keeps it at start.
                "Gate_ReaKit.jsfx", "1175_ReaKit.jsfx", "Limiter_ReaKit.jsfx",
                -- Dirt Squeeze, Express Bus and the 4-Band EQ (free since ReaKit FX 1.6.8, 2026-12-14 / 15), as those three
                "DirtSqueeze_ReaKit.jsfx", "ExpressBus_ReaKit.jsfx", "4BandEQ_ReaKit.jsfx" }
local RES = r.GetResourcePath()
local OPT = RES .. "/reaper-fxoptions.ini"
local function slurp(p) local fh = io.open(p, "rb"); if not fh then return nil end; local s = fh:read("*a"); fh:close(); return s end
-- REAPER's settings file: its text, "" when there is none yet, nil when it is there but could not be
-- read (locked for a moment) -- then nothing is written, or every other plugin's line would go. A run
-- cut off between replace_file's two renames left the old file only as the spare: it goes back
-- first (read as missing, it was rebuilt from nothing and the spare removed); if it cannot, nil.
local function read_opt(p)
  local fh, _, code = io.open(p, "rb")
  if not fh and code == 2 then
    local bak = p .. ".reakitfx-bak"
    local spare = io.open(bak, "rb")
    if spare then
      spare:close()
      if not os.rename(bak, p) then return nil end
      fh, _, code = io.open(p, "rb")
    end
  end
  if not fh then return code == 2 and "" or nil end   -- 2: no such file
  local s = fh:read("*a"); fh:close()
  return s
end
-- the new text in without ever leaving no file: written beside it and read back, the old one moved
-- aside, the new one moved in, the old one put back when that fails. A spare already there is never
-- removed (outside audit, 2026-10-08): read_opt put a stranded one back when REAPER's file was gone,
-- so one still here sits beside a file REAPER has written since -- it may be the only full copy -- or
-- was left by a remove that failed. It moves to a name nothing uses and stays; the second return
-- value names it. (os.rename onto itself succeeds only for a path that is there, readable or not.)
-- The same as "ReaKit FX - Start with REAPER" (iniwrite_test.py runs both).
local function replace_file(p, text)
  local tmp, bak, keep = p .. ".reakitfx-tmp", p .. ".reakitfx-bak", nil
  if os.rename(bak, bak) then
    for i = 0, 99 do
      local n = ("%s.reakitfx-kept-%d-%d"):format(p, math.floor(os.time()), i)
      if not os.rename(n, n) then keep = n; break end
    end
    if not keep or not os.rename(bak, keep) then return false end
  end
  local fh = io.open(tmp, "wb")
  if not fh then return false, keep end
  local ok = fh:write(text) and true or false
  if not fh:close() then ok = false end
  if not ok or slurp(tmp) ~= text then os.remove(tmp); return false, keep end
  local had = os.rename(p, bak)
  if os.rename(tmp, p) then os.remove(bak); return true, keep end
  if had then os.rename(bak, p) end
  os.remove(tmp)
  return false, keep
end

-- the seven's paths as REAPER names them in [defcfg]: each one reaper-jsfx.ini lists, plus ReaPack's
-- place when it is not scanned yet; GainKit's first. The long-view copies (<dir>/.tall/<file>) go LAST: the
-- list's first path with a line decides the place a new path gets (fill_new_paths), and paths[1] is the default
-- the plugins are told (read_default), and reaper-jsfx.ini can list a long-view copy before the normal one --
-- so EON Grand Tour's first line was written "track panel" beside a GainKit set to the mixer (the owner's machine,
-- 2026-11-10; gkplus_fill_place_test.py). A long-view copy is never inserted new: LONG VIEW swaps it in.
-- A NAME line counts only while its file is there: REAPER keeps a JSFX whose file has gone in reaper-jsfx.ini (seen
-- on the owner's machine, 2026-11-10: a bare old 3-Band EQ path), and such a line made Plus give a
-- [defcfg] line to a plugin that exists nowhere, or let a dead path decide the set's place.
local function six_paths()
  local paths, tall, have = {}, {}, {}
  local function put(p)
    if have[p] then return end
    have[p] = true
    local to = p:lower():match("[/\\]%.tall[/\\][^/\\]+$") and tall or paths
    to[#to + 1] = p
  end
  local function there(p)                      -- opened and closed, not read
    local fh = io.open(RES .. "/Effects/" .. p, "rb")
    if fh then fh:close() end
    return fh ~= nil
  end
  local ini = slurp(RES .. "/reaper-jsfx.ini") or ""
  for _, f in ipairs(SEVEN) do
    for p in ini:gmatch('NAME%s+"?([^"\r\n]-%.jsfx)"?%s') do
      if (p == f or p:sub(-(#f + 1)) == "/" .. f) and there(p) then put(p) end
    end
    local rp = "ReaKit FX/FX/Eon_JSFX/FX/" .. f
    if slurp(RES .. "/Effects/" .. rp) then put(rp) end
  end
  for _, p in ipairs(tall) do paths[#paths + 1] = p end
  return paths
end

-- [defcfg] value -> 1 MCP, 2 TCP, 3 OFF
local function place_of(v) return math.floor(v / 2) % 2 == 1 and 2 or math.floor(v / 4) % 2 == 1 and 1 or 3 end

local function read_default(paths)                -- nil: the file could not be read this time
  if #paths == 0 then return 0 end
  local txt, in_def = read_opt(OPT), false
  if not txt then return nil end
  if txt:sub(1, 3) == "\239\187\191" then txt = txt:sub(4) end
  for line in (txt .. "\n"):gmatch("(.-)\r?\n") do
    local s = line:match("^%[(.-)%]%s*$")
    if s then
      if in_def then break end                       -- REAPER reads the first [defcfg] only
      in_def = (s == "defcfg")
    elseif in_def then
      local k, v = line:match("^(.-)=(%-?%d+)%s*$")
      if k == paths[1] then return place_of(tonumber(v) or 0) end
    end
  end
  return 3
end

-- set the seven's [defcfg] lines to the place, every other bit and line kept
local function write_default(paths, mode)
  if #paths == 0 then return end
  local add = mode == 1 and 4 or mode == 2 and 2 or 0
  local txt = read_opt(OPT)
  if not txt then return end
  local bom = txt:sub(1, 3) == "\239\187\191" and "\239\187\191" or ""   -- kept, not parsed as text
  txt = txt:sub(#bom + 1)
  local nl = txt:find("\r\n", 1, true) and "\r\n" or (txt == "" and "\r\n" or "\n")
  local lines, sec_at, sec_end, first = {}, nil, nil, false
  for line in ((txt == "" and "" or txt .. (txt:sub(-1) == "\n" and "" or "\n"))):gmatch("(.-)\r?\n") do
    lines[#lines + 1] = line
    local s = line:match("^%[(.-)%]%s*$")
    if s then first = (s == "defcfg" and not sec_at); if first then sec_at = #lines end   -- REAPER reads the first [defcfg] only
    elseif first and line:match("%S") then sec_end = #lines end
  end
  if not sec_at then lines[#lines + 1] = "[defcfg]"; sec_at = #lines end
  sec_end = sec_end or sec_at
  local changed = false
  for _, p in ipairs(paths) do
    local found = false
    for i = sec_at + 1, #lines do
      if lines[i]:match("^%[") then break end
      local k, v = lines[i]:match("^(.-)=(%-?%d+)%s*$")
      if k == p then
        found = true
        local n = tonumber(v) or 0
        local n2 = n - (math.floor(n / 4) % 2) * 4 - (math.floor(n / 2) % 2) * 2 + add
        if n2 ~= n then lines[i] = p .. "=" .. n2; changed = true end
      end
    end
    if not found and add > 0 then table.insert(lines, sec_end + 1, p .. "=" .. add); sec_end = sec_end + 1; changed = true end
  end
  if changed and not replace_file(OPT, bom .. table.concat(lines, nl) .. nl) then return end
  -- the start-up action's one-time MCP default must not undo a place picked here
  r.SetExtState("EON_ReaKitFX", "embed_defaults", "1", true)
end

local function is_seven(tr, f)
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, f, "fx_ident")
  if not ok or id == "" then return false end
  local name = (id:match("[^/\\]+$") or ""):lower()   -- the file name, exactly (as is_gainkit)
  for _, s in ipairs(SEVEN) do if name == s:lower() then return true end end
  return false
end

-- the embed bits after the plugin's FXID (TCP 1, MCP 2), and their rewrite
local function wak2(tr, guid)
  local _, ch = r.GetTrackStateChunk(tr, "", false)
  local hit = false
  for line in ((ch or "") .. "\n"):gmatch("(.-)\n") do
    if line:match("^%s*FXID%s") then hit = line:find(guid, 1, true) ~= nil
    elseif hit then local w = line:match("^%s*WAK%s+%-?%d+%s+(%d+)"); if w then return tonumber(w) end end
  end
end
local function set_wak2(tr, guid, want)
  local ok, ch = r.GetTrackStateChunk(tr, "", false)
  if not ok or not ch then return end
  local out, hit, done = {}, false, false
  for ln in (ch .. "\n"):gmatch("(.-)\n") do
    local line = ln   -- a copy: Lua 5.5 will not let a loop assign its own variable
    if not done then
      if line:match("^%s*FXID%s") then hit = line:find(guid, 1, true) ~= nil
      elseif hit then
        local w = line:match("^%s*WAK%s+%-?%d+%s+(%d+)")
        if w then
          local v = tonumber(w) or 0
          line = (line:gsub("^(%s*WAK%s+%-?%d+%s+)(%d+)", "%1" .. (v - v % 4 + want), 1))
          done = true
        end
      end
    end
    out[#out + 1] = line
  end
  if done then r.SetTrackStateChunk(tr, table.concat(out, "\n"), false) end
end

-- REAPER's two actions, by name (their ids, 42372 / 42335 on 7.81, when a translation renames them)
local act
local function actions()
  if act then return act end
  act = { mcp = 42372, tcp = 42335 }
  local sec = r.SectionFromUniqueID(0)
  for i = 0, 100000 do
    local id, nm = r.kbd_enumerateActions(sec, i)
    if not id or id == 0 then break end
    if nm == "FX: Show last focused FX embedded UI in MCP" then act.mcp = id end
    if nm == "FX: Show last focused FX embedded UI in TCP" then act.tcp = id end
  end
  return act
end

-- The plugin goes where `want` says (the WAK bits: 0 nowhere, 1 the track panel, 2 the mixer, 3 both): with REAPER's
-- own two actions when it is the focused one, else through the WAK line in the track's saved text. BOTH is the saved
-- text's alone: REAPER's actions and menus put a plugin in one panel OR the other (wiki 6.15), so 3 never fires them.
-- Only the paid plugins ask for 3 (DOCK.paid, below); the free plugins' row asks for 0, 1 or 2, as it always did.
function DOCK.place(tr, ti, pos, guid, want, label)
  r.Undo_BeginBlock()
  if want ~= 3 and r.GetTouchedOrFocusedFX then
    local rv, ftr, fitem, _, ffx = r.GetTouchedOrFocusedFX(1)
    if rv and ftr == ti and fitem == -1 and ffx == pos then
      local a = actions()
      for _ = 1, 2 do
        local c = (wak2(tr, guid) or 0) % 4
        if c == want then break end
        -- into the wanted panel, or out of the one it is in
        r.Main_OnCommand(want == 2 and a.mcp or want == 1 and a.tcp or (c % 2 == 1 and a.tcp or a.mcp), 0)
      end
    end
  end
  if (wak2(tr, guid) or 0) % 4 ~= want then set_wak2(tr, guid, want) end
  r.Undo_EndBlock(label, -1)
end

local function move(ti, pos, mode)
  local tr = ti == -1 and r.GetMasterTrack(0) or r.GetTrack(0, ti)
  if not tr or not is_seven(tr, pos) then return end
  -- the row is in the plugin's own (floating) window, so the plugin that asked has it open: a
  -- plugin that took its place before this ran (a tab switch, a move) is left alone (the outside
  -- review, round 2)
  if not r.TrackFX_GetOpen(tr, pos) then return end
  local guid = r.TrackFX_GetFXGUID(tr, pos)
  local cur = guid and wak2(tr, guid)
  if not cur then return end
  local want = mode == 1 and 2 or mode == 2 and 1 or 0
  if cur % 4 == want then return end
  DOCK.place(tr, ti, pos, guid, want,
             "ReaKit FX: embed " .. (mode == 1 and "in the mixer" or mode == 2 and "in the track panel" or "off"))
end

-- DOCK (mode 4): a double-click on one of the seven's names (rk_theme's rkth_dock_name; the user, 2026-10-03:
-- "swing i double click the logo it docks"). Its track and chain position become GUIDs for the ReaKit FX dock,
-- which takes it in, or pops it out when it is docked already; the dock is opened first when it is closed. The
-- request is written BEFORE the dock starts (its start leaves this one alone: it carries the time, and the dock
-- drops one older than 5 s). A track's own chain only (flags 0): the dock shows no take, input or container FX.
local function dock_request(ti, pos, fl)
  if fl ~= 0 then return end
  local tr
  if ti == -1 then tr = r.GetMasterTrack(0) elseif ti >= 0 then tr = r.GetTrack(0, ti) end
  if not tr or pos < 0 or pos >= r.TrackFX_GetCount(tr) then return end
  local fg = r.TrackFX_GetFXGUID(tr, pos)
  if not fg then return end
  local req = r.GetTrackGUID(tr) .. "|" .. fg .. "|" .. string.format("%.3f", r.time_precise())
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, pos, "fx_ident")
  local file = ok and (id:match("[^/\\]+$") or ""):lower() or ""
  -- a plugin the full dock holds is the full dock's to float (the Codex review, 2026-11-04: a Quezy there went to an
  -- empty Quezy tab)
  local held = r.time_precise() - (tonumber(r.GetExtState(DOCK_EXT, "alive")) or 0) < 1.0 and
               (("," .. r.GetExtState(DOCK_EXT, "held") .. ","):find("|" .. fg .. ",", 1, true)) ~= nil
  for _, t in ipairs(DOCK.tabs) do              -- the plugin's own tab, when it is up
    local x = DOCK_EXT .. "_" .. t[1]
    -- where the effect lives (the dock's gear, 2026-11-05: "route_<key>" in the full dock's ExtState; Quezy's own tab
    -- by default, every effect: the user 2026-11-05): its own tab, started first when it is closed (Gumbo's way); or
    -- the tab when it is up anyway. The request is written first (the tab's start leaves one younger than 5 s alone)
    -- (the self-audit, 2026-11-05) the full dock open with STRIP on gathers every effect whose tab is not pinned: the
    -- double-click goes there, not to a tab that would stand empty
    local route = r.GetExtState(DOCK_EXT, "route_" .. t[1])
    local gathered = r.GetExtState(DOCK_EXT, "strip") == "1" and r.time_precise() - (tonumber(r.GetExtState(DOCK_EXT, "alive")) or 0) < 1.0
                     and r.GetExtState(x, "pin") == ""
    local own = route ~= "dock" and not gathered
    if t[3] == file and not held and (own or (not gathered and r.time_precise() - (tonumber(r.GetExtState(x, "alive")) or 0) < 1.0)) then
      r.SetExtState(x, "show_req", req, false)
      DOCK.run("ReaKit FX - Dock " .. t[2] .. ".lua", x)
      return
    end
  end
  r.SetExtState(DOCK_EXT, "show_req", req, false)
  reopen_dock()                              -- returns at once when the dock is up
end

-- LONG VIEW (modes 5 and 6). REAPER sizes a strip by the plugin's @gfx shape, so a long strip is a second copy of the
-- plugin with a taller one, in a dot folder beside its own (Eon_JSFX/.tall/, made by the bundle's
-- .dev_tests/gk_tall_sync.py; REAPER's FX browser skips dot folders). The arrow on a GainKit's or a Filter's strip
-- asks: 5 = to the tall copy, 6 = back. The swap is the plugin's own saved block with its file pointed at the other
-- copy, loaded on a temporary track and moved into place (TrackFX_CopyToTrack), the original and the temporary track
-- deleted, all one undo step. What the block holds comes along -- settings and saved state, automation and its items,
-- modulation, MIDI learn, the name, wet, bypass, pins, oversampling, the mixer mark -- with the GUID, while the other
-- plugins keep running (rewriting the track's chunk in place would silence the track for ~130 ms). The user presets of
-- the copy left behind are merged into the other's file by name (REAPER files them by the plugin's path), and an open
-- window keeps its size. In a mixer strip, the long swap also grows the strip's effect area so the effects under the
-- plugin keep their room, and the short swap shrinks it back (FIT, below).
local NL = "\n"
-- The plugins with a long view, by their FILE (the exact name, as is_gainkit): the name for the undo point, the tall
-- copy's @gfx height over the short one's (FIT counts what a squeezed tall face lacks; the heights must match the
-- bundle's .dev_tests/gk_tall_sync.py, which writes the tall copies, and EON Floatter's TALL_GFX_H), and the kind its
-- hand-over publishes (rk_handoff.jsfx-inc: kind * 100 + its state layout's version, the plugin's rk_ho_init).
-- Quezy (2026-10-31): its simple mode's strip is the tall copy; ho = 0, no hand-over (its state is far bigger than a
-- slot), so stop = true holds its swap while the song plays (a copy starting from rest would click) and does it at the stop.
-- Spice (2026-12-26): the tall copy is its strip with the filters' graph open. It lives in a memory of its own, so its
-- request, its hand-over's slots and the wait mark are there: seg, and the slots' own size (st cells, the plugin's
-- RKHO_STRIDE). add = what the tall face has more than the short one, per pixel of the strip's width: the
-- strip grows by that much, whatever room the short face had, and the upper part of the tall face stays as it was
-- (FIT.more); tall = the tall face's height per pixel of its width.
local LONG = { ["channeltool_reakit.jsfx"] = { name = "GainKit", k = 900 / 540, ho = 102 },
               ["filter_reakit.jsfx"]      = { name = "Filter",  k = 588 / 283, ho = 201 },
               ["quezy_reakit.jsfx"]       = { name = "Quezy",   k = 1944 / 534, ho = 0, stop = true, self = true },
               ["spice.jsfx"]              = { name = "Spice",   k = 1032 / 696, ho = 302, add = (1032 - 696) / 384, tall = 1032 / 384,
                                               seg = "ReaKitSpice", st = 2048, say = { "filters open", "filters shut" } } }
local function long_kind(tr, f)                 -- the file name whole (its folders cut off), case-folded, looked up
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, f, "fx_ident")
  return ok and LONG[(id:gsub("^.*[/\\]", "")):lower()] or nil
end
local function lines_of(s) local t = {}; for l in (s .. NL):gmatch("(.-)" .. NL) do t[#t + 1] = l end; return t end
local function esc(s) return (s:gsub("%p", "%%%0")) end
-- the plugin's block in a track chunk, by its GUID: from the line after the previous plugin's WAK (or the chain's head)
-- to its own WAK; j = its <JS line
local function fx_block(L, guid)
  local fi
  for i, l in ipairs(L) do if l:match("^%s*FXID%s+" .. esc(guid)) then fi = i; break end end
  if not fi then return end
  local i1
  for i = fi, #L do if L[i]:match("^%s*WAK%s") then i1 = i; break end end
  local j = fi
  while j > 1 and not L[j]:match("^%s*<JS%s") do j = j - 1 end
  if not i1 or not L[j]:match("^%s*<JS%s") then return end
  local i0 = j
  while i0 > 1 do
    local p = L[i0 - 1]
    if p:match("^%s*WAK%s") or p:match("^%s*DOCKED%s") or p:match("^%s*<FXCHAIN") or p:match("^%s*<CONTAINER")
       or p:match("^%s*SHOW%s") or p:match("^%s*LASTSEL%s") or p:match("^%s*CONTAINER_CFG") or p:match("^%s*>%s*$") then break end
    i0 = i0 - 1
  end
  return i0, i1, j
end
local function js_path(line)
  local rest = line:match("^%s*<JS%s+(.*)$") or ""
  return rest:match('^"([^"]*)"') or rest:match("^(%S+)")
end
local function set_js_path(line, newpath)
  local head, rest = line:match("^(%s*<JS%s+)(.*)$")
  local after = rest:match('^"[^"]*"(.*)$') or rest:match("^%S+(.*)$") or ""
  return head .. '"' .. newpath .. '"' .. after
end
-- the other copy, spelled as the <JS line spells this one: <dir>/FX/<file> <-> <dir>/.tall/<file>; nil when the
-- plugin is already the copy asked for
local function other_copy(path, to_tall)
  local dir, file = path:match("^(.-)([^/\\]+)$")
  local up, sub, sep = (dir or ""):match("^(.-)([^/\\]+)([/\\])$")
  if not sub then return nil end
  if (sub:lower() == ".tall") == to_tall then return nil end
  return up .. (to_tall and ".tall" or "FX") .. sep .. file
end
local function js_file(path)                  -- a <JS path on disk: relative to Effects unless it is absolute
  if path:match("^%a:[/\\]") or path:match("^[/\\]") then return path end
  return RES .. "/Effects/" .. path
end
-- the address of the plugin with this GUID whose file ends with this path (a copy and its swap share the GUID while
-- both are on the track; no path: any file); containers searched
local function find_fx(tr, guid, path)
  local tail, hit = path and path:gsub("\\", "/"):lower(), nil
  local function walk(f)
    if hit then return end
    if r.TrackFX_GetFXGUID(tr, f) == guid then
      local ok, id = r.TrackFX_GetNamedConfigParm(tr, f, "fx_ident")
      id = ok and id:gsub("\\", "/"):lower() or ""
      if not tail or id:sub(-#tail) == tail then hit = f; return end
    end
    local ok, n = r.TrackFX_GetNamedConfigParm(tr, f, "container_count")
    if ok then
      for i = 0, (tonumber(n) or 0) - 1 do
        local ok2, c = r.TrackFX_GetNamedConfigParm(tr, f, "container_item." .. i)
        if ok2 and tonumber(c) then walk(tonumber(c)) end
      end
    end
  end
  for f = 0, r.TrackFX_GetCount(tr) - 1 do walk(f) end
  return hit
end
-- A user preset file (REAPER's ini: [General] with NbPresets=, then [Preset0] .. with Data= / Len= / Name=): its
-- [General] lines and its presets in order; nil when there is none. In order BY NUMBER: REAPER writes the sections
-- sorted as text ([Preset0], [Preset1], [Preset10], [Preset11], [Preset2] ..) and lists them by number, so a file of
-- eleven or more read in file order came out shuffled in the other copy's list (GainKit's 13 with its LOOK presets,
-- 2026-10-09: the long view listed Init, Pad -6 dB, Headphone cue, Master, Default look, Pad -12 dB ..).
local function read_presets(p)
  local txt = p and p ~= "" and slurp(p)
  if not txt then return nil end
  local gen, list, cur = {}, {}, nil
  for line in (txt .. "\n"):gmatch("(.-)\r?\n") do
    local s = line:match("^%[(.-)%]%s*$")
    if s then
      cur = s == "General" and "general" or nil
      if s:match("^Preset%d+$") then cur = { lines = {}, n = tonumber(s:match("%d+")) }; list[#list + 1] = cur end
    elseif line:match("%S") then
      if cur == "general" then gen[#gen + 1] = line
      elseif cur then
        cur.lines[#cur.lines + 1] = line
        cur.name = line:match("^Name=(.*)$") or cur.name
      end
    end
  end
  table.sort(list, function(a, b) return a.n < b.n end)
  return gen, list
end
-- every preset of from_file that to_file has no preset of that name for, added to it (written beside and moved in)
local function merge_presets(from_file, to_file)
  if not to_file or to_file == "" or from_file == to_file then return end
  local sgen, src = read_presets(from_file)
  if not src or #src == 0 then return end
  local gen, dst = read_presets(to_file)
  gen, dst = gen or sgen, dst or {}           -- a file not there yet takes the other's [General] (its import stamp)
  local have, added = {}, 0
  for _, p in ipairs(dst) do if p.name then have[p.name] = true end end
  for _, p in ipairs(src) do
    if p.name and not have[p.name] then dst[#dst + 1] = p; have[p.name] = true; added = added + 1 end
  end
  if added == 0 then return end
  local out = { "[General]" }
  for _, l in ipairs(gen) do if not l:match("^NbPresets=") then out[#out + 1] = l end end
  out[#out + 1] = "NbPresets=" .. #dst
  for i, p in ipairs(dst) do
    out[#out + 1] = ""
    out[#out + 1] = ("[Preset%d]"):format(i - 1)
    for _, l in ipairs(p.lines) do out[#out + 1] = l end
  end
  replace_file(to_file, table.concat(out, "\r\n") .. "\r\n")
end
-- REAPER is writing automation on this track: playing or recording (not paused) with the track, or the global
-- override, in Touch, Write, Latch or Latch Preview. A swap then waits for the transport to stop: done while Write
-- wrote, the gain's envelope kept the OLD values for ~0.3 s from the swap on (gk_long_run.py case H, 2026-10-08).
local function playing()                     -- playing or recording, not paused
  local ps = r.GetPlayState()
  return ps & 5 ~= 0 and ps & 2 == 0
end
local function writing(tr)
  local ps = r.GetPlayState()
  if ps & 5 == 0 or ps & 2 == 2 then return false end
  local m = r.GetGlobalAutomationOverride and r.GetGlobalAutomationOverride() or -1
  if m < 0 then m = r.GetMediaTrackInfo_Value(tr, "I_AUTOMODE") end
  return m >= 2 and m <= 5
end
-- The strip's room. A strip's effect area has a fixed height and its embedded faces fill it from the top, so a tall
-- copy would leave the effects under it only what was left. Around a long swap of a GainKit or a Filter shown in a
-- mixer strip on screen, that strip's effect area grows by the room the effects under it lost (F_MCP_FXSEND_SCALE, the
-- strip's own share for effects and sends: its fader gets that much shorter); the short swap puts the old value back, unless it
-- was changed since. All of it from REAPER's own map, never a theme's numbers: the strip windows (REAPERMCPDisplay)
-- and the strip by GetTrackFromPoint, as the ReaKit FX dock's SLOT finds them, then GetThingFromPoint down its middle
-- ("mcp.fxembed N" a face, "mcp.fxlist N fx:N" an effect's row; "mcp.fxlist N" alone is an empty slot), after a
-- forced repaint that lays the mixer out inside this tick. One trial step gives the px per unit, the value is set and
-- checked (one more step if short). The old and the set value ride in the track's P_EXT, inside the swap's undo
-- point, so an undo, a save and a reopen keep them with the strip. The strip's own value comes back only when no
-- tall copy is left in its chain: a second long plugin on it (GainKit or Filter) grows it further and keeps the first
-- old value; a long one deleted or moved away is noticed within a second (FIT.sweep; a frozen track waits for its
-- unfreeze). Sandbox: the bundle's .dev_tests/rk_vu_audit/gk_fxarea_run.py (REAPER's layout, box plugins), gk_fit_run.py
-- (this script, GainKit and a plugin under it) and fl_long_run.py (the Filter's).
local FIT = { KEY = "P_EXT:EON_GK_LONG_FIT", t = 0 }
function FIT.ok()
  return r.JS_Window_ArrayAllChild and r.JS_Window_ListAllTop and r.JS_Window_Update and r.JS_Window_InvalidateRect
     and r.GetThingFromPoint and r.GetTrackFromPoint and r.new_array and true or false
end
function FIT.displays()                         -- the mixer's strip windows on screen (docked: under the main window;
  local main = r.GetMainHwnd()                  -- floating: under a top-level window the main window owns)
  local roots, out = { main }, {}
  local _, tops = r.JS_Window_ListAllTop()
  for a in (tops or ""):gmatch("[^,]+") do
    local h = r.JS_Window_HandleFromAddress(tonumber(a))
    if h and h ~= main and r.JS_Window_IsVisible(h) and r.JS_Window_GetRelated(h, "OWNER") == main then roots[#roots + 1] = h end
  end
  for _, root in ipairs(roots) do
    local arr = r.new_array({}, 512)
    local got = r.JS_Window_ArrayAllChild(root, arr)        -- too small: a NEGATIVE count and nothing filled
    if got and got < 0 then arr = r.new_array({}, -got + 16); r.JS_Window_ArrayAllChild(root, arr) end
    for _, ad in ipairs(arr.table()) do
      local c = ad ~= 0 and r.JS_Window_HandleFromAddress(ad)
      if c and r.JS_Window_GetClassName(c) == "REAPERMCPDisplay" and r.JS_Window_IsVisible(c) then
        local _, L, T, R, B = r.JS_Window_GetRect(c)
        if R - L > 40 and B - T > 80 then out[#out + 1] = { h = c, L = L, T = T, R = R, B = B } end
      end
    end
  end
  return out
end
-- the track's strip, laid out now: its effect list down the strip's middle -- emb[N] / row[N] the px of effect N's
-- face / rows, bot the list's last pixel (screen y); nil when the mixer does not show the strip
function FIT.list(tr)
  if r.GetToggleCommandState(40078) ~= 1 then return end
  local ds = FIT.displays()
  for _, d in ipairs(ds) do r.JS_Window_InvalidateRect(d.h, 0, 0, d.R - d.L, d.B - d.T, true); r.JS_Window_Update(d.h) end
  for _, d in ipairs(ds) do
    -- a row the strip answers on: a track's fader row; the master's strip (its own window, titled "master") answers
    -- nothing across its meter, only higher up (measured 2026-10-08, gk_fit_master_probe.lua)
    for _, f in ipairs({ 0.72, 0.5, 0.9, 0.25, 0.1 }) do
      local y, x0, x1 = d.T + math.floor((d.B - d.T) * f), nil, nil
      for x = d.L + 1, d.R - 1, 2 do if r.GetTrackFromPoint(x, y) == tr then x0 = x0 or x; x1 = x end end
      if x0 then
        local x, L, past = math.floor((x0 + x1) / 2), { emb = {}, row = {}, at = {}, x0 = x0, x1 = x1 }, 0
        for yy = d.T, d.B do
          local t, info = r.GetThingFromPoint(x, yy)
          info = t == tr and info or ""
          local n = info:match("^mcp%.fxembed (%d+)")
          local m = info:match("^mcp%.fxlist (%d+) fx:")
          if n then L.emb[tonumber(n)] = (L.emb[tonumber(n)] or 0) + 1; L.at[tonumber(n)] = L.at[tonumber(n)] or yy end
          if m then L.row[tonumber(m)] = (L.row[tonumber(m)] or 0) + 1 end
          if info:find("^mcp%.fxembed") or info:find("^mcp%.fxlist") then L.bot, past = yy, 0; L.top = L.top or yy
          elseif L.bot then past = past + 1; if past > 60 then break end end
        end
        return L.bot and L or nil
      end
    end
  end
end
function FIT.under(L, k)                        -- the px the effects after effect k have in the list
  local s = 0
  for i, h in pairs(L.emb) do if i > k then s = s + h end end
  for i, h in pairs(L.row) do if i > k then s = s + h end end
  return s
end
function FIT.set(tr, v) r.SetMediaTrackInfo_Value(tr, "F_MCP_FXSEND_SCALE", v); r.TrackList_AdjustWindows(false) end
-- the width of effect k's face in the strip L was read from
function FIT.width(tr, L, k)
  local w = 0
  if not L.at[k] then return w end              -- not in the list (scrolled away, no room)
  for x = L.x0 - 2, L.x1 + 2 do
    local t, info = r.GetThingFromPoint(x, L.at[k])
    if t == tr and (info or ""):match("^mcp%.fxembed (%d+)") == tostring(k) then w = w + 1 end
  end
  return w
end
-- Spice's way (its kind's add and tall): face k gets the room it had and w * add px more, so its upper part stays where
-- it was; the effects under it keep theirs. First from the sends' part of the area where the track has no sends (REAPER
-- keeps half of it empty: F_MCP_SENDRGN_SCALE), then from the fader. FIT.guess sets both by the list's own height, while
-- the screen is held for the swap, so the tall face comes in with its room there; FIT.more then reads the strip and puts
-- right what is off. Not enough for the face to open its lower part (1.65 of its width, as the plugin has it): all as it
-- was, it shows the graph in the room it has.
function FIT.guess(tr, k, L, w, kind)
  local v0, s0 = r.GetMediaTrackInfo_Value(tr, "F_MCP_FXSEND_SCALE"), r.GetMediaTrackInfo_Value(tr, "F_MCP_SENDRGN_SCALE")
  local h, more = L.bot - L.top + 1, w * kind.add
  if L.emb[k] >= math.floor(w * (kind.tall - kind.add)) - 1 then    -- the short face at its full height: what is empty under it counts
    more = math.floor(w * (kind.tall + 0.23)) - L.emb[k] - (h - FIT.under(L, -1))    -- and an empty row, or the list gets a scroll bar
  end
  local v, s = v0, s0
  if more > 0 then
    if s0 > 0 and r.GetTrackNumSends(tr, 0) == 0 and r.GetTrackNumSends(tr, 1) == 0 then
      local all = h / math.max(0.05, 1 - s0)
      s = math.max(0, s0 - more / all); more = more - (s0 - s) * all; h = h + (s0 - s) * all
    end
    if more > 0.5 then v = math.min(1, v0 * (1 + more / h)) end
    r.SetMediaTrackInfo_Value(tr, "F_MCP_SENDRGN_SCALE", s); r.SetMediaTrackInfo_Value(tr, "F_MCP_FXSEND_SCALE", v)
  end
  return { { "F_MCP_SENDRGN_SCALE", s0, s }, { "F_MCP_FXSEND_SCALE", v0, v } }
end
function FIT.more(tr, k, before, w, kind, rec)
  r.TrackList_AdjustWindows(false)
  local L = FIT.list(tr)
  if not L then L = { emb = {} } end
  local want, spare = math.min(math.floor(before.emb[k] + w * kind.add + 0.5), math.floor(w * kind.tall)), 0.45 * w
  local function need(L)
    local n = want - (L.emb[k] or 0) + FIT.under(before, k) - FIT.under(L, k)
    return n <= 0 and FIT.width(tr, L, k) < w and 4 or n        -- a face a few px short of its room gets a scroll bar, and is narrower
  end
  local no_sends = r.GetTrackNumSends(tr, 0) == 0 and r.GetTrackNumSends(tr, 1) == 0
  for _, c in ipairs(L.bot and rec or {}) do
    local key, v = c[1], c[3]
    local sends = key == "F_MCP_SENDRGN_SCALE"
    local lim = sends and 0 or 1
    local h = L.bot - L.top + 1                                  -- the effects' list now: (1 - sends' part) of the area
    local per = sends and -h / math.max(0.05, 1 - v) or h / math.max(0.05, v)       -- so px per unit, to begin with
    if not sends or no_sends then
      for _ = 1, 5 do
        -- a little too much is fine (the graph takes it): REAPER drops a small sends' part whole, there is no in between
        local n = need(L)
        if n <= 0 and n >= -spare or (n > 0 and v == lim) then break end
        local x = math.max(0, math.min(1, v + n / per))
        if math.abs(x - v) < 1e-4 then break end
        r.SetMediaTrackInfo_Value(tr, key, x); r.TrackList_AdjustWindows(false)
        local T = FIT.list(tr)
        if not T then break end
        if math.abs(T.bot - L.bot) > 2 then per = (T.bot - L.bot) / (x - v) end
        v, L = x, T
      end
    end
    c[3] = v
  end
  if (L.emb[k] or 0) < 1.65 * w then
    for _, c in ipairs(rec) do r.SetMediaTrackInfo_Value(tr, c[1], c[2]) end
    r.TrackList_AdjustWindows(false)
    return
  end
  local old, set, os, ss = FIT.rec(tr)                          -- grown already by another long plugin (as FIT.grow)
  local s, f = rec[1], rec[2]
  if not (old and math.abs(f[2] - set) < 1e-4) then old = f[2] end
  if not (os and math.abs(s[2] - ss) < 1e-4) then os = s[2] end
  r.GetSetMediaTrackInfo_String(tr, FIT.KEY, ("%.6f %.6f %.6f %.6f"):format(old, f[3], os, s[3]), true)
end
-- after a long swap: grow the strip's area until the effects after effect k have the room they had (before = FIT.list
-- then); the old and the set value kept in the track's P_EXT. tall_k: the tall copy's @gfx height over the short one's
-- (LONG's k: GainKit 900 / 540, the Filter 588 / 283)
-- self (Quezy, 2026-10-31): the tall face's OWN height counts too, so a strip with nothing under it grows as well (the
-- user's mixer: Quezy alone on its strip, the swap done, the face squeezed back into the old room, no knobs); and the
-- room it gets is kept even when the strip cannot give all of it (its knob column needs about 190 px, not all 258)
function FIT.grow(tr, k, before, tall_k, self)
  local now = FIT.list(tr)
  if not now then return end
  local nat = math.floor((before.emb[k] or 0) * (tall_k or 900 / 540) + 0.5)
  local function lacks(L) return math.max(0, nat - (L.emb[k] or 0) - 2) end
  local function miss(L)
    local m = FIT.under(before, k) - FIT.under(L, k)
    if self then m = math.max(0, m) + lacks(L) end
    return m
  end
  local need = miss(now)
  if need <= 1 then return end
  local s0 = r.GetMediaTrackInfo_Value(tr, "F_MCP_FXSEND_SCALE")
  local trial = math.min(1, s0 + 0.1)
  if trial - s0 < 0.005 then return end
  FIT.set(tr, trial)
  local t2 = FIT.list(tr)
  local per = t2 and (t2.bot - now.bot) / (trial - s0) or 0
  if per < 20 then FIT.set(tr, s0); return end              -- this theme does not grow the list with it: as it was
  -- the tall face itself squeezed (another tall face above it on the strip) takes the first of any new room: its full
  -- height is the short face's times tall_k (the two copies' @gfx), so count what it lacks too (without it, two long
  -- plugins on one strip stopped short and were put back); self has it in miss() already
  local want, cur, short = math.min(1, s0 + (need + (self and 0 or lacks(now))) / per), s0, need
  for _ = 1, 3 do                                            -- set, read back, and up to two more steps if short
    FIT.set(tr, want); cur = want
    local t3 = FIT.list(tr)
    if not t3 then short = need; break end
    short = miss(t3)
    if short <= 1 or want >= 1 then break end
    want = math.min(1, want + (short + (self and 0 or lacks(t3))) / per)
  end
  -- all of the room or none: a strip that cannot grow that far (the master's, its meter keeps the height: 2026-10-08)
  -- keeps its fader and the squeeze, as it was
  if short > 2 and not self then FIT.set(tr, s0); return end
  local old, set, os, ss = FIT.rec(tr)                       -- grown already by another long plugin, and not changed
  if not (old and math.abs(s0 - set) < 1e-4) then old = s0 end   -- since: the strip's own value stays the one to restore
  local sends = os and ss and (" %.6f %.6f"):format(os, ss) or ""   -- Spice's filters open on the same strip: its two stay
  r.GetSetMediaTrackInfo_String(tr, FIT.KEY, ("%.6f %.6f"):format(old, cur) .. sends, true)
end
function FIT.rec(tr)                            -- the record: the strip's own value and the one set, or nil
  local ok, v = r.GetSetMediaTrackInfo_String(tr, FIT.KEY, "", false)
  local o, s, more = (ok and v or ""):match("^(%S+) (%S+)(.*)$")
  local os, ss = (more or ""):match("^ (%S+) (%S+)$")            -- the sends' part of it, where FIT.more changed that too
  if tonumber(o) and tonumber(s) then return tonumber(o), tonumber(s), tonumber(os), tonumber(ss) end
end
function FIT.tall_left(tr)                      -- a tall copy still in the chain (top level: only those grow a strip)
  for f = 0, r.TrackFX_GetCount(tr) - 1 do
    local ok, id = r.TrackFX_GetNamedConfigParm(tr, f, "fx_ident")
    if ok and id:gsub("\\", "/"):lower():find("/.tall/", 1, true) then return true end
  end
  return false
end
-- after a short swap (or a long plugin gone): the strip's own value back once no tall copy is left in its chain,
-- unless the strip's share was changed since it was set; the record removed then either way
function FIT.back(tr)
  local ok, v = r.GetSetMediaTrackInfo_String(tr, FIT.KEY, "", false)
  if not ok or v == "" or FIT.tall_left(tr) then return end
  local s0, set, os, ss = FIT.rec(tr)
  if os and ss and math.abs(r.GetMediaTrackInfo_Value(tr, "F_MCP_SENDRGN_SCALE") - ss) < 1e-4 then r.SetMediaTrackInfo_Value(tr, "F_MCP_SENDRGN_SCALE", os) end
  if s0 and math.abs(r.GetMediaTrackInfo_Value(tr, "F_MCP_FXSEND_SCALE") - set) < 1e-4 then FIT.set(tr, s0) end
  r.GetSetMediaTrackInfo_String(tr, FIT.KEY, "", true)
end
-- once a second: a strip still grown whose long plugin was deleted or moved to another track gets its value back.
-- No undo point of its own. REAPER's undo puts back only what the undone step changed, so an undo of the delete
-- brings the long plugin back on a strip at its own value with no record (consistent: it squeezes as with the mixer
-- shut until its next long swap; measured 2026-10-08, gk_fit_sweep_probe.lua S2)
function FIT.sweep()
  for i = -1, r.CountTracks(0) - 1 do
    local tr = i < 0 and r.GetMasterTrack(0) or r.GetTrack(0, i)
    local ok, v = r.GetSetMediaTrackInfo_String(tr, FIT.KEY, "", false)
    if ok and v ~= "" and not FIT.tall_left(tr) then
      local _, ch = r.GetTrackStateChunk(tr, "", false)      -- a frozen track keeps its plugins aside: not gone
      if not (ch or ""):find("\n%s*<FREEZE") then FIT.back(tr) end
    end
  end
end
local pend = {}                                -- the swaps that wait, by plugin GUID: { tg = its track's GUID, to_tall }
-- The seamless hand-over (rk_handoff.jsfx-inc): a new copy starts from rest, so a swap would click whenever the
-- plugin's cuts or gain are set. The plugin, armed by the swap's own request, writes its DSP state at the end of each
-- audio block into a slot of the EON_RKFX_HANDOFF band; the new copy takes it over at its first block, which follows
-- the old copy's last one exactly. So the swap waits until the slot is fresh: up to HO.WAIT (an engine that runs no
-- blocks publishes nothing; then the swap is done without it).
local HO = { BASE = 31367680, N = 16, STRIDE = 96, WAIT = 0.3, wait = {} }   -- wait: by plugin GUID, { tg, to_tall, t0 }
-- the slot of a fresh publish of this kind at this placement, not taken over yet (a copy swapped in a moment ago leaves
-- its predecessor's slot taken: a second ask waits for its own; a slot reserved and not yet written reads -1), or nil.
-- Flags not compared: a request's are the plugin's own, and a take's FX never gets here. The swap writes its go into
-- the slot (+11) right before it moves the new copy in: only that slot can be taken over, so a plugin the user inserts
-- at the same place while a swap waits takes nothing.
function HO.ready(ti, pos, kind)
  local now = r.time_precise()
  for i = 0, HO.N - 1 do
    local s = HO.BASE + i * (kind.st or HO.STRIDE)
    if r.gmem_read(s) > 0 and r.gmem_read(s + 1) == kind.ho and r.gmem_read(s + 2) == ti and r.gmem_read(s + 3) == pos
       and r.gmem_read(s + 8) == 0 and math.abs(now - r.gmem_read(s + 6)) < 0.25 then return s end
  end
end
-- fn run in the memory the plugin of this kind reads (a paid one has its own: DOCK.away / home), and its answer
function HO.at(kind, fn)
  if not kind.seg then return fn() end
  DOCK.away(kind.seg)
  local v = fn()
  DOCK.home()
  return v
end
local function swap_length(ti, pos, fl, to_tall)
  if fl % 2 == 1 then return end                                   -- a take's FX: not a strip
  local tr
  if ti == -1 then tr = r.GetMasterTrack(0) elseif ti >= 0 then tr = r.GetTrack(0, ti) end
  local kind = tr and long_kind(tr, pos)                           -- GainKit or the Filter (LONG), by its file
  if not kind then return end
  local guid = r.TrackFX_GetFXGUID(tr, pos)
  if guid and (writing(tr) or (kind.stop and playing())) then       -- after the transport stops (pend_tick)
    pend[guid] = { tg = r.GetTrackGUID(tr), to_tall = to_tall, stop = kind.stop, kind = kind }
    HO.wait[guid] = nil
    HO.at(kind, function() r.gmem_write(EMB + 4, 1) end)
    return
  end
  local hos = guid and kind.ho > 0 and HO.at(kind, function() return HO.ready(ti, pos, kind) end)  -- the hand-over: its state published first (HO.tick)
  if guid and not hos and kind.ho > 0 then
    local w = HO.wait[guid]
    if not w then HO.wait[guid] = { tg = r.GetTrackGUID(tr), to_tall = to_tall, t0 = r.time_precise() }; return end
    if r.time_precise() - w.t0 < HO.WAIT then return end
  end
  if guid then HO.wait[guid] = nil end
  local ok, ch = r.GetTrackStateChunk(tr, "", false)
  if not guid or not ok or not ch then return end
  local L = lines_of(ch)
  local i0, i1, j = fx_block(L, guid)
  if not j then return end
  local path = js_path(L[j])
  local other = path and other_copy(path, to_tall)
  if not other or not r.file_exists(js_file(other)) then return end
  local blk = {}
  for i = i0, i1 do blk[#blk + 1] = (i == j) and set_js_path(L[i], other) or L[i] end
  local presets_from = r.TrackFX_GetUserPresetFilename(tr, pos, "")
  local rect                                                       -- an open window keeps its size
  local hw = r.TrackFX_GetOpen(tr, pos) and r.TrackFX_GetFloatingWindow(tr, pos)
  if hw and r.JS_Window_GetRect then
    local okr, wl, wt, wr, wb = r.JS_Window_GetRect(hw)
    if okr then rect = { wl, wt, wr - wl, wb - wt } end
  end
  local before = to_tall and FIT.ok() and FIT.list(tr) or nil     -- the strip as it is: the plugin's face in it, on screen
  if before and not before.emb[pos] then before = nil end
  local fw = before and kind.add and FIT.width(tr, before, pos)
  if fw and fw < 20 then before, fw = nil, nil end
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local n = r.CountTracks(0)
  r.InsertTrackAtIndex(n, false)
  local tmp, new = r.GetTrack(0, n), nil
  if tmp and r.SetTrackStateChunk(tmp, "<TRACK" .. NL .. "NAME __gainkit_swap" .. NL .. "<FXCHAIN" .. NL .. "SHOW 0" .. NL ..
       "LASTSEL 0" .. NL .. "DOCKED 0" .. NL .. table.concat(blk, NL) .. NL .. ">" .. NL .. ">", false)
     and r.TrackFX_GetCount(tmp) == 1 then
    -- the go: this swap's new copy may take that slot over (only within 0.25 s of it). Written HERE, once the copy is
    -- built on the temporary track: loading and compiling it takes ~0.33 s, so a go written before was stale on arrival
    -- a copy that delays the sound (HQ) tells REAPER so in its first block: let it run that one on the hidden track, or
    -- the first block it plays here is lined up as if it had no delay (measured: .dev_tests/spice_v2/swap_rig.py)
    local function pdc(t, f) local okp, v = r.TrackFX_GetNamedConfigParm(t, f, "pdc"); return okp and tonumber(v) or 0 end
    local lag, t0 = pdc(tr, pos), r.time_precise()
    while hos and lag > 0 and pdc(tmp, 0) ~= lag and r.time_precise() - t0 < 0.15 do end
    if hos or kind.seg then HO.at(kind, function()
      if hos then r.gmem_write(hos + 11, r.time_precise()) end
      if kind.seg then r.gmem_write(EMB + 6, r.time_precise()) end     -- Spice: a strip that starts now was put in, not opened with a project
    end) end
    r.TrackFX_CopyToTrack(tmp, 0, tr, pos, true)
    new = find_fx(tr, guid, other)
    local old = new and find_fx(tr, guid, path)
    if old then r.TrackFX_Delete(tr, old); new = find_fx(tr, guid, other) end
  end
  if tmp then r.DeleteTrack(tmp) end
  local room = new and fw and FIT.guess(tr, pos, before, fw, kind)
  if new and not to_tall and kind.add then FIT.back(tr) end         -- before anything is drawn: the short face never shows in the long one's room
  r.PreventUIRefresh(-1)
  if new and to_tall and before and fw then FIT.more(tr, new, before, fw, kind, room)
  elseif new and to_tall and before then FIT.grow(tr, new, before, kind.k, kind.self)   -- the strip's room, in the same undo point
  elseif new and not to_tall then FIT.back(tr) end
  r.Undo_EndBlock(kind.name .. ": " .. (kind.say or { "long view", "short view" })[to_tall and 1 or 2], -1)
  if not new then return end
  merge_presets(presets_from, r.TrackFX_GetUserPresetFilename(tr, new, ""))
  if rect then
    local nhw = r.TrackFX_GetFloatingWindow(tr, new)
    if nhw then r.JS_Window_SetPosition(nhw, rect[1], rect[2], rect[3], rect[4]) end
  end
end
-- the swaps that waited: each done once REAPER stops writing on its track, wherever the plugin is then (by its GUID:
-- a track or a plugin moved meanwhile is followed; one deleted drops its swap). +4 stays 1 while any waits, which keeps
-- the arrow that asked lit.
local function pend_tick()
  if next(pend) == nil then return end
  local was = {}
  for _, p in pairs(pend) do was[p.kind.seg or ""] = p.kind end
  for fg, p in pairs(pend) do
    local tr
    for i = -1, r.CountTracks(0) - 1 do
      local t = i < 0 and r.GetMasterTrack(0) or r.GetTrack(0, i)
      if r.GetTrackGUID(t) == p.tg then tr = t; break end
    end
    if not tr or not (writing(tr) or (p.stop and playing())) then
      pend[fg] = nil
      local pos = tr and find_fx(tr, fg)
      if pos then swap_length(tr == r.GetMasterTrack(0) and -1 or r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") - 1, pos, 0, p.to_tall) end
    end
  end
  for _, p in pairs(pend) do was[p.kind.seg or ""] = nil end
  for _, kind in pairs(was) do HO.at(kind, function() r.gmem_write(EMB + 4, 0) end) end   -- none waits in that memory any more
end
-- the swaps that wait for the hand-over's publish: asked again every tick, wherever the plugin is (by its GUID; one
-- deleted drops its swap); swap_length does it once the state is published, or HO.WAIT after the ask without it
function HO.tick()
  if next(HO.wait) == nil then return end
  for fg, w in pairs(HO.wait) do
    local tr
    for i = -1, r.CountTracks(0) - 1 do
      local t = i < 0 and r.GetMasterTrack(0) or r.GetTrack(0, i)
      if r.GetTrackGUID(t) == w.tg then tr = t; break end
    end
    local pos = tr and find_fx(tr, fg)
    if not pos then HO.wait[fg] = nil
    else swap_length(tr == r.GetMasterTrack(0) and -1 or r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") - 1, pos, 0, w.to_tall) end
  end
end

-- A copy of the seven at a path REAPER has no [defcfg] line for yet opens un-embedded. The start-up action set the
-- lines ONCE (its embed_defaults flag), for the paths it saw then; a reinstall or a moved folder later gives new
-- path names, and those never got the default (found 2026-10-07 on the user's machine: lines for an older folder
-- layout, none for the paths in use). So at every start each path of the seven that has not been seen before gets the
-- place the others already have (the first one with a line), MCP when none has one, and is remembered as seen
-- (ExtState embed_filled): a line the user later changes or removes stays as they left it.
do
  local function fill_new_paths()
    local list = six_paths()
    if #list == 0 then return end
    local seen = r.GetExtState("EON_ReaKitFX", "embed_filled")
    local function enc(p) return (p:gsub("%%", "%%25"):gsub("|", "%%7C")) end   -- a "|" in a Linux / macOS path
    local fresh = {}                                   -- must not make two paths one (outside review D, 2026-10-07)
    for _, p in ipairs(list) do if not seen:find("|" .. enc(p) .. "|", 1, true) then fresh[#fresh + 1] = p end end
    if #fresh == 0 then return end
    local function defcfg(txt)                         -- the first [defcfg]'s lines: REAPER reads that one only
      if txt:sub(1, 3) == "\239\187\191" then txt = txt:sub(4) end
      local has, in_def = {}, false
      for line in (txt .. "\n"):gmatch("(.-)\r?\n") do
        local s = line:match("^%[(.-)%]%s*$")
        if s then
          if in_def then break end
          in_def = (s == "defcfg")
        elseif in_def then
          local k, v = line:match("^(.-)=(%-?%d+)%s*$")
          if k then has[k] = tonumber(v) or 0 end
        end
      end
      return has
    end
    local txt = read_opt(OPT)
    if not txt then return end                         -- locked for a moment: the next start tries again
    local has = defcfg(txt)
    local mode = 1                                     -- MCP when none of the seven has a line yet
    for _, p in ipairs(list) do if has[p] then mode = place_of(has[p]); break end end
    local missing = {}
    for _, p in ipairs(fresh) do if not has[p] then missing[#missing + 1] = p end end
    if #missing > 0 then write_default(missing, mode) end
    local after = defcfg(read_opt(OPT) or "")         -- remember a path only once its line is really there, in the
    for _, p in ipairs(fresh) do                       -- section REAPER reads (outside review D, 2026-10-07)
      if has[p] or mode == 3 or after[p] then seen = seen .. (seen == "" and "|" or "") .. enc(p) .. "|" end
    end
    r.SetExtState("EON_ReaKitFX", "embed_filled", seen, true)
  end
  fill_new_paths()
end

local served = r.gmem_read(EMB + 12)       -- a request older than this run is not ours to serve
-- FLOATTER (2026-12-15, the owner: "can our helper indicate to our plugins whether Floater has started or not? ...
-- a button that ... starts Floater"). +5 of the EMBED band tells every free plugin what rk_theme's FLOATTER bar
-- needs: 1 = EON Floatter runs, 2 = it runs but is switched off in its own panel, 3 = it is not running and can be
-- started from here, 4 = it is not found, 5 = the bar was closed for good (ExtState floatter_hint = "0"). Mode 7 =
-- START (as a person running the start action: Floatter's panel shows that it is on, then closes by itself), mode 8 =
-- the bar's x. Floatter is found as an action REAPER already knows, else where ReaPack puts it; it is only added to
-- the action list when it is started.
DOCK.fl = { look = -100 }
function DOCK.fl.find()
  local F = DOCK.fl
  local sec = r.SectionFromUniqueID(0)
  for i = 0, 100000 do
    local id, nm = r.kbd_enumerateActions(sec, i)
    if not id or id == 0 then break end
    if nm == "Script: EON_Floatter.lua" then F.cmd = id; return end
  end
  local sep = package.config:sub(1, 1)
  local res = r.GetResourcePath() .. sep .. "Scripts" .. sep
  for _, p in ipairs({ res .. "ReaKit FX" .. sep .. "EON Floatter" .. sep .. "EON_Floatter.lua",
                       res .. "ReaKit" .. sep .. "Floatter" .. sep .. "EON_Floatter.lua" }) do
    if r.file_exists(p) then F.path = p; return end
  end
end
function DOCK.fl.state(now)
  local F = DOCK.fl
  if now - (tonumber(r.GetExtState("EON_Floatter", "alive_t")) or 0) < 2.5 then
    return r.GetExtState("EON_Floatter", "enabled") ~= "0" and 1 or 2
  end
  if r.GetExtState("EON_ReaKitFX", "floatter_hint") == "0" then return 5 end
  if not (F.cmd or F.path) and now - F.look >= 30 then F.look = now; F.find() end
  return (F.cmd or F.path) and 3 or 4
end
function DOCK.fl.start(now)
  local F = DOCK.fl
  if DOCK.fl.state(now) ~= 3 then return end
  local c = F.cmd
  if not c and F.path then
    local ok, id = pcall(r.AddRemoveReaScript, true, 0, F.path, true)
    c = ok and id and id > 0 and id or nil
  end
  if not c then return end
  r.SetExtState("EON_Floatter", "launch_src", "setup:" .. r.time_precise(), false)
  r.Main_OnCommand(c, 0)
end
-- THE PAID PLUGINS' EMBED (2026-12-21, the owner, of REAPER's menu: "Can you add that to clicking? Because right now
-- it's one or the other", then: "this shoud be for paid plugins only"). REAPER shows a plugin's strip in the mixer OR
-- the track panel; only the track's saved text can say both (DOCK.place, want 3). A paid plugin keeps its own shared
-- memory, so Plus looks into it five times a second: its heartbeat (+0) so the plugin knows
-- somebody listens, and a request in the EMBED band's cells THERE: +8 what is asked (11 MCP, 12 TCP, 13 OFF, 9 BOTH,
-- 10 WHERE = change nothing, only say; 1 / 2 / 3 too, as Spice 1.0.0 asks them), +9 track, +10 chain position,
-- +11 flags, +12 the counter, bumped last.
-- Answered: +13 where that plugin's strip shows now (1 MCP, 2 TCP, 3 OFF, 9 BOTH; 0 = it was not found), then +2 the
-- counter. Only the file named here is moved, on a track's own chain or in a container on it, and only while its
-- window is open (the control is in the window; a plugin that took that place meanwhile is left alone, as in move).
-- This plugin only: no default for new copies is written. The free plugins cannot ask: their band's 9 moves only a file DOCK.paid.own names.
-- `row` (Grand Tour, 2026-12-24): that plugin ALSO has the THEME panel's EMBED row, whose requests (1..8) its own
-- helper answers in the same cells. There Plus serves 9..13 only and leaves every other request untouched, counter
-- and all: two scripts answering one request would each write +2. That helper also carries the FREE band's heartbeat
-- into +0 there, whatever Plus runs, so +0 cannot tell the word that THIS list listens: +14 does, in every paid
-- memory (the word reads +14; Spice 1.0.0 reads +0, which stays Plus's in a memory without a row).
-- `DOCK.paid.own` (SubPulse, 2026-12-26): a paid plugin that lives in Swing_Media_Transfer itself, beside the free
-- plugins (it reads the EON theme and the sample browser there). There is no other memory to look into: its word asks
-- in the free band's own cells, and embed_tick, which answers every request there, hands 9..13 to DOCK.paid.own_serve
-- before it writes the counter (the answer in +13 first, as in the tick below). +13 and +14 are nobody else's in that
-- memory (every reader and writer of the band grepped 2026-12-26). Many plugins share those cells, so the file name
-- decides, exactly as for a memory of one: a free plugin that asked 9 is answered 0 and left where it is. One counter
-- for all of them: a request written over before Plus saw it is never answered, and the word asks again by itself.
-- The clock in +14 there is stamped by the tick below, five times a second, and cleared at exit.
--
-- LOOKING INTO ANOTHER MEMORY, AND BACK (DOCK.away / DOCK.home, 2026-12-24; measured in a sandbox REAPER 7.86: a cell
-- written, the script attached elsewhere and back in the same pass, the cell read 0). REAPER keeps a shared memory only
-- while something is attached to it. In a project with none of the free plugins nothing else holds
-- Swing_Media_Transfer, so it was EMPTIED each time Plus attached elsewhere, five times a second: the heartbeat
-- (written once a second), the default, the served counter all read 0 until rewritten. Grand Tour's helper, which
-- only visits that memory, found no Plus most of the time and answered its THEME row's requests unserved (EON_Probe_
-- SpiceEmbed, mode gt_full: "the row asks ..."). So Plus takes the EMBED band along (16 cells) and puts it back when
-- it returns to an emptied memory. Nothing runs between the two (one thread), so no reader sees the gap. The rest of
-- that memory is read by plugins, and an attached plugin keeps it -- all but the PICKED LOOK (outside review,
-- 2026-12-26): between two projects no plugin is attached, and the theme, the knob styles, the meter face and NATIVE
-- lived on because this script stayed; the next new GainKit wears them. So those cells go along too (rk_theme's
-- 2649..2757). And with no paid plugin in the project this script does not leave at all (DOCK.paid.look).
DOCK.band = { { EMB, 16 }, { 2649, 109 } }
function DOCK.away(seg)
  for _, B in ipairs(DOCK.band) do for i = 0, B[2] - 1 do B[3 + i] = r.gmem_read(B[1] + i) end end
  r.gmem_attach(seg)
end
function DOCK.home()
  r.gmem_attach("Swing_Media_Transfer")
  local had = DOCK.band[1][3] or 0                 -- the heartbeat, never 0 while this script runs: 0 now = emptied
  if had == 0 or r.gmem_read(EMB) ~= 0 then return end
  for _, B in ipairs(DOCK.band) do for i = 0, B[2] - 1 do r.gmem_write(B[1] + i, B[3 + i]) end end
end
-- long = the long view's level this memory is told (+3, as the free band's): 9 = Spice's FILTERS (modes 5 and 6 there).
DOCK.paid = { t = -10, list = { { seg = "ReaKitSpice", file = "spice.jsfx", name = "Spice", long = 9 },
                                { seg = "ReaKitGrandTour", file = "grandtour_reakit.jsfx", name = "Grand Tour", row = true },
                                { seg = "ReaKitDelay", file = "delay_reakit.jsfx", name = "Skip" },
                                { seg = "ReaKitCompressor", file = "compressor_reakit.jsfx", name = "Prism Comp" },
                                { seg = "ReaKitNoteRepeat", file = "noterepeat_reakit.jsfx", name = "Note Repeat" } } }
for _, P in ipairs(DOCK.paid.list) do
  DOCK.away(P.seg); P.served = r.gmem_read(EMB + 12)         -- a request older than this run is not ours to serve
  DOCK.home()
end
-- A paid plugin's memory is looked into only once that plugin is in the project (P.here, then for as long as this script
-- runs): with none, nothing is attached elsewhere, no cell is written there, and this script is what it was before the
-- paid plugins. The project's chains are read when it changed (half a second apart at most), and every 5 s anyway.
function DOCK.paid.look(now)
  local D = DOCK.paid
  local c = tostring(r.EnumProjects(-1)) .. ":" .. r.GetProjectStateChangeCount(0)
  if now - (D.look_t or -10) < (c == D.look_c and 5 or 0.5) then return end
  D.look_t, D.look_c = now, c
  local by, any = {}, false
  for _, P in ipairs(D.list) do if not P.here then by[P.file], any = P, true end end
  if not any then return end
  local function walk(tr, f)
    local ok, id = r.TrackFX_GetNamedConfigParm(tr, f, "fx_ident")
    local P = ok and by[(id:match("[^/\\]+$") or ""):lower()]
    if P then P.here = true end
    local ok2, n = r.TrackFX_GetNamedConfigParm(tr, f, "container_count")
    for i = 0, (ok2 and tonumber(n) or 0) - 1 do
      local ok3, k = r.TrackFX_GetNamedConfigParm(tr, f, "container_item." .. i)
      if ok3 and tonumber(k) then walk(tr, tonumber(k)) end
    end
  end
  for i = -1, r.CountTracks(0) - 1 do
    local tr = i < 0 and r.GetMasterTrack(0) or r.GetTrack(0, i)
    for f = 0, r.TrackFX_GetCount(tr) - 1 do walk(tr, f) end
  end
end
DOCK.paid.own = { files = { ["subpulse_reakit.jsfx"] = "SubPulse" } }   -- the paid plugins in Swing_Media_Transfer itself
-- P is a row of the list (one file in a memory of its own) or DOCK.paid.own (its files, by name).
function DOCK.paid.serve(P, mode, ti, pos, fl)
  if fl ~= 0 and fl ~= 8 then return 0 end
  local tr
  if ti == -1 then tr = r.GetMasterTrack(0) elseif ti >= 0 then tr = r.GetTrack(0, ti) end
  if not tr then return 0 end
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, pos, "fx_ident")
  local file = ok and (id:match("[^/\\]+$") or ""):lower()                        -- the file name, exactly (as is_seven)
  local name = file and (P.files and P.files[file] or file == P.file and P.name)
  if not name then return 0 end
  local guid = r.TrackFX_GetFXGUID(tr, pos)
  local cur = guid and wak2(tr, guid)
  if not cur then return 0 end
  local want
  if mode > 10 then mode = mode - 10 end                                          -- 11 / 12 / 13 = 1 / 2 / 3
  if mode == 1 then want = 2 elseif mode == 2 then want = 1 elseif mode == 3 then want = 0 elseif mode == 9 then want = 3 end
  if want and cur % 4 ~= want and r.TrackFX_GetOpen(tr, pos) then
    DOCK.place(tr, ti, pos, guid, want, name .. ": embed " .. (want == 2 and "in the mixer" or want == 1 and
               "in the track panel" or want == 3 and "in the mixer and the track panel" or "off"))
    cur = wak2(tr, guid) or cur
  end
  local c = cur % 4
  if P.long then                                                                  -- the strip's other copy (LONG, swap_length)
    local tall = id:gsub("\\", "/"):lower():find("/.tall/", 1, true) ~= nil
    if mode == 5 or mode == 6 then
      if tall == (mode == 5) then return 0 end
      -- a taller strip only where the strip is the mixer's alone: a track panel's height is the track's
      if mode == 5 and c ~= 2 then return 0 end
      local ok2, ch = r.GetTrackStateChunk(tr, "", false)
      local L = ok2 and ch and lines_of(ch)
      local _, _, j = fx_block(L or {}, guid)
      local other = j and other_copy(js_path(L[j]) or "", mode == 5)
      if not other or not r.file_exists(js_file(other)) then return 0 end
      swap_length(ti, pos, fl, mode == 5)
      return mode
    end
    if tall and c ~= 2 and want then swap_length(ti, pos, fl, false) end           -- moved to the track panel: the short one
  end
  return c == 2 and 1 or c == 1 and 2 or c == 3 and 9 or 3
end
-- A request 9..13 in Swing_Media_Transfer's own band (embed_tick calls this, then writes the counter).
function DOCK.paid.own_serve(mode)
  r.gmem_write(EMB + 13, DOCK.paid.serve(DOCK.paid.own, mode, math.floor(r.gmem_read(EMB + 9) + 0.5),
                                         math.floor(r.gmem_read(EMB + 10) + 0.5), math.floor(r.gmem_read(EMB + 11) + 0.5)))
end
function DOCK.paid.tick(now)
  local D = DOCK.paid
  if now - D.t < 0.2 then return end
  D.t = now
  local clock = os.time()
  r.gmem_write(EMB + 14, clock)                    -- Swing_Media_Transfer's own paid plugins (DOCK.paid.own)
  D.look(now)
  for _, P in ipairs(D.list) do if P.here then
    local mode, ti, pos, fl
    DOCK.away(P.seg)
    if not P.row then r.gmem_write(EMB, os.time()) end
    r.gmem_write(EMB + 14, os.time())
    if P.long then r.gmem_write(EMB + 3, P.long) end
    local g = r.gmem_read(EMB + 12)
    if g ~= P.served then
      P.served = g
      mode, ti, pos, fl = math.floor(r.gmem_read(EMB + 8) + 0.5), math.floor(r.gmem_read(EMB + 9) + 0.5),
                          math.floor(r.gmem_read(EMB + 10) + 0.5), math.floor(r.gmem_read(EMB + 11) + 0.5)
      if P.row and mode < 9 then mode = nil end                  -- not asked of Plus: the row's helper answers it
    end
    DOCK.home()                                    -- back before anything else runs
    if mode then
      local at = D.serve(P, mode, ti, pos, fl)
      DOCK.away(P.seg)
      r.gmem_write(EMB + 13, at); r.gmem_write(EMB + 2, g)   -- the answer first, then the counter
      DOCK.home()
    end
  end end
end
local hb_last, def_t, paths = 0, -10, nil
local function embed_tick(now)
  local t = os.time()
  if t ~= hb_last then hb_last = t; r.gmem_write(EMB, t); r.gmem_write(EMB + 3, 8) end   -- +3: the long view served (7: GainKit's and the Filter's; 8: Quezy's too)
  if t ~= DOCK.fl.t then DOCK.fl.t = t; r.gmem_write(EMB + 5, DOCK.fl.state(now)) end      -- +5: EON Floatter, for the FLOATTER bar
  local g = r.gmem_read(EMB + 12)
  if g ~= served then
    served = g
    local mode = math.floor(r.gmem_read(EMB + 8) + 0.5)
    if mode >= 1 and mode <= 3 then
      local fl = math.floor(r.gmem_read(EMB + 11) + 0.5)
      if fl % 2 == 0 then move(math.floor(r.gmem_read(EMB + 9) + 0.5), math.floor(r.gmem_read(EMB + 10) + 0.5), mode) end
      paths = six_paths()
      write_default(paths, mode)
      def_t = now
      local d = read_default(paths); if d then r.gmem_write(EMB + 1, d) end   -- before the answer: no flicker
    elseif mode == 4 then
      dock_request(math.floor(r.gmem_read(EMB + 9) + 0.5), math.floor(r.gmem_read(EMB + 10) + 0.5),
                   math.floor(r.gmem_read(EMB + 11) + 0.5))
    elseif mode == 5 or mode == 6 then
      swap_length(math.floor(r.gmem_read(EMB + 9) + 0.5), math.floor(r.gmem_read(EMB + 10) + 0.5),
                  math.floor(r.gmem_read(EMB + 11) + 0.5), mode == 5)
    elseif mode == 7 then
      DOCK.fl.start(now)
    elseif mode == 8 then
      r.SetExtState("EON_ReaKitFX", "floatter_hint", "0", true)
      r.gmem_write(EMB + 5, DOCK.fl.state(now))           -- the bar goes at once, in every plugin
    elseif mode >= 9 and mode <= 13 then
      DOCK.paid.own_serve(mode)                           -- a paid plugin's word in this memory itself: +13, then +2
    end
    r.gmem_write(EMB + 2, g)
  end
  if now - def_t >= 5 then                  -- the default, again every 5 s (the FX browser can change it)
    def_t = now
    paths = paths or six_paths()
    local d = read_default(paths); if d then r.gmem_write(EMB + 1, d) end
  end
end

-- Past MAXT tracks a GainKit gets nothing from Plus (README: "serves the first 512 tracks"). Say so ONCE per project
-- per session, and only when a GainKit really sits past it; looked for at most every 10 s (outside audit 2026-10-07)
local over = { told = {}, t = -10 }
local function tick()
  local total = r.CountTracks(0)
  local n = math.min(total, MAXT)
  for i = 0, n - 1 do
    local tr = r.GetTrack(0, i)
    if has_gainkit(tr) then publish(i, tr) else clear(i) end
  end
  for i = n, MAXT - 1 do if last[i] then clear(i) end end
  local proj, now = tostring(r.EnumProjects(-1)), r.time_precise()
  if total > MAXT and not over.told[proj] and now - over.t >= 10 then
    over.t = now
    for i = MAXT, total - 1 do
      if has_gainkit(r.GetTrack(0, i)) then
        over.told[proj] = true
        r.ShowConsoleMsg(("GainKit Plus: this project has %d tracks. GainKit Plus gives the track colour and icon "
          .. "to the GainKits on the first %d tracks and the master only; the GainKit on track %d and any after it go "
          .. "without them.\n"):format(total, MAXT, i + 1))
        break
      end
    end
  end
  local m = r.GetMasterTrack(0)
  if has_gainkit(m) then publish(MASTER, m, project_name()) else clear(MASTER) end
end

local t_last = 0
local auto_t = 0                                 -- the autoclosed docks' check (loop)
local function loop()
  local now = r.time_precise()
  if (tonumber(r.GetExtState(EXT, "stop")) or 0) > now0 then return end   -- asked to stop: no stamp, atexit cleans up
  r.SetExtState(EXT, "alive", tostring(now), false)          -- the heartbeat a relaunch reads
  local wall = os.time()
  if wall - wall_t >= 5 then wall_t = wall; r.SetExtState(EXT, "wall", tostring(wall), true) end   -- the dock's reopen
  if dock_reopen_at and now >= dock_reopen_at then
    dock_reopen_at = nil
    if DOCK.full then reopen_dock() end
    for _, t in ipairs(DOCK.again) do DOCK.run("ReaKit FX - Dock " .. t[2] .. ".lua", DOCK_EXT .. "_" .. t[1]) end
  end
  -- a dock that closed itself for want of its effect (its "autoclosed" mark; the user, 2026-11-05) opens again once
  -- the selected track has that effect (the full dock: any of the eight). Twice a second; the X clears the mark.
  if now - auto_t >= 0.5 then
    auto_t = now
    local tr = r.GetSelectedTrack2(0, 0, true)
    if tr then
      local have = {}
      for f = 0, r.TrackFX_GetCount(tr) - 1 do
        local ok, id = r.TrackFX_GetNamedConfigParm(tr, f, "fx_ident")
        if ok then have[(id:match("[^/\\]+$") or ""):lower()] = true end
      end
      local any = false
      for _, t in ipairs(DOCK.tabs) do
        if have[t[3]] then
          any = true
          if r.GetExtState(DOCK_EXT .. "_" .. t[1], "autoclosed") == "1" then
            r.SetExtState(DOCK_EXT .. "_" .. t[1], "autoclosed", "", true)
            DOCK.run("ReaKit FX - Dock " .. t[2] .. ".lua", DOCK_EXT .. "_" .. t[1])
          end
        end
      end
      if any and r.GetExtState(DOCK_EXT, "autoclosed") == "1" then r.SetExtState(DOCK_EXT, "autoclosed", "", true); reopen_dock() end
    end
  end
  rename_tick()
  embed_tick(now)
  DOCK.paid.tick(now)
  pend_tick()
  HO.tick()
  if now - t_last >= 0.3 then t_last = now; tick() end
  if now - FIT.t >= 1 then FIT.t = now; FIT.sweep() end
  r.defer(loop)
end

r.atexit(function()
  for i = 0, MASTER do if last[i] then r.gmem_write(BASE + i * STRIDE, 0) end end
  r.gmem_write(EMB, 0)                                         -- the EMBED row says NEEDS PLUS at once
  r.gmem_write(EMB + 3, 0)                                     -- and no strip offers the long view
  r.gmem_write(EMB + 4, 0)                                     -- nor shows a swap waiting
  r.gmem_write(EMB + 5, 0)                                     -- nor says anything about EON Floatter
  for _, P in ipairs(DOCK.paid.list) do if P.here then                                         -- and each paid plugin's
    DOCK.away(P.seg); r.gmem_write(EMB + 14, 0)
    if P.long then r.gmem_write(EMB + 3, 0); r.gmem_write(EMB + 4, 0) end
    if not P.row then r.gmem_write(EMB, 0) end
    DOCK.home()
  end end
  r.gmem_attach("Swing_Media_Transfer")
  r.gmem_write(EMB + 14, 0)                                    -- and the paid plugins' in this memory itself
  if sec and cmd and cmd > 0 then r.SetToggleCommandState(sec, cmd, 0); r.RefreshToolbar2(sec, cmd) end
end)
loop()
