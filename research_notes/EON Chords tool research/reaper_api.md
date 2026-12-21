# REAPER API capabilities for "EON Chords" (JSFX / Lua ReaScript / extensions / native C++), REAPER 7.x as of Dec 2026

Research method: I downloaded the primary docs directly and grepped them: the ReaScript API help page, the JSFX docs (js.php, midi.php, gfx.php, advfunc.php, basiccode.php, vars.php, file.php), reaper_plugin.h, reaper_plugin_functions.h and reaper_plugin_fx_embed.h from the official reaper-sdk repo, REAPER's whatsnew.txt (latest entry v7.86, Nov 13 2026), SWS's ReaScript.cpp and whatsnew, and the ReaTeam Extensions ReaPack index. I could not reach the Cockos forum (bot wall), the PG Music forum (Cloudflare), or Codeberg, where ReaImGui now lives (IP blocked). Claims I could not verify in this session are marked **[unverified]**.

Primary sources:
- ReaScript API: https://www.reaper.fm/sdk/reascript/reascripthelp.html
- JSFX docs: https://www.reaper.fm/sdk/js/js.php, https://www.reaper.fm/sdk/js/midi.php, https://www.reaper.fm/sdk/js/gfx.php, https://www.reaper.fm/sdk/js/advfunc.php, https://www.reaper.fm/sdk/js/basiccode.php, https://www.reaper.fm/sdk/js/vars.php, https://www.reaper.fm/sdk/js/file.php
- C++ SDK: https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin.h, https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin_functions.h, https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin_fx_embed.h
- Changelog: https://www.reaper.fm/whatsnew.txt
- SWS: https://github.com/reaper-oss/sws/blob/master/ReaScript.cpp, https://sws-extension.org/whatsnew.php
- ReaPack index (extension versions): https://github.com/ReaTeam/Extensions/blob/master/index.xml

---

## Q1. JSFX: live MIDI transformation, shared memory, embedded UI, file I/O, access to project data

### Takeaway
JSFX is the right engine for real-time chord generation, strum and voicing. It has sample-offset MIDI I/O, transport info, embeddable @gfx UI in the TCP/MCP, and `gmem` shared memory that Lua scripts can read and write. A JSFX cannot read project items, other tracks' MIDI or the MIDI editor. It can only see the MIDI stream passing through it, plus files and gmem.

