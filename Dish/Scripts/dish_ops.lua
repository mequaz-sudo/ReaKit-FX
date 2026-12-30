-- EON Dish: a shared part of its scripts. Not a script to run by itself.
-- (C) 2026 EON Audio. Version 1.0.0
-- EON Free Licence 1.0: free to use in any work; not for sale, redistribution or reuse of its code
-- (LICENSE-EON-FREE.md in the plugin's folder).

local r = reaper
local here = debug.getinfo(1, "S").source:match("^@?(.*[/\\])")
local M = dofile(here .. "dish_common.lua")
if r.GetExtState(M.SEC, "home") ~= here then r.SetExtState(M.SEC, "home", here, true) end
local O = { M = M, here = here, BUILD = "2026-12-29g" }
local get = r.GetMediaTrackInfo_Value

O.FILES = {
  "EON Dish - Options window.lua",
  "EON Dish - Put on or update.lua",
  "EON Dish - Take off.lua",
  "EON Dish - Replace GainKit with Dish.lua",
  "EON Dish - Headphone track - make.lua",
  "EON Dish - Headphone track - remove.lua",
  "EON Dish - Selected tracks - put Dish on.lua",
  "EON Dish - Selected tracks - leave alone (take Dish off).lua",
  "EON Dish - Selected tracks - set to Track.lua",
  "EON Dish - Selected tracks - set to Bus.lua",
  "EON Dish - Selected track - set to Master.lua",
  "EON Dish - Selected tracks - input WARM on or off.lua",
  "EON Dish - Selected tracks - output WARM on or off.lua",
  "EON Dish - Selected tracks - input and output WARM on or off.lua",
  "EON Dish - All tracks - input WARM on or off.lua",
  "EON Dish - All tracks - output WARM on or off.lua",
  "EON Dish - All tracks - input and output WARM on or off.lua",
  "EON Dish - Everything off, or back on.lua",
  "EON Dish - Switch - blank tracks get Dish.lua",
  "EON Dish - Switch - all-Dish strip.lua",
  "EON Dish - Switch - record row at the bottom.lua",
  "EON Dish - Switch - start with the color on.lua",
  "EON Dish - Switch - new tracks get Dish.lua",
  "EON Dish - Switch - helper starts with REAPER.lua",
  "EON Dish - Mixer - plugins up.lua",
  "EON Dish - Mixer - plugins down.lua",
  "EON Dish - Send window.lua",
  "EON Dish - Sends on the strips - next size.lua",
  "EON Dish - Dock (open or close).lua",
  M.HELPER,
}

O.OLD = { "EON_Dish_1_Put_on.lua", "EON_Dish_2_Take_off.lua", "EON_Dish_3_Headphone_track.lua", "EON_Dish_Link.lua" }

local function exists(p) local f = io.open(p, "r"); if f then f:close() return true end return false end

function O.register()
  if r.GetExtState(M.SEC, "actions") == O.BUILD then return false end
  for _, f in ipairs(O.OLD) do if not exists(here .. f) then r.AddRemoveReaScript(false, 0, here .. f, false) end end
  for i, f in ipairs(O.FILES) do
    if exists(here .. f) then r.AddRemoveReaScript(true, 0, here .. f, i == #O.FILES) end
  end
  r.SetExtState(M.SEC, "actions", O.BUILD, true)
  return true
end

local function song_number(proj)
  local used, i = {}, 0
  while true do
    local p = r.EnumProjects(i); if not p then break end
    if p ~= proj then
      for t = 0, r.CountTracks(p) do
        local tr = t == 0 and r.GetMasterTrack(p) or r.GetTrack(p, t - 1)
        for fx = 0, r.TrackFX_GetCount(tr) - 1 do if M.ours(tr, fx) == "MASTER" then used[math.floor(M.val(tr, fx, "song") + 0.5)] = true end end
      end
    end
    i = i + 1
  end
  for k = 1, 4 do if not used[k] then return k end end
  error("Four other open songs already carry Dish. Close one.", 0)
end

local function masters()
  local t = {}
  for i = 0, r.CountTracks(0) do
    local tr = i == 0 and r.GetMasterTrack(0) or r.GetTrack(0, i - 1)
    for fx = 0, r.TrackFX_GetCount(tr) - 1 do if M.ours(tr, fx) == "MASTER" then t[#t + 1] = { tr = tr, fx = fx } end end
  end
  return t
end

function O.has()
  for i = 0, r.CountTracks(0) do
    local tr = i == 0 and r.GetMasterTrack(0) or r.GetTrack(0, i - 1)
    for fx = 0, r.TrackFX_GetCount(tr) - 1 do
      local k = M.ours(tr, fx)
      if k and k ~= "METER" then return true end
    end
  end
  return false
end

local function is_return(t)
  for _, f in ipairs(t.from) do
    if f.via ~= "send" or get(f.src.tr, "B_MAINSEND") ~= 1 then return false end
  end
  return #t.from > 0
end

local function hp_send(tr, hp)
  M.change(tr, "I_NCHAN", 4)
  M.change(tr, "C_MAINSEND_NCH", 2)
  local id = r.CreateTrackSend(tr, hp)
  local set = function(k, v) r.SetTrackSendInfo_Value(tr, 0, id, k, v) end
  set("I_SENDMODE", 3); set("I_SRCCHAN", 2); set("I_DSTCHAN", 0)
  set("D_VOL", 1); set("D_PAN", 0); set("B_MUTE", 0); set("I_MIDIFLAGS", 31)
end

local function headphones(make)
  local mas = masters()[1]
  if not mas then error("This song has no Dish on it yet. Put Dish on first.", 0) end
  local song = math.floor(M.val(mas.tr, mas.fx, "song") + 0.5)
  local T = M.plan()
  local hp, made
  for _, t in ipairs(T) do if t.hp then hp = t.tr; break end end
  if not hp and not make then return nil end
  if not hp then
    local n = r.CountTracks(0)
    r.InsertTrackAtIndex(n, false); hp = r.GetTrack(0, n); made = true
    if r.GetParentTrack(hp) then error("The last track of the song is an open folder, so a new track would land inside it. Close that folder first.", 0) end
    r.GetSetMediaTrackInfo_String(hp, "P_NAME", "HEADPHONES", true)
    r.GetSetMediaTrackInfo_String(hp, M.HPKEY, "1", true)
    r.SetMediaTrackInfo_Value(hp, "B_MAINSEND", 0)
    local b, f = M.add(hp, "BUS", 0), M.add(hp, "FADER")
    M.show_in_mixer(hp, { b, f }, { f }); M.room(hp)
    f = M.find(hp, "FADER")
    for _, fx in ipairs({ b, f }) do

      M.set(hp, fx, "hp", 1); M.set(hp, fx, "clean", 1); M.set(hp, fx, "song", song)
    end
    M.set(hp, f, "kind", 1); M.set(hp, f, "ch", 0); M.set(hp, f, "ready", 1)
  end

  local have, list, out = {}, {}, {}
  for s = 0, r.GetTrackNumSends(hp, -1) - 1 do
    local g = function(k) return r.GetTrackSendInfo_Value(hp, -1, s, k) end
    local src = g("P_SRCTRACK")
    have[r.GetTrackGUID(src)] = true
    if M.find(src, "FADER") and (math.floor(g("I_SRCCHAN")) ~= 2 or g("I_SENDMODE") ~= 3) then
      list[#list + 1] = "  " .. M.name(src) .. " has a send to HEADPHONES that takes the wrong copy. It should come from channels 3/4, after the plugins and before the fader"
    end
  end
  local n = 0
  for _, t in ipairs(T) do
    local tr = t.tr
    if t.hp or t.want == "master" then
    elseif t.on and (t.kind == "track" or is_return(t)) then
      if have[r.GetTrackGUID(tr)] then n = n + 1
      elseif get(tr, "I_NCHAN") > 2 then
        out[#out + 1] = "  " .. M.name(tr) .. ": it already uses more than two channels, so channels 3/4 are not free"
      else
        hp_send(tr, hp)
        n = n + 1
      end
    elseif t.on then
    elseif t.hear then
      out[#out + 1] = "  " .. M.name(tr) .. ": no Dish on it (" .. (t.choice and "your choice" or t.why or t.reason or "put Dish on again") .. ")"
    end
  end
  dofile(here .. "dish_link_core.lua").tick(true)
  local s = string.format("%s: %d tracks send it their clean copy.\nIt is not part of the mix. Give it an output of its own: its routing button, then add a hardware output.\nThe headphone mix is the send levels; the track faders do not move it.\n",
    made and "The HEADPHONES track is made" or "The HEADPHONES track was there", n)
  if #out > 0 then s = s .. "\nNOT IN THE HEADPHONES:\n" .. table.concat(out, "\n") .. "\n" end
  if #list > 0 then s = s .. "\nGOOD TO KNOW:\n" .. table.concat(list, "\n") .. "\n" end
  return { text = s, short = string.format("%s: %d tracks send it their clean copy. Give it an output of its own.", made and "The headphone track is made" or "The headphone track is there", n) }
end

local function hp_remove()
  local n = 0
  for i = r.CountTracks(0) - 1, 0, -1 do
    local tr = r.GetTrack(0, i)
    if M.is_hp(tr) then r.DeleteTrack(tr); n = n + 1 end
  end
  if n == 0 then error("This song has no headphone track made by Dish.", 0) end

  for i = 0, r.CountTracks(0) - 1 do M.unchange(r.GetTrack(0, i), { "I_NCHAN", "C_MAINSEND_NCH" }) end
  return { text = "The HEADPHONES track is removed, with its sends. Every track has the channels it had before.\n", short = "The headphone track is removed." }
end

local function update(opt)
  opt = opt or {}
  if M.old_here() then
    error("This song carries the first Dish, the one without a face. Run \"EON Dish - Take off\" first, then this again.", 0)
  end
  local proj = r.EnumProjects(-1)
  local song, T = song_number(proj), M.plan(opt.only)
  local strip, lit = M.sw("strip"), M.sw("color") and 1 or 0
  local say = opt.progress or function() end
  local nt, nb, ch, left, list = 0, 0, 0, {}, {}
  local shape, blank, moved, turned, off = M.first_shape(), 0, 0, 0, 0

  say(0, #T, "the master")
  local m = r.GetMasterTrack(0)
  local mtr = T.master and T.master.tr or m
  local all, keep = masters(), nil
  for _, x in ipairs(all) do if x.tr == mtr then keep = x; break end end
  keep = keep or all[1]
  for i = #all, 1, -1 do
    local x = all[i]
    if x ~= keep then
      r.TrackFX_Delete(x.tr, x.fx)
      if x.tr == keep.tr and x.fx < keep.fx then keep.fx = keep.fx - 1 end
    end
  end
  local fresh, carried = keep == nil, false
  if keep and keep.tr ~= mtr then r.TrackFX_CopyToTrack(keep.tr, keep.fx, mtr, 0, true); carried = true end
  if fresh then M.add(mtr, "MASTER", 0) end
  if T.master then

    M.strip(mtr, "MASTER")
    M.change(mtr, "I_PERFFLAGS", math.floor(get(mtr, "I_PERFFLAGS")) | 2)
  end
  for i, t in ipairs(T) do
    local tr = t.tr
    say(i, #T, M.name(tr))
    if t.twice and not t.fixed then M.set_choice(tr, nil) end
    if t.hp then
      for fx = 0, r.TrackFX_GetCount(tr) - 1 do if M.ours(tr, fx) == "BUS" or M.ours(tr, fx) == "FADER" then M.set(tr, fx, "song", song) end end
    elseif t.want == "master" then
    elseif t.want == "off" then
      if not t.fixed then
        local gone = M.strip(tr)
        if gone > 0 then off = off + 1 end
        if not opt.only then left[#left + 1] = "  " .. M.name(tr) .. ": " .. (t.choice and "your choice" or t.why or t.reason or "left alone") end
      end
    else
      local bus = t.want == "bus"
      local newf = false
      if not t.fixed then
        M.change(tr, "I_PERFFLAGS", math.floor(get(tr, "I_PERFFLAGS")) | 2)
        local kind, other = bus and "BUS" or "INPUT", bus and "INPUT" or "BUS"
        local a, o = M.find(tr, kind), M.find(tr, other)
        if a and o then r.TrackFX_Delete(tr, o); a, o = M.find(tr, kind), nil end
        local f = M.find(tr, "FADER")
        if not a and o then

          M.set(tr, o, "role", M.ROLE[kind]); a = o; turned = turned + 1
          if not bus and f then M.set(tr, a, "warm", M.val(tr, f, "warm")) end
        end
        local newa = not a
        newf = not f
        if newa then M.add(tr, kind, bus and 0 or t.inst + 1) end
        if newf then M.add(tr, "FADER", nil, shape) end
        if newa or newf then
          a, f = M.find(tr, kind), M.find(tr, "FADER")

          local firsta = newa or newf
          local shown = {}
          if firsta then shown[#shown + 1] = a end
          if newf then shown[#shown + 1] = f end
          M.show_in_mixer(tr, shown, newf and { f } or nil)
          a, f = M.find(tr, kind), M.find(tr, "FADER")
          if firsta and not bus then M.set(tr, a, "warm", newf and lit or M.val(tr, f, "warm")) end
          if newf then M.set(tr, M.find(tr, "FADER"), "warm", lit) end
          if firsta and not bus and t.inst >= 0 then
            local _, nm = r.TrackFX_GetFXName(tr, t.inst); t.notes[#t.notes + 1] = "INPUT sits after the instrument (" .. nm .. ")"
          end
        end
      end
      local f = M.find(tr, "FADER")
      if f and not t.fixed then
        M.room(tr)
        if strip then M.wear(tr) else M.unwear(tr) end
        if not newf then M.show_in_mixer(tr, {}, { f }) end
      end
      if f and not t.fixed and f ~= r.TrackFX_GetCount(tr) - 1 then r.TrackFX_CopyToTrack(tr, f, tr, r.TrackFX_GetCount(tr) - 1, true); f = M.find(tr, "FADER"); moved = moved + 1 end
      local mych = 0
      if bus then nb = nb + 1 else
        nt = nt + 1; if ch < 128 then ch = ch + 1; mych = ch else t.notes[#t.notes + 1] = "is past the 128th track: no leak on it" end
      end
      if f then
        M.set(tr, f, "kind", bus and 1 or 0); M.set(tr, f, "ch", mych); M.set(tr, f, "song", song); M.set(tr, f, "ready", 1)
      end
      local x = M.find(tr, "INPUT"); if x then M.set(tr, x, "ch", mych); M.set(tr, x, "song", song) end
      x = M.find(tr, "BUS"); if x then M.set(tr, x, "song", song) end
      if not t.fixed then
        moved = moved + M.order(tr, bus)
        if not t.hear then blank = blank + 1 end
      end
    end
    if t.on and not t.fixed then for _, s in ipairs(t.notes) do list[#list + 1] = "  " .. M.name(tr) .. " " .. s end end
  end

  while M.find(m, "METER") do r.TrackFX_Delete(m, M.find(m, "METER")) end
  if fresh or carried then M.show_in_mixer(mtr, { M.find(mtr, "MASTER") }) end
  local mm = M.find(mtr, "MASTER")
  M.set(mtr, mm, "song", song)
  if fresh then M.set(mtr, mm, "con", lit) end
  if get(mtr, "I_FXEN") == 0 then list[#list + 1] = "  The master's FX chain is switched off: switch it on, or Dish does nothing" end

  dofile(here .. "dish_link_core.lua").tick(true)
  local warm = 0
  for _, t in ipairs(T) do
    if t.on and t.want ~= "master" then
      for fx = 0, r.TrackFX_GetCount(t.tr) - 1 do
        local k = M.ours(t.tr, fx)
        if (k == "INPUT" or k == "FADER") and M.val(t.tr, fx, "warm") > 0.5 then warm = warm + 1 end
      end
    end
  end
  local con = M.val(mtr, mm, "con") > 0.5
  local short = string.format("Dish is on: %d tracks, %d buses and the master.", nt, nb)
  local s = string.format("EON Dish is on: %d tracks, %d folders / FX returns, and the master.\n%s\n", nt, nb,
    (not con and warm == 0) and "CONSOLE is OFF and every WARM is off, so the song should sound as before.\nTo hear Dish: Shift-click any WARM key (that turns the color on for every track), then click CONSOLE on the master's Dish."
      or fresh and lit == 1 and "It starts with the color on: CONSOLE is on, and WARM on every track. To hear the song without it: Turn cold in the options window, or Shift-click CONSOLE on the master.\nTo start as the song was instead: turn off \"Start with the color on\" in the options window, take off, and put on again."
      or string.format("CONSOLE is %s and WARM is on in %d places, as you left them.", con and "ON" or "OFF", warm))
  if T.master then
    s = s .. "The console's master is track " .. M.name(mtr) .. ": the mix is finished there, and REAPER's own master carries no Dish.\n"
  end
  s = s .. "Every Dish shows in its track's mixer strip. Click an empty part of it to open its window.\n"
  if nt + nb > 0 and not opt.only then
    s = s .. (shape == "TALL" and "Dish's fader stands in the strip in place of REAPER's fader, pan and buttons. Take off brings those back.\n"
      or "Where REAPER's own fader stands in the strip, Dish's FADER is one thin row with its WARM. Its window has the fader and the meter."
      .. " To make room, the plugins' part of each strip was made taller, so REAPER's own fader is shorter. Take off puts that back.\n")
  end
  if blank > 0 then
    s = s .. (blank == 1 and "1 track with Dish makes no sound yet: Dish is ready for when it does.\n"
      or string.format("%d tracks with Dish make no sound yet: Dish is ready for when they do.\n", blank))
  end
  if turned > 0 then
    s = s .. (turned == 1 and "1 track changed between Track and Bus: the same plugin, with what was set on it.\n"
      or string.format("%d tracks changed between Track and Bus: the same plugins, with what was set on them.\n", turned))
  end
  if off > 0 then
    s = s .. (off == 1 and "Dish was taken off 1 track, and its settings put back.\n" or string.format("Dish was taken off %d tracks, and their settings put back.\n", off))
    short = short .. string.format(" Taken off %d.", off)
  end
  if moved > 0 then
    s = s .. string.format("%d plugins were put back in their place: Dish first (after an instrument), the FADER last.\n", moved)
  end
  s = s .. (shape == "TALL" and "Dish's faders are REAPER's faders: move either one, automation too.\n" or "Use REAPER's own faders and pans as always. Each FADER follows them.\n")
  if #left > 0 then s = s .. "\nLEFT ALONE (with TRICK on, a loud one comes out a little louder on its peaks):\n" .. table.concat(left, "\n") .. "\n" end
  if #list > 0 then
    s = s .. "\nGOOD TO KNOW:\n" .. table.concat(list, "\n") .. "\n"
    short = short .. (#list == 1 and " 1 thing to know." or string.format(" %d things to know.", #list))
  end

  if T.hp and not opt.only then
    local h = headphones(false)
    if h then s = s .. "\n" .. h.text end
  end
  return { text = s, short = short, tracks = nt, buses = nb, off = off, notes = #list }
end

local function take_off()
  local gone, back, hp = 0, 0, 0
  for i = r.CountTracks(0) - 1, 0, -1 do
    local tr = r.GetTrack(0, i)
    if M.is_hp(tr) then r.DeleteTrack(tr); hp = hp + 1 end
  end
  for i = 0, r.CountTracks(0) do
    local tr = i == 0 and r.GetMasterTrack(0) or r.GetTrack(0, i - 1)
    local g, b = M.strip(tr)
    gone = gone + g; if b then back = back + 1 end
  end
  return { text = string.format("EON Dish is off: %d plugins removed, the settings of %d tracks put back%s.\n", gone, back,
    hp > 0 and ", the headphone track removed" or ""), short = "Dish is off: the song is as it was." }
end

function O.update(opt)
  local res = M.once("EON Dish: put on", function() return update(opt) end)
  if res and not M.start_link(here) then
    res.text = res.text .. "\nThe background helper could not be started. Load and run \"" .. M.HELPER .. "\" yourself, or the color will not follow your faders.\n"
    res.short = "Dish is on, but its helper could not be started."
  elseif res then

    local new = r.GetExtState("EON_Startup", "item." .. M.AUTO) == ""
    if M.auto_set(here, nil, O.BUILD) and new and M.auto_is() then
      res.text = res.text .. "\nThe helper now starts with REAPER. To change that: the options window, or the action \"EON Dish - Switch - helper starts with REAPER\".\n"
    end
  end
  if res then r.SetProjExtState(0, M.SEC, "asked", "1") end
  return res
end

function O.take_off()
  local res = M.once("EON Dish: take off", take_off)
  if res and not M.any_left() then M.stop_link() end
  return res
end

function O.headphones(make)
  local res = M.once(make and "EON Dish: headphone track" or "EON Dish: remove the headphone track", make and function() return headphones(true) end or hp_remove)
  if res and make then M.start_link(here) end
  return res
end

local function plain(tr) local _, n = r.GetTrackName(tr); return n end
function O.send_to(tr, dst)
  return M.once("Add send to " .. plain(dst), function()
    if M.is_hp(dst) and M.find(tr, "FADER") then
      if get(tr, "I_NCHAN") > 2 then error(M.name(tr) .. " already uses more than two channels, so channels 3/4 are not free for the headphones.", 0) end
      hp_send(tr, dst)
    elseif r.CreateTrackSend(tr, dst) < 0 then error("REAPER did not make the send.", 0) end
    return true
  end)
end

local function new_last(name)
  local n, open = r.CountTracks(0), 0
  for i = 0, n - 1 do open = open + get(r.GetTrack(0, i), "I_FOLDERDEPTH") end
  if open > 0 then local l = r.GetTrack(0, n - 1); r.SetMediaTrackInfo_Value(l, "I_FOLDERDEPTH", get(l, "I_FOLDERDEPTH") - open) end
  r.InsertTrackAtIndex(n, true)
  local new = r.GetTrack(0, n)
  r.GetSetMediaTrackInfo_String(new, "P_NAME", name, true)
  return new
end
function O.send_new(tr, name)
  return M.once("Add a track with a send from " .. plain(tr), function()
    local new = new_last(name ~= "" and name or "Send")
    if r.CreateTrackSend(tr, new) < 0 then error("REAPER did not make the send.", 0) end
    if O.has() then
      M.set_choice(new, "bus")
      update({ only = { [new] = true } })
    end
    return true
  end)
end

function O.first_time()
  local _, v = r.GetProjExtState(0, M.SEC, "asked")
  return v == "" and not O.has()
end
function O.song_name()
  local _, file = r.EnumProjects(-1)
  return file ~= "" and file or "(not saved yet)"
end

function O.choose(tr, kind)
  r.Undo_BeginBlock2(0)
  if kind == "master" then
    for i = 0, r.CountTracks(0) - 1 do
      local o = r.GetTrack(0, i)
      if o ~= tr and M.choice(o) == "master" then M.set_choice(o, nil) end
    end
  end
  M.set_choice(tr, kind)
  r.Undo_EndBlock2(0, "EON Dish: " .. M.name(tr) .. " set to " .. (M.KINDS[kind] or "what Dish picks"), 1)
end

function O.selected(kind)
  local set, n = {}, 0
  for i = 0, r.CountSelectedTracks(0) - 1 do
    local tr = r.GetSelectedTrack(0, i)
    if not M.is_hp(tr) then set[tr] = true; n = n + 1 end
  end
  if n == 0 then r.MB("Select the tracks first.", "EON Dish", 0) return nil end
  if kind == "master" and n > 1 then r.MB("A song has one master. Select one track.", "EON Dish", 0) return nil end
  local res = M.once("EON Dish: selected tracks, " .. (kind == "auto" and "put on" or M.KINDS[kind]), function()
    for tr in pairs(set) do
      if kind == "master" then
        for i = 0, r.CountTracks(0) - 1 do
          local o = r.GetTrack(0, i)
          if o ~= tr and M.choice(o) == "master" then M.set_choice(o, nil) end
        end
      end
      M.set_choice(tr, kind ~= "auto" and kind or nil)
    end
    if kind == "auto" then
      for _, t in ipairs(M.plan(set)) do if set[t.tr] and t.guess == "off" then M.set_choice(t.tr, t.wired) end end
    end
    return update({ only = set })
  end)
  if res then
    if not M.start_link(here) then res.short = "Done, but Dish's helper could not be started." end
    r.SetProjExtState(0, M.SEC, "asked", "1")
    if kind == "off" and not O.has() and not M.any_left() then M.stop_link() end
  end
  return res
end

function O.put_new(set)
  local n, one = 0, nil
  for tr in pairs(set) do n = n + 1; one = tr end
  local res = M.once(n == 1 and "EON Dish: put on the new track " .. M.name(one) or string.format("EON Dish: put on %d new tracks", n), function()
    for _, t in ipairs(M.plan(set)) do if set[t.tr] and not t.choice and t.guess == "off" then M.set_choice(t.tr, t.wired) end end
    return update({ only = set })
  end, true)
  if res then r.SetProjExtState(0, M.SEC, "asked", "1") end
  return res
end

function O.for_swing(tracks, bus)
  local set = {}
  local res = M.once("EON Dish: put on Swing's tracks", function()
    local function want(tr, kind) if not M.choice(tr) then M.set_choice(tr, kind) end; set[tr] = true end
    for _, tr in ipairs(tracks) do
      want(tr, "track")
      local up, way = r.GetParentTrack(tr), {}
      while up do way[#way + 1] = up; if up == bus then break end; up = r.GetParentTrack(up) end
      if up then for _, f in ipairs(way) do want(f, "bus") end end
    end
    return update({ only = set })
  end)
  if res then M.start_link(here); r.SetProjExtState(0, M.SEC, "asked", "1") end
  return res
end

local function gk_of(t)
  local tr, n, first = t.tr, 0, nil
  for fx = 0, r.TrackFX_GetCount(tr) - 1 do if M.is_gk(tr, fx) then n = n + 1; first = first or fx end end
  if n == 0 then return nil, nil, 0 end
  local inp, bus = M.find(tr, "INPUT"), M.find(tr, "BUS")
  if t.hp or t.want == "off" or t.want == "master" then return nil, "this track has no Dish top", n end
  for fx = t.inst + 1, first - 1 do if fx ~= inp and fx ~= bus then return nil, "other plugins stand before it", n end end
  if first < t.inst then return nil, "it stands before the instrument", n end
  if not r.TrackFX_GetEnabled(tr, first) or r.TrackFX_GetOffline(tr, first) then return nil, "it is switched off", n end
  if t.want == "bus" then
    if M.gk_works(tr, first) then return nil, "a Bus has no gain or filters, and this one is in use", n end
  elseif inp and M.gk_works(tr, inp) then return nil, "Dish's own top is in use before it", n end
  return first, nil, n
end
function O.gainkits(T)
  local can, all = 0, 0
  for _, t in ipairs(T or M.plan()) do local fx, _, n = gk_of(t); all = all + n; if fx then can = can + 1 end end
  return can, all
end
function O.gainkit()
  local had = O.has()
  local can, all = O.gainkits()
  if can == 0 then
    r.MB(all == 0 and "This song has no GainKit." or "None of the GainKits of this song can become Dish: each one stands between other plugins, is switched off, or is in use on a Bus.", "EON Dish: replace GainKit", 0)
    return nil
  end
  local res = M.once("EON Dish: replace GainKit with Dish", function()
    local done, set, stay, linked = 0, {}, {}, false
    for _, t in ipairs(M.plan()) do
      local tr = t.tr
      local fx, why, n = gk_of(t)
      if n > (fx and 1 or 0) then stay[#stay + 1] = "  " .. M.name(tr) .. ": " .. (why or "a second GainKit, further down") end
      if fx then
        local kind = t.want == "bus" and "BUS" or "INPUT"
        local old, keep = M.find(tr, kind), nil
        local fad = M.find(tr, "FADER")
        if old then keep = { warm = M.val(tr, old, "warm"), clean = M.val(tr, old, "clean"), cset = M.val(tr, old, "cset") } end
        for i = 0, r.TrackFX_GetNumParams(tr, fx) - 1 do
          local _, nm = r.TrackFX_GetParamName(tr, fx, i, ""); if nm == "Link Group" then linked = linked or r.TrackFX_GetParam(tr, fx, i) > 0 break end
        end
        if not M.gk_turn(tr, fx) then error("REAPER did not take Dish in the place of the GainKit on track " .. M.name(tr) .. ".", 0) end
        if r.TrackFX_GetOpen(tr, fx) then r.TrackFX_Show(tr, fx, 2) end
        M.set(tr, fx, "role", M.ROLE[kind])
        if keep then
          for k, v in pairs(keep) do M.set(tr, fx, k, v) end
          r.TrackFX_Delete(tr, old)
        elseif kind == "INPUT" and fad then M.set(tr, fx, "warm", M.val(tr, fad, "warm")) end
        M.show_in_mixer(tr, { M.find(tr, kind) })
        done = done + 1; set[tr] = true
      end
    end
    local u = update({ only = had and set or nil })
    local s = string.format("%d GainKit%s became Dish, with everything that was set on %s.\n", done, done == 1 and "" or "s", done == 1 and "it" or "them")
    if #stay > 0 then s = s .. "\nA GAINKIT STAYS HERE, so the sound does not change:\n" .. table.concat(stay, "\n") .. "\n" end
    if linked and #stay > 0 then s = s .. "\nSome of them were in a link group. Dishes link with Dishes and GainKits with GainKits, so a group that had both is now two.\n" end
    return { text = s .. "\n" .. u.text, short = string.format("%d GainKit%s became Dish.%s", done, done == 1 and "" or "s", #stay > 0 and string.format(" %d stay.", #stay) or ""), notes = #stay, done = done }
  end)
  if res then
    M.start_link(here); r.SetProjExtState(0, M.SEC, "asked", "1")
    if r.GetExtState("EON_Startup", "item." .. M.AUTO) == "" then M.auto_set(here, nil, O.BUILD) end
  end
  return res
end

function O.switch(key)
  local on = not M.sw(key)
  if key ~= "strip" then
    M.set_sw(key, on)
    if key == "new" and on then M.start_link(here) end
    return on
  end
  local ok = M.once("EON Dish: all-Dish strip " .. (on and "on" or "off"), function()
    for i = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, i)
      local f = not M.is_hp(tr) and M.find(tr, "FADER")
      if f then if on then M.wear(tr) else M.unwear(tr) end end
    end
    M.set_sw(key, on)
    return true
  end)
  if not ok then return not on end
  return on
end

function O.warm(which, all)
  local list, on = {}, false
  local n = all and r.CountTracks(0) or r.CountSelectedTracks(0)
  if n == 0 and not all then r.MB("Select the tracks first.", "EON Dish", 0) return nil end
  for i = 0, n - 1 do
    local tr = all and r.GetTrack(0, i) or r.GetSelectedTrack(0, i)
    if not M.is_hp(tr) then
      for fx = 0, r.TrackFX_GetCount(tr) - 1 do
        local k = M.ours(tr, fx)
        if (k == "INPUT" and which ~= "output" or k == "FADER" and which ~= "input") and M.val(tr, fx, "clean") < 0.5 then
          list[#list + 1] = { tr, fx }; on = on or M.val(tr, fx, "warm") > 0.5
        end
      end
    end
  end
  if #list == 0 then
    r.MB((all and "No track of this song has" or "None of the selected tracks has") .. " a WARM to switch there.", "EON Dish", 0) return nil
  end
  local to = on and 0 or 1
  local what = which == "both" and "input and output" or which
  return M.once(string.format("EON Dish: %s WARM %s, %s", what, on and "off" or "on", all and "all tracks" or "selected tracks"), function()
    for _, t in ipairs(list) do M.set(t[1], t[2], "warm", to) end
    return { on = not on, count = #list }
  end)
end

function O.cold()
  local t = masters(); if #t == 0 then return nil end
  for _, x in ipairs(t) do if M.val(x.tr, x.fx, "all") < 0.5 then return false end end
  return true
end
function O.set_cold(on)
  local was = O.cold()
  if was == nil then r.MB("Dish is not on this song.", "EON Dish", 0) return nil end
  if on == nil then on = not was end
  local res = M.once(on and "EON Dish: everything off" or "EON Dish: everything back on", function()
    for _, x in ipairs(masters()) do M.set(x.tr, x.fx, "all", on and 1 or 0) end
    return { on = on, short = on and "Everything of Dish is off: the song plays as plain REAPER." or "Everything is back as it was set." }
  end)
  return res
end

O.SIZES = { [0] = "FULL", "SMALL", [3] = "HIDDEN" }
function O.size(what, v)
  local at = math.floor(tonumber(r.GetExtState("EON_Dish", what .. "_size")) or 0)
  if at == 2 then at = 1 end
  if v == nil then return at end
  if v == "next" then v = at == 0 and 1 or at == 1 and 3 or 0 end
  r.SetExtState("EON_Dish", what .. "_size", tostring(v), true)
  return v
end

function O.helper(on) if on then return M.start_link(here) end M.stop_link() return true end

function O.auto(on)
  if on == nil then on = not M.auto_is() end
  M.auto_set(here, on and true or false, O.BUILD)
  return M.auto_is()
end

function O.run(what, arg)
  local res
  if what == "update" then
    if O.first_time() and r.MB("Run this on a COPY of your song.\n\nSong now in front: " .. O.song_name() .. "\n\nPut EON Dish on it?", "EON Dish: put on", 1) ~= 1 then return end
    res = O.update()
    if res then r.ShowConsoleMsg(res.text .. "\n") end
  elseif what == "take_off" then
    res = O.take_off()
    if res then r.ShowConsoleMsg(res.text) end
  elseif what == "gainkit" then
    if O.first_time() and r.MB("Run this on a COPY of your song.\n\nSong now in front: " .. O.song_name() .. "\n\nPut EON Dish on it, and make its GainKits Dish?", "EON Dish: replace GainKit", 1) ~= 1 then return end
    res = O.gainkit()
    if res then r.ShowConsoleMsg(res.text .. "\n") end
  elseif what == "headphones" then
    res = O.headphones(arg)
    if res then r.ShowConsoleMsg(res.text .. "\n") end
  elseif what == "selected" then
    res = O.selected(arg)
    if res and (res.notes > 0 or arg == "master") then r.ShowConsoleMsg(res.text .. "\n") end
  elseif what == "warm_selected" or what == "warm_all" then
    res = O.warm(arg, what == "warm_all")
  elseif what == "cold" then
    res = O.set_cold()
    local _, _, sec, cmd = r.get_action_context()
    if res and cmd and cmd ~= 0 then r.SetToggleCommandState(sec, cmd, res.on and 1 or 0); r.RefreshToolbar2(sec, cmd) end
  elseif what == "size" then
    O.size(arg, "next"); r.defer(function() end)
  elseif what == "switch" then
    local on
    if arg == "auto" then on = O.auto() else on = O.switch(arg) end
    local _, _, sec, cmd = r.get_action_context()
    if cmd and cmd ~= 0 then r.SetToggleCommandState(sec, cmd, on and 1 or 0); r.RefreshToolbar2(sec, cmd) end
  end
  return res
end

function O.model()
  local ok, T = pcall(M.plan)
  if not ok then return { err = tostring(T), rows = {}, waiting = 0 } end
  local rows = {}
  for _, t in ipairs(T) do
    local _, nm = r.GetSetMediaTrackInfo_String(t.tr, "P_NAME", "", false)
    local row = { tr = t.tr, i = t.i, name = nm ~= "" and nm or ("Track " .. t.i), depth = t.depth, hp = t.hp, cur = t.cur, want = t.want,
      guess = t.guess, choice = t.choice, wait = T.has and t.wait or false, notes = t.on and t.notes or {} }
    local c = math.floor(get(t.tr, "I_CUSTOMCOLOR"))
    if c & 0x1000000 ~= 0 then row.col = { r.ColorFromNative(c & 0xFFFFFF) } end
    if t.hp then row.reason = "not part of the mix"
    else
      local why = t.choice and "your choice" or t.reason or ""
      if row.wait then
        why = why .. (t.cur == "off" and ", not on yet" or t.want == "off" and ", Dish comes off" or (", was " .. M.KINDS[t.cur]))
      end
      row.reason = why
    end
    rows[#rows + 1] = row
  end
  return { rows = rows, has = T.has, waiting = T.has and T.waiting or 0, hp = T.hp == true,
    gk = O.gainkits(T), cold = O.cold(), master = T.master and T.master.tr, master_name = T.master and M.name(T.master.tr), m_has = T.m_has }
end

return O