### Cited Findings
**MIDI I/O**
- `midirecv(offset,msg1,msg2,msg3)` and `midisend(offset,msg1,msg2,msg3)` take a sample `offset` within the current block, which gives sample-accurate placement. `midisend_buf(offset,buf,len)`, `midisend_str(offset,string)`, `midirecv_buf(offset,buf,maxlen)` and `midirecv_str` (all REAPER 4.60+) also handle SysEx. If maxlen is smaller than a message, the message is passed through automatically. — [JSFX MIDI](https://www.reaper.fm/sdk/js/midi.php)
- `midirecv()` automatically passes SysEx through. `ext_midi_bus`/`midi_bus` give 16 MIDI buses (0..15) for routing. — [JSFX MIDI](https://www.reaper.fm/sdk/js/midi.php)
- The docs state no maximum number of MIDI events per block. **[gap: max events per block not documented]**
- The transport variables are `tempo`, `play_state`, `play_position`, `beat_position`, `ts_num`/`ts_denom` and `samplesblock`. `slider_next_chg()` gives sample-accurate automation points. — [JSFX vars](https://www.reaper.fm/sdk/js/vars.php)
- REAPER 7.83 added `set_midi_note_name()`, which lets a JSFX set MIDI note/CC/program names, and the preprocessor flag `jsfx_has_set_midi_note_name`. — [whatsnew v7.83](https://www.reaper.fm/whatsnew.txt)
- REAPER has shipped `midi_chorderizer` and `midi_arp` JSFX since v1.60. The 7.73 release added a MIDI Choke Group JSFX. — [whatsnew](https://www.reaper.fm/whatsnew.txt)

**Shared memory (gmem)**
- `gmem[]` is a global buffer of about 1M slots shared by all JSFX instances. `options:gmem=someUniquelyNamedSpace` creates a private named buffer of 8M entries. — [JSFX basic code](https://www.reaper.fm/sdk/js/basiccode.php)
- Lua scripts can use `reaper.gmem_attach(name)`, `reaper.gmem_read(index)` and `reaper.gmem_write(index,value)` on the "EEL2/JSFX/Video shared memory segment". The index range is [0..1<<25). — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- Memory: by default a JSFX has about 8M slots, raised to 128M with `options:maxmem=`. `options:prealloc=` (7.02+) pre-allocates it. — [js.php](https://www.reaper.fm/sdk/js/js.php)

**UI embedding (TCP/MCP)**
- REAPER 6.0 added UI embedding for graphical JSFX. — [whatsnew v6.0](https://www.reaper.fm/whatsnew.txt)
- `gfx_ext_flags` bits:
  - `1` is set when the UI is embedded in the TCP/MCP (6.30+). — [gfx.php](https://www.reaper.fm/sdk/js/gfx.php)
  - `2` is set in an idle context (6.44+).
  - `0x100` gives no decoration (7.45+, set in @init).
  - `0x200` passes clicks through to "open UI" (7.45+).
  - `0x400` disables the tooltip for MCP-embedded FX (7.79). — [whatsnew v7.79](https://www.reaper.fm/whatsnew.txt)
- `gfx_ext_retina`: the script sets it to 1.0 and REAPER updates it to a value above 1.0 on HiDPI. On macOS, gfx_w/gfx_h are doubled. — [gfx.php](https://www.reaper.fm/sdk/js/gfx.php)
- `options:gfx_idle`, `options:gfx_idle_only` and `options:gfx_hz=60` (6.44+) run @gfx periodically even when the UI is closed. — [js.php](https://www.reaper.fm/sdk/js/js.php)
- `options:want_all_kb` sends all keyboard input to the plugin by default. 7.81 added `TrackFX_[Get/Set]NamedConfigParm "want_all_kb"` for scripts. — [js.php](https://www.reaper.fm/sdk/js/js.php), [whatsnew v7.81](https://www.reaper.fm/whatsnew.txt)
- In 7.83, setting `mouse_cap` bit 65536 in @gfx hides the cursor (knob mode). — [whatsnew v7.83](https://www.reaper.fm/whatsnew.txt)
- `gfx_showmenu()` gives popup menus, which a chord or progression dropdown can use. — [gfx.php](https://www.reaper.fm/sdk/js/gfx.php)

**Sliders, automation, undo**
- `sliderchange(mask)` updates the UI. `slider_automate(mask[,end_touch])` sends automation (end_touch needs 6.74+). `slider_show()` (6.30+) hides or shows sliders. Calling `sliderchange(-1)` from @gfx adds an undo point. — [advfunc.php](https://www.reaper.fm/sdk/js/advfunc.php)

**Files and state**
- `file_open(index|slider|string)` opens files for reading in any section. Since 6.17 it accepts an absolute path. The search path is the effect's own directory, then JS Data/. Writing happens only through `@serialize`, using handle 0 and `file_var`/`file_mem`. — [file.php](https://www.reaper.fm/sdk/js/file.php), [js.php](https://www.reaper.fm/sdk/js/js.php)
- `export_buffer_to_project(...)` (6.05+, @gfx only) writes audio into the project as a new item. There is no MIDI equivalent in the docs. — [advfunc.php](https://www.reaper.fm/sdk/js/advfunc.php)
- `get_host_placement([chain_pos, flags])` (6.74+) returns the track index and whether the FX is take FX or record-input FX. — [advfunc.php](https://www.reaper.fm/sdk/js/advfunc.php)

### Inferences
- Live engine: a JSFX on the track, or on record-input FX, takes in a single note and emits chord notes with per-note sample offsets for strum. It cannot see the project's MIDI items unless they play through it, because the JSFX docs list no API for project, item or take access. Analysing existing MIDI in items therefore has to happen in Lua or C++.
- The JSFX can post "current chord" to gmem every block (with the transport position), and a Lua UI or chord track can read it. The reverse also works: Lua writes a progression or chord map into gmem and the JSFX plays it. This is the standard JSFX-to-script bridge.
- The mixer-strip-embedded "current chord" display is natively possible in JSFX (gfx_ext_flags&1).
- A JSFX can only "audition" chords by emitting MIDI itself, for example when the user clicks a pad in @gfx. That works well if the instrument is after it on the same track.

### Gaps
- I found no documented hard cap on MIDI events per block. The JSFX MIDI buffer may be bounded internally **[unverified]**.
- There is no documented way for a JSFX to send MIDI to the MIDI editor or to the step-input/preview system. The only output is the FX chain's MIDI stream.

---

## Q2. Lua ReaScript: MIDI read/write, notation and chord symbols, key snap, markers and ruler lanes, preview, UI

### Takeaway
Lua with native APIs covers reading and writing MIDI in items, the MIDI-editor context, key snap readout, and marker/region creation in custom **ruler lanes**. Ruler lanes have been fully scriptable since 7.62–7.71, which is the best native way to get a "chord track" aligned with the timeline. Auditioning needs SWS `CF_Preview` with a track output, or `StuffMIDIMessage` to the VKB. Native track-preview functions are C-only.

### Cited Findings
**MIDI in items**
- `MIDI_GetAllEvts(take)` and `MIDI_SetAllEvts(take, buf)` use a packed buffer `{int offset(ticks from previous), char flag(&1 sel,&2 mute, CC-shape bits), int msglen, msg[]}`. Bezier data is in 0xF 'CCBZ' meta events. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- `MIDI_InsertNote(take, selected, muted, startppqpos, endppqpos, chan, pitch, vel, noSortInOptional)`, `MIDI_DisableSort(take)` (sorting stays disabled until `MIDI_Sort`), `MIDI_CountEvts`, `MIDI_GetHash(take, notesonly)` (changes only when MIDI changes, which makes cheap polling possible), and `MIDI_RefreshEditors(take)` (7.18+). — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew v7.18](https://www.reaper.fm/whatsnew.txt)
- `MIDI_InsertTextSysexEvt(take, sel, mute, ppqpos, type, bytestr)` takes these types: -1 = sysex, 1–14 = MIDI text event types, **15 = REAPER notation event**. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- `CreateNewMIDIItemInProj(track, starttime, endtime, qnInOptional)` creates an empty MIDI item. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- Changelog items:
  - 7.16 optimized the MIDI API when the item is open in a MIDI editor.
  - 7.78 made MIDI_ setters automatically mark tracks dirty for undo.
  - 7.78 fixed MarkTrackItemsDirty for pooled MIDI.
  - Source: [whatsnew](https://www.reaper.fm/whatsnew.txt)

**MIDI editor and key snap**
- `MIDIEditor_GetActive()` and `MIDIEditor_GetTake(hwnd)`.
- `MIDIEditor_GetSetting_int` supports `scale_enabled` (0–1), `scale_root` (0–12, 0=C), `snap_enabled`, `active_note_row`, `default_note_len`, `timebase_unit`, `pixels_per_timebase_unit` (7.80), and others.
- `MIDIEditor_GetSetting_str(hwnd,"scale")` returns the scale record, for example `"102034050607"` for major.
- **`MIDIEditor_SetSetting_int` can only set `active_note_row` and `pixels_per_timebase_unit`**, so scripts cannot set key snap scale or root through this API.
- `MIDI_GetScale(take)` returns root, a scale bitmask and the name of the scale stored in the MIDI source.
- Source: [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew v7.80](https://www.reaper.fm/whatsnew.txt)
- 7.75 exposed key snap root and type in the MIDI editor options menu. `.ReaScale` files hold user scales and chords, with load/unload actions (6.52). — [whatsnew](https://www.reaper.fm/whatsnew.txt)

**Native chord features in REAPER**
- The notation editor has "Identify chords on editor grid" (5.32) and supports manually entered chord notation (5.32). From 6.52, identification considers all sounding notes, and user chords from .ReaScale files override default chord names. There is also an action to remove all chord notation (5.33), "invert chord voicings" actions (4.60), and a "chart" clef with chords and beats only (5.32). Snap-to-chord, chord painting via mouse modifiers, and the Scale Finder dialog date from 4.0. — [whatsnew](https://www.reaper.fm/whatsnew.txt)
- I found no evidence that the piano-roll MIDI editor displays chord names. The chord-name display found in this session is notation-editor only.
- A user script converts "Notation Event Text to Text Events" with MIDI_InsertTextSysexEvt, which shows that chord text lives in notation events (type 15) and can be read and written by script. — [PG Music forum (search snippet; page was blocked)](https://www.pgmusic.com/forums/ubbthreads.php?ubb=showflat&Number=458574)

**Markers, regions, ruler lanes (the chord track)**
- 7.62 added `GetNumRegionsOrMarkers`, `GetRegionOrMarker(proj, index, guidStr)` (returns a `ProjectMarker*`), `GetRegionOrMarkerInfo_Value`, `SetRegionOrMarkerInfo_Value` and `GetSetRegionOrMarkerInfo_String`. The fields include `I_LANENUMBER` (settable), `D_STARTPOS`, `D_ENDPOS`, `I_CUSTOMCOLOR`, `B_HIDDEN`, `B_VISIBLE`, and `GUID`/`P_NAME`. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew v7.62](https://www.reaper.fm/whatsnew.txt)
- 7.72 added `AddRegionOrMarker(proj, isrgn, pos, rgnend, name, wantidx, color)`, which returns `ProjectMarker*` and is preferred over AddProjectMarker2. 7.74 improved ProjectMarker API performance. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew](https://www.reaper.fm/whatsnew.txt)
- Ruler lane parameters on `GetSetProjectInfo`/`GetSetProjectInfo_String`:
  - `RULER_LANE_COUNT`
  - `RULER_LANE_ORDER:X` (-1 inserts a new lane)
  - `RULER_LANE_COLOR:X`
  - `RULER_LANE_HIDDEN:X`
  - `RULER_LANE_LOCKED:X`
  - `RULER_LANE_VISIBLE:X`
  - `RULER_LANE_DEFAULT:X`
  - `RULER_LANE_TIMEBASE:X` (time or beats)
  - `RULER_LANE_FROM_GUID:X`
  - `RULER_LANE_NAME:X`
  - `RULER_LANE_GUID:X`
  - 7.62 says `GetSetProjectInfo_String('RULER_LANE_TYPE')` "can create a new ruler lane".
  - Sources: [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew v7.62/7.71](https://www.reaper.fm/whatsnew.txt)
- Ruler lanes hold at most 48 (7.78). Locked lanes block new markers (7.66). The Ruler Lane Manager arrived in 7.62. — [whatsnew](https://www.reaper.fm/whatsnew.txt)
- 7.86 added `GetTakeMarkerInfo`/`SetTakeMarkerInfo` with LENGTH support. — [whatsnew v7.86](https://www.reaper.fm/whatsnew.txt)

**Auditioning**
- `StuffMIDIMessage(mode, m1, m2, m3)`: mode 0 sends to the Virtual MIDI Keyboard queue, 1 to the control/actions input, 2 to VKB on the current channel, and 16+ to a hardware MIDI output. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- `MIDI_GetRecentInputEvent(idx)` reads the global MIDI input history. Its performance improved in 7.10. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew v7.10](https://www.reaper.fm/whatsnew.txt)
- The ReaScript docs contain no `PlayPreview`/`PlayTrackPreview` entries, so those are C-only. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [reaper_plugin_functions.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin_functions.h)
- SWS exposes these preview functions:
  - `CF_CreatePreview(PCM_source*)`
  - `CF_Preview_SetValue`/`CF_Preview_GetValue` (`I_OUTCHAN` and others)
  - `CF_Preview_SetOutputTrack(preview, project, track)`
  - `CF_Preview_GetOutputTrack`
  - `CF_Preview_Play`, `CF_Preview_Stop`, `CF_Preview_StopAll`
  - `CF_Preview_GetPeak`
  - Source: [SWS ReaScript.cpp](https://github.com/reaper-oss/sws/blob/master/ReaScript.cpp)
- The SWS changelog includes "Add support for previewing MIDI sources through tracks". The latest SWS in ReaPack is 2.14.0.7 (2025-09-07). — [SWS whatsnew](https://sws-extension.org/whatsnew.php), [ReaTeam index](https://github.com/ReaTeam/Extensions/blob/master/index.xml)

**UI**
- `gfx.dock()`, `DockWindowAddEx(hwnd, name, identstr, allowShow)`, `Dock_UpdateDockID` and `DockGetPosition` are available. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- `GetSet_ArrangeView2(proj, isSet, screen_x_start, screen_x_end, start, end)` maps arrange view time to screen x. 7.54 added `GetMediaTrackInfo_Value 'I_TCPSCREENY'/'I_MCPSCREENX'`. 7.83 added `GetSetProjectInfo ARRANGE_PROJECT_H/…_PINNED_H/…_YOFFS`, read-only. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew](https://www.reaper.fm/whatsnew.txt)
- 7.81 added `IsDarkMode()` and 7.82 `EnumThemeColors`, useful for matching the theme. — [whatsnew](https://www.reaper.fm/whatsnew.txt)
- ReaImGui:
  - The ReaPack ReaTeam Extensions index lists 0.10.0.5 (2026-04-16) as the latest version of `reaper_imgui.ext`. — [ReaTeam index](https://github.com/ReaTeam/Extensions/blob/master/index.xml)
  - The repository has moved to Codeberg. — [ReaImGui README](https://github.com/cfillion/reaimgui)
  - Docking was implemented in v0.5. — [ReaImGui v0.5 tag](https://gitlab.com/cfillion/reaimgui/-/tags/v0.5-beta)
  - API names such as `ImGui.GetWindowDrawList`, `DrawList_AddRectFilled`, `GetForegroundDrawList`, `SetNextWindowDockID` and `CreateFunctionFromEEL` are from my prior knowledge **[unverified this session; Codeberg blocked]**.
- js_ReaScriptAPI:
  - The latest version in ReaPack is 1.310 (2022-05-01), so it is not actively updated. — [ReaTeam index](https://github.com/ReaTeam/Extensions/blob/master/index.xml)
  - From prior knowledge **[unverified this session]**: the arrange view is the child window with ID 1000 of the main window (`JS_Window_FindChildByID(reaper.GetMainHwnd(),1000)`). `JS_Composite(hwnd, …, bitmap)` with `JS_LICE_*` bitmaps can draw an overlay on it. `JS_WindowMessage_Intercept` can capture mouse events.
- Undo: `Undo_BeginBlock`/`Undo_EndBlock` and `PreventUIRefresh` are available. 7.79 added `Undo_GetNumEntries`, `Undo_GetCurEntry`, `Undo_GetEntryDesc` and others. — [whatsnew v7.79](https://www.reaper.fm/whatsnew.txt)

### Inferences
- **The best native chord track is a dedicated ruler lane.** Create a lane named "Chords" via RULER_LANE_ORDER:-1 or RULER_LANE_TYPE, then write one region per chord with `AddRegionOrMarker` and set `I_LANENUMBER` and the colour. The result is aligned with the timeline, saved with the project, editable by the user (drag/resize), and readable back by the JSFX through a Lua bridge into gmem. It cannot show custom graphics such as voicing diagrams; it shows only region names and colours. Bar/beat alignment needs `RULER_LANE_TIMEBASE:X = 1`.
- A second option: write chord symbols as type-15 notation events into the MIDI take, so REAPER's notation view shows them. This needs the notation format below.
- Key and scale: a script can *read* the MIDI editor's key snap and `MIDI_GetScale`, but cannot *set* key snap scale or root through `MIDIEditor_SetSetting_int`. Possible workarounds are untested: editing the MIDI source state chunk, or running .ReaScale actions **[unverified]**.
- For a custom "chord track" with rich graphics, the options are a docked ReaImGui window synced to the arrange view with GetSet_ArrangeView2 (a separate panel, not a true lane), or a js_ReaScriptAPI overlay on the arrange view (fragile, and the extension is unmaintained since 2022).

### Gaps
- **Exact text format of notation chord symbols** in type-15 events (I believe the form is "TRAC …"/"NOTE …"; one guess is that chords use a "chord" or "TRAC text" prefix) **[unverified; forum pages blocked]**. To confirm, enter a chord in the notation editor and dump it with `MIDI_GetTextSysexEvt` (or `MIDI_GetAllEvts`).
- I did not confirm how many values `RULER_LANE_TYPE` accepts (region vs marker lane types).
- Defer-loop cost: there are no official numbers. The usual guidance is about 30 Hz, using `MIDI_GetHash` and `GetProjectStateChangeCount` to skip work **[unverified]**.

---

## Q3. Audio analysis (key and chords from audio)

### Takeaway
Lua can read audio with take or track audio accessors and run FFTs natively via `reaper.array:fft`. That is fine for a few-second preview, but slow for full-song chroma analysis. Serious chord detection from audio belongs in a C++ extension that reads `PCM_source` directly. Alternatively, an external model can analyse a rendered file. REAPER has no built-in key or chord detection for audio.

### Cited Findings
- `CreateTakeAudioAccessor(take)` must be called from the main thread. `CreateTrackAudioAccessor(track)` also exists. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [reaper_plugin_functions.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin_functions.h)
- `GetAudioAccessorSamples(acc, samplerate, numchannels, starttime_sec, numsamplesperchannel, reaper.array buf)` returns interleaved, pre-FX samples. The return value is 0 for no audio, 1 for audio, -1 on error. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- The `reaper.array` object offers `.fft`, `.fft_real`, `.ifft_real` and `.convolve`, so FFTs run in native code from Lua. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- `PCM_Source_CreateFromType`, the PCM_source functions, and `GetMediaSourceFileName` are available. 7.46 improved PCM_source API performance in sequential scans. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html), [whatsnew v7.46](https://www.reaper.fm/whatsnew.txt)
- From C++, an extension has the full `PCM_source` interface (`GetSamples` with a `PCM_source_transfer_t`) and can run analysis on its own worker thread **[from SDK structure; thread-safety of PCM_source reads off main thread unverified]**. — [reaper_plugin.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin.h)
- The changelog shows no built-in key or chord detection for audio. ReaTune is a pitch tuner (embedded TCP/MCP view since 6.30). — [whatsnew](https://www.reaper.fm/whatsnew.txt)

### Inferences
- A practical design: Lua reads a downsampled mono signal (about 11–22 kHz) and builds chroma frames with `fft_real` into a chroma matrix. That is probably usable for a few minutes of audio, but it blocks the UI unless chunked across defer cycles. Doing heavy analysis in C++ on a background thread, or in an external Python process (librosa/Essentia/chord models) via the file system, scales better. A JSFX could also analyse the playing audio in real time (FFT chroma in @sample), but only during playback.

### Gaps
- I found no benchmark of GetAudioAccessorSamples throughput in Lua.

---

## Q4. Native C++ extension (reaper_plugin.h)

### Takeaway
A C++ extension can do everything the scripts can and more:
- register Lua-callable API functions, actions, timers and keyboard hooks
- create docked native windows through SWELL on macOS and Linux
- play previews through tracks natively
- provide TCP/MCP-embedded UI as a VST3 or CLAP plugin

It still **cannot add a true custom lane type to the arrange view or ruler**. Ruler lanes and regions are the native route.

### Cited Findings
- `plugin_register` types include:
  - `API_*` + `APIdef_*` (defstring "ret\0argtypes\0argnames\0help") to expose functions to ReaScript, plus `APIvararg_*`
  - `hookcommand`/`hookcommand2`/`hookpostcommand2`, `command_id`
  - `timer` (periodic callback)
  - `hwnd_info` (6.29+, extended in 7.23)
  - `accelerator`, `custom_action` (sections: 0 = main, 32060 = MIDI editor, 32061 = event list, 32062 = inline editor)
  - `toolbar_icon_map`, `atexit` (7.55), `projectconfig` (save state in the .RPP), `csurf_inst`, `prefpage`, `ext_name`/`ext_url`/`ext_vendor`
  - Source: [reaper_plugin.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin.h)
- `preview_register_t` (with cs/mutex, `src`, `m_out_chan`, `preview_track`, `curpos`, `loop`, `volume`) works with `PlayPreview`, `PlayPreviewEx`, `PlayTrackPreview`, `PlayTrackPreview2`, `PlayTrackPreview2Ex` and the matching Stop functions. 7.78 improved Play/StopTrackPreview performance. 7.53 added `StartPreviewFade()`. 7.23 added `PCM_SOURCE_EXT_SET_PREVIEW_LOOPCNT`. — [reaper_plugin.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin.h), [reaper_plugin_functions.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin_functions.h), [whatsnew](https://www.reaper.fm/whatsnew.txt)
- Embedded UI for third-party plugins:
  - VST2: `canDo("hasCockosEmbeddedUI")` returning 0xbeef0000.
  - VST3: `IReaperUIEmbedInterface`.
  - CLAP: extension `"cockos.reaper_embedui"`.
  - `REAPER_FXEMBED_DrawInfo.context` is 1 = TCP, 2 = MCP, and includes dpi.
  - Source: [reaper_plugin_fx_embed.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin_fx_embed.h)
- `PCM_SOURCE_EXT_INLINEEDITOR` lets a *custom PCM source type* (`pcmsrc` registration) draw an inline editor inside its media item in the arrange view. — [reaper_plugin.h](https://github.com/justinfrankel/reaper-sdk/blob/main/sdk/reaper_plugin.h)
- 7.79 added Preferences > Plug-ins > Extensions for enabling and disabling extensions. 7.86 introduced the `.ReaperPkg` package format for installing JSFX, extensions and scripts. — [whatsnew](https://www.reaper.fm/whatsnew.txt)
- 7.82: on Linux, GTK is no longer loaded by default. Extensions can request it via `SWELL_ExtendedAPI LOAD_GTK`. — [whatsnew v7.82](https://www.reaper.fm/whatsnew.txt)
- 7.78: the API ignores `midi_reinit()` when certain extensions call it from other threads. This signals that most API calls are main-thread only. — [whatsnew v7.78](https://www.reaper.fm/whatsnew.txt)

### Inferences
- A "chord track" with custom graphics inside the arrange view has three possible C++ routes:
  - a custom `pcmsrc` "chord item" type with an inline editor drawn in a media item on a dedicated track. This is a real in-timeline UI, but complex.
  - an overlay on the trackview HWND.
  - regions in a ruler lane, which is the simplest.
- Nothing in the SDK registers JSFX/EEL2 functions from an extension. The registration list has no such type, and `APIdef_` exposes functions to ReaScript (including EEL2 *ReaScripts*), not to JSFX. JSFX to extension communication goes through `gmem` (extensions can attach via the same API as Lua) or through slider parameters (`TrackFX_GetParam`/`TrackFX_SetNamedConfigParm`).
- If the live MIDI engine is a CLAP or VST3 plugin instead of a JSFX, it can have a polished TCP/MCP-embedded UI via the embed interfaces. It still cannot see project items directly, and needs to pair with an extension.

### Gaps
- I did not check SWS or ChordGrid source to see how they draw in the arrange view. Forum and Codeberg were blocked.
- Whether `RULER_LANE_TYPE` supports lane types beyond region/marker **[unverified]**.

---

## Q5. Cross-platform, threading, undo, performance

### Takeaway
All three layers are cross-platform: JSFX and Lua run everywhere, and C++ uses SWELL/WDL on macOS/Linux, which means three binaries including ARM macOS. The main constraints are main-thread-only API calls, defer-loop UI rates, and wrapping MIDI edits in undo blocks.

### Cited Findings
- `CreateTakeAudioAccessor` must be called from the main thread. — [ReaScript API](https://www.reaper.fm/sdk/reascript/reascripthelp.html)
- 7.78: MIDI_ setters auto-mark dirty for undo. Before that, scripts needed `MarkTrackItemsDirty`. — [whatsnew v7.78](https://www.reaper.fm/whatsnew.txt)
- 7.37 fixed MIDI-learn when modal UI is created from deferred ReaScripts on macOS. — [whatsnew v7.37](https://www.reaper.fm/whatsnew.txt)
- JSFX HiDPI scaling (7.84: "scale by hidpi" for new DPI-aware UIs). — [whatsnew v7.84](https://www.reaper.fm/whatsnew.txt)
- `ext_noinit` and a non-empty `@serialize` keep state across @init. Otherwise memory is zeroed on playback start. — [js.php](https://www.reaper.fm/sdk/js/js.php)

### Inferences
- Use `Undo_BeginBlock2`/`Undo_EndBlock2` with `PreventUIRefresh(1/-1)` and `MIDI_DisableSort`…`MIDI_Sort` around bulk note writes. For large edits, prefer `MIDI_SetAllEvts` over per-note inserts.
- For the JSFX, set `ext_noinit=1` and use a non-empty @serialize so chord state survives transport start.

### Gaps
- I found no official per-platform limits documented for ReaImGui or js_ReaScriptAPI in this session.

---

## Capability matrix (feature × layer)

Legend: Yes = native and documented. Partial = possible with caveats. No = not possible. (u) = unverified this session.

| Feature | JSFX | Lua (plain) | Lua + SWS | Lua + ReaImGui + js_ReaScriptAPI | C++ extension |
|---|---|---|---|---|---|
| Live MIDI: note to chord, strum, voicing (real-time, sample-accurate) | **Yes**: midirecv/midisend(offset…), midisend_buf; ext_midi_bus | No (scripts aren't in the audio path; StuffMIDIMessage is coarse) | No | No | Only as a separate VST3/CLAP plugin; an extension itself is not in the audio path (u) |
| Read transport/tempo in engine | Yes: play_position, beat_position, tempo, ts_num | Yes: GetPlayPosition, TimeMap_* | Yes | Yes | Yes |
| "Current chord" UI in the mixer strip/TCP | **Yes**: @gfx embed, gfx_ext_flags&1, 0x100/0x200/0x400 flags, gfx_ext_retina | No | No | No (ReaImGui windows aren't embeddable in the MCP) (u) | Yes as VST3/CLAP via IReaperUIEmbedInterface / cockos.reaper_embedui |
| Read/write MIDI notes in project items | No | **Yes**: MIDI_GetAllEvts/SetAllEvts, MIDI_InsertNote, MIDI_Sort, MIDI_GetHash, CreateNewMIDIItemInProj | Yes (+BR_/FNG_ helpers) | Yes | Yes (same API, plus MIDI_eventlist on PCM_source) |
| MIDI editor context (active take, key snap readout) | No | Yes: MIDIEditor_GetActive/GetTake, GetSetting_int scale_enabled/scale_root, GetSetting_str "scale", MIDI_GetScale. **Cannot set** key snap via API | Same | Same | Same + hookcommand2 on MIDI editor section 32060 |
| Chord symbols in notation | No | Partial: write type-15 notation events (format (u)); native "Identify chords on editor grid" action | Same | Same | Same |
| Chord track aligned with timeline (native) | No | **Yes**: ruler lane (RULER_LANE_*, AddRegionOrMarker, I_LANENUMBER) with one region per chord (7.62+) | Same | Same + custom-drawn docked panel synced via GetSet_ArrangeView2; arrange overlay via JS_Composite (u, fragile) | Same, plus custom pcmsrc "chord item" with inline editor drawn in arrange view (PCM_SOURCE_EXT_INLINEEDITOR) |
| True custom arrange/ruler lane type | No | No | No | No (overlay only) | No (no SDK hook found) |
| Docked window | No (FX window only; embeds in TCP/MCP) | Yes: gfx.dock, DockWindowAddEx | Yes | Yes: ReaImGui docking | Yes: DockWindowAddEx with SWELL dialogs |
| Analyse audio for key/chords | Real-time only (FFT in @sample during playback) | Partial: CreateTake/TrackAudioAccessor + GetAudioAccessorSamples + reaper.array fft_real; slow for full songs | Same | Same | **Yes**: PCM_source::GetSamples, worker thread (u), any DSP library |
| Audition chords | Yes, if the instrument follows the JSFX on the same track (emit MIDI) | Partial: StuffMIDIMessage to VKB (mode 0/2) needs the track armed and monitored to VKB | **Yes**: CF_CreatePreview(MIDI source) + CF_Preview_SetOutputTrack + CF_Preview_Play | Same as SWS | Yes: PlayTrackPreview2Ex with preview_register_t (preview_track) |
| Share state plugin and scripts | gmem (options:gmem=name, 8M slots), sliders, @serialize | gmem_attach/read/write; TrackFX_Get/SetParam; TrackFX_Get/SetNamedConfigParm | Same | Same | Same + project state (projectconfig) |
| Persist data in project | @serialize, sliders | SetProjExtState, P_EXT on tracks/items (u), regions | Same + SNM notes | Same | projectconfig chunk |
| Expose functions to other scripts | No | No | — | — | Yes: API_/APIdef_ (callable from Lua/EEL2/Python ReaScript, not JSFX) |
| Custom actions/shortcuts | No | Each script is an action | Same | Same | Yes: custom_action, command_id, accelerator, toolbar_icon_map |
| Undo integration | sliderchange(-1) from @gfx adds an undo point | Undo_BeginBlock2/EndBlock2, PreventUIRefresh; MIDI_ setters auto-dirty (7.78) | Same | Same | Same |
| Cross-platform | Yes (no build) | Yes | Yes (SWS binaries per OS) | Yes (ReaImGui 0.10.0.5, 2026-04; js_ReaScriptAPI 1.310, 2022, unmaintained) | Yes, but build Win/macOS (x64+ARM)/Linux with SWELL; GTK opt-in on Linux (7.82) |

**Implied architecture:**
1. A JSFX real-time engine, embedded in the MCP/TCP, that shows the current chord.
2. A Lua + ReaImGui docked app for the browser, progressions and MIDI read/write, which writes a chord ruler lane of regions and talks to the JSFX through `gmem`.
3. Auditioning through SWS `CF_Preview` on the instrument track, or through the JSFX itself.
4. Later, an optional C++ extension for fast audio chord detection and native track preview. It should expose functions via `APIdef_` so the Lua UI can call them.
