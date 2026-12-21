# REAPER community chord / scale / progression tools (inventory as of Dec 2026)

Method note: the Cockos forum (forum.cockos.com / forums.cockos.com) returned a bot-check page to every fetch, so forum threads are cited only from search-engine snippets. Package metadata (author, version, dates, licence headers) was read directly from the ReaPack `index.xml` files and source files on raw.githubusercontent.com. Indexes checked: ReaTeam/ReaScripts, ReaTeam/JSFX, MPL, X-Raym, Tagirijus mirror, amagalma mirror, FTC (iliaspoulakis), Saike (JoepVanlier), tilr, Geraint Luff, me2beats, Sexan, acendan, daniellumertz, pandabot/ChordGun. The indexes for Tale, Stevie, cfillion, sockmonkey72, souk21, Rodilab, BirdBird, nvk and lewloiwc could not be fetched at the URLs tried (see Gaps).

## 1. ChordGun (pandabot) and its descendants

### Takeaway
ChordGun is the best-known free REAPER chord tool: a Lua gfx window of scale-degree chord buttons that previews and inserts chords into the MIDI editor or records into items. It is MIT-licensed but effectively unmaintained since Feb 2022. A 2026 MIT fork, "Advanced ChordGun", is active.

### Cited Findings
- ReaTeam package `pandabot_ChordGun.lua`: latest v1.9, 2022-02-03; first release 2018-11-08; 10 versions in total. — [ReaTeam ReaScripts index](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml)
- Header says `License: MIT`, with source at github.com/benjohnson2001/ChordGun (release branch). The v1.9 changelog: keeps velocity/mute/channel of selected notes, fixes Windows shortcuts, adds middle-click stop-all-notes, an optional always-on-top window (Windows), and a "mini version for small screen users". — [pandabot_ChordGun.lua](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/Various/pandabot_ChordGun.lua)
- What it does: "fires scale chords and notes into a composition, either by sequencing through the MIDI Editor or recording directly into Media Items". Keys 1-7 play the scale chords and a/s/d…, q/w/e…, z/x/c… play scale notes in three octaves. Other shortcuts change tonic, scale type, octave, chord type and inversion, and halve/double the grid. Separate actions are provided for increment/decrement of chord type, inversion and octave. — [ReaTeam index description](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml)
- Its own repo has 32 stars, 11 forks, 119 commits on `release` and 1 open issue. The repo's own ReaPack index still lists only v1.0 (2018-10-29). — [GitHub benjohnson2001/ChordGun](https://github.com/benjohnson2001/ChordGun); [ChordGun index.xml](https://raw.githubusercontent.com/benjohnson2001/ChordGun/release/index.xml)
- A fork exists at reaper-sid/ChordGun (99.7% Lua). — [GitHub reaper-sid/ChordGun](https://github.com/reaper-sid/ChordGun)
- **Advanced ChordGun** (del-paso): MIT Lua ReaScript, "inspired by" ChordGun, installable through ReaPack. It has 50+ chord types (up to 13ths, altered dominants, up to 10-note voicings) and a scrollable grid of every chord type on every scale degree. A next-chord suggestion engine tints chords by shared pitch classes and root movement, and the last 7 chords are shown as a trail. It also has arpeggiate with "Round Robin" humanize, 7 modes with Roman-numeral headers, live preview and insert into the active MIDI editor. v2.0 added per-degree octave/inversion offsets, drag-to-assign degree slots, a 3-octave clickable piano chord finder and persistent window state. 24 stars. A search snippet dates the latest commits to April–May 2026. — [GitHub del-paso/AdvancedChordGun](https://github.com/del-paso/AdvancedChordGun)
- **AccessiChords** (Timtam): GPL-3.0 scripts that inject chords for the note under the MIDI editor pitch cursor at the current grid size. It was written as an accessible (screen-reader) successor because "ChordGun scripts are not accessible for visually impaired users". ReaTeam v1.1 dates from 2020-09-15. — [AccessiChords README](https://github.com/Timtam/AccessiChords); [LICENSE (GPL v3)](https://raw.githubusercontent.com/Timtam/AccessiChords/master/LICENSE); [ReaTeam index](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml)
- ChordGun is popular in forum advice: a KVR user calls it "free in Reapack extensions for Reaper simple and effective". — [KVR thread](https://www.kvraudio.com/forum/viewtopic.php?p=8242396)

### Inferences
- The main ChordGun file has no `gfx.`/ImGui calls (grep count 0). It is a metapackage loader, and the GUI lives in bundled files. Its screenshot and era (2018) point to plain Lua gfx, but this was not confirmed by reading the GUI code.
- ChordGun's feature set (diatonic pads, keyboard shortcuts, insert at cursor) is the baseline any new tool must beat. Advanced ChordGun shows the community already extending it toward Scaler-style grids and suggestions.

### Gaps
- Exact last commit date on benjohnson2001/ChordGun: the GitHub API was not reachable from this session.

## 2. ChordGrid by PhaseLab Audio ("phaselab")

### Takeaway
ChordGrid is a free, closed-source, native (compiled) REAPER extension for macOS and Windows. It is the most Scaler-like REAPER-specific tool found: scale-degree grid, piano roll, chord pads, progression generator and library, voice leading, reharmonize and next-chord suggestions. It is donationware, with a €5+ Support Key that removes the nag message and unlocks themes.

### Cited Findings
- Product name: "CHORDGRID – Chord Progression Editor for REAPER". Summary: "A free native chord progression editor for REAPER, featuring a scale-based grid, piano roll, playable chord pads, progression generator, creative harmony tools and detailed chord editing. Available for macOS and Windows." Price is 0, plus an optional "Support Key" option at +500 cents (€5). Rating 5.0 from 4 ratings. — [Gumroad product page (raw page JSON)](https://phaselabaudio.gumroad.com/l/chordgrid)
- The page describes "a free native REAPER extension" that "works directly with REAPER's MIDI items and your existing instruments" with no proprietary sound engine. There are three views: Scale View (draw, move and resize chords on a grid organized by scale degree), Piano Roll (voicings and inversions) and Chord Pads. — [Gumroad](https://phaselabaudio.gumroad.com/l/chordgrid)
- Chord controls: velocity, strum, gate length, number of voices, inversions, octave placement, bass and top-note octave doubling, chord types and extensions. Creative tools: Voice Lead, Random Voicing, Reharmonize, Add Next (suggestions), Humanize, Quantize. — [Gumroad](https://phaselabaudio.gumroad.com/l/chordgrid)
- The library has "over 60 chord progressions" (Ambient, Cinematic, Jazz, Soul, Pop). The generator works from key/scale, style, rhythmic structure and harmonic complexity. Other features: custom shortcuts, mouse and trackpad gestures, UI scaling, dark/light themes, an "integrated MIDI chord performance workflow" and undo/redo. — [Gumroad](https://phaselabaudio.gumroad.com/l/chordgrid)
- Platforms: macOS (Apple Silicon and Intel) and Windows x64, delivered as native installers. It is opened from the Actions menu after restarting REAPER. — [Gumroad](https://phaselabaudio.gumroad.com/l/chordgrid)

### Inferences
- "Native extension" plus installers, an Actions-menu entry and Mac/Win-only support suggest a C++ `reaper_*.dylib/.dll` with its own UI. No Linux build is offered.
- ChordGrid is the direct free competitor to EON Chords. Areas it does not claim to cover: audio or MIDI key/chord detection from existing material, live MIDI-FX (JSFX) chord follow, a persistent chord track, and Linux support.

### Gaps
- UI toolkit (ReaImGui, SWELL/LICE, JUCE, etc.), release date and version history are not stated on the page. The Gumroad page carries no explicit date. No source code or licence text was found. No forum thread was found by search.

## 3. FTC (FeedTheCat / Ilias-Timon Poulakis): Lil Chordbox and Chordbox

### Takeaway
These are the most actively maintained open chord-detection tools for REAPER (MIT, updated Nov 2026). They detect chords from MIDI items, selections, cursor position and live MIDI input, show the name and Roman-numeral degree (key taken from the MIDI editor key snap), and export a "chord track" as regions, markers, take markers, text events or an empty-item track.

### Cited Findings
- `Lil Chordbox.lua`: `@license MIT`, v2.7.2, 2026-11-11, first release 2022-02-14, 45 versions. "Adds a little box to the MIDI editor that displays chord information." — [FTC ReaPack index](https://raw.githubusercontent.com/iliaspoulakis/Reaper-Tools/master/index.xml); [source](https://raw.githubusercontent.com/iliaspoulakis/Reaper-Tools/master/MIDI%20editor/Lil%20Chordbox.lua)
- `Chordbox.lua` (transport bar version): `@license MIT`, v1.3.2, 2026-11-11, first release 2026-07-09, 12 versions. — [FTC index](https://raw.githubusercontent.com/iliaspoulakis/Reaper-Tools/master/index.xml); [source](https://raw.githubusercontent.com/iliaspoulakis/Reaper-Tools/master/Transport/Chordbox.lua)
- Repository licence: MIT, Copyright (c) 2020 iliaspoulakis. — [LICENSE](https://raw.githubusercontent.com/iliaspoulakis/Reaper-Tools/master/LICENSE)
- Implementation (Lil Chordbox source): it draws into the MIDI editor window through js_ReaScriptAPI (`JS_LICE_*`, `JS_Window_FindChildByID`, `JS_Window_ScreenToClient`). It reads notes via `MIDIEditor_GetTake`/`MIDIEditor_EnumTakes`. Settings include compact, inversions, omissions, solfege, sharps auto-detect and degree mode. `GetChordDegree` builds Roman numerals (lower case for minor, "o" diminished, "+" augmented, 6/64 inversions) from the key-snap root and scale. Export functions are `CreateChordProjectRegions`, `CreateChordProjectMarkers`, `CreateChordTakeMarkers` and `MIDI_InsertTextSysexEvt` (text events). — [Lil Chordbox.lua](https://raw.githubusercontent.com/iliaspoulakis/Reaper-Tools/master/MIDI%20editor/Lil%20Chordbox.lua)
- Chordbox (released July 2026) detects from live MIDI keyboard input, the edit cursor, the play cursor or the mouse cursor, and can combine multiple selected items or tracks. It can be moved, resized and recoloured per theme. It exports as a chord track, project regions, project markers or take markers. Reapertips notes the chord track is "a regular track with empty items named after the chords, not a Cubase-style chord track that plays back." — [Reapertips, 2026-08-10](https://reapertips.com/post/level-up-your-transport-bar-with-gridbox-and-chordbox-for-reaper)

### Inferences
- This is the strongest MIT-licensed reference for chord-naming logic (inversions, omissions, degree spelling, sharps/flats auto-detect) and for exporting chord labels to regions or text events. It is directly studyable and reusable with attribution.
- It depends on js_ReaScriptAPI for embedding in the MIDI editor. EON Chords would need the same dependency, or its own native extension, for in-editor overlays.

### Gaps
- No audio-based detection is in these scripts (MIDI only).

## 4. Other ReaScripts (Lua/Python) for chords, scales and harmony

### Takeaway
Most other chord and scale ReaScripts are small, single-purpose and old (2016–2018): scale-mute/delete, diatonic duplicate, a URL-based chord finder, and Lokasenna's Theory Helper (GPLv3, 2017). MPL keeps maintaining small chord-voicing actions. ReaChorder/GuitarChorder (Python) are all-rights-reserved.

### Cited Findings
- **Lokasenna Theory Helper** v1.40 (2017-08-28, 17 versions). It offers scale search by notes, a list of "legal chords for a given key/scale", and auto-harmonizing a scale. It needs SWS and uses Lokasenna_GUI (gfx), "Licensed under the GNU GPL v3". Distributed via the amagalma mirror of ReaTeam. — [amagalma index](https://raw.githubusercontent.com/amagalma/ReaScripts/master/index.xml); [source](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/MIDI%20Editor/Lokasenna_Theory%20Helper.lua)
- **Lokasenna scale actions** (ReaTeam, 2016–2018): mute or delete selected/all notes outside the current scale, duplicate selected notes diatonically (v1.5.1, 2018), and convert the current scale to an ix_scale file. — [ReaTeam index](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml)
- **Mordi "Search selected notes in chord finder"** v1.2 (2022) builds a URL for scales-chords.com from the selected notes. There is also a scale-finder twin (Mordi & AHmusic, 2016). — [ReaTeam index](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml); [reaper.blog 2016 article](https://reaper.blog/2016/04/identify-scales-chords-instantly-with-free-reascripts/)
- **MPL (Michael Pilyavskiy)** chord actions: "Chord voicing - randomize" (v1.03, 2025-10-14); select higher/lower notes and select higher/lower note under play cursor (v1.05, 2025-12-16); "Chord - reverse positions" (2025-10-14); "Snap selected notes to scale" and "Snap takes to scale" (2017). There is no "mpl Chord Generator" in the current MPL index. — [MPL index](https://raw.githubusercontent.com/MichaelPilyavskiy/ReaScripts/master/index.xml)
- **me2beats** (2017): select or toggle the chord under the mouse, shuffle notes preserving chords. — [me2beats index](https://raw.githubusercontent.com/me2beats/reapack/master/index.xml)
- **Flaneurette ReaChorder** (Python, v2.3, 2026-07-22) generates songs from song formula, key and major/minor, using the circle of fifths. It randomizes inversions, melodies, bass lines and drums, and needs Python and SWS. The licence is "ALL RIGHTS RESERVED… MAY NOT BE SOLD, DISTRIBUTED, EMBEDDED OR ALTERED WITHOUT EXPLICIT PERMISSION". **GuitarChorder** (v2.1, 2026-07-22) draws MIDI guitar chords with picking and strumming styles. — [ReaTeam index](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml)
- **BuyOne "Split selected MIDI item at every note or chord"** v1.3 (2025-05-03). **Starshine "Starmidi"**: microtonal scales using lanes as a piano roll (beta, 2024). — [ReaTeam index](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml)
- **ReaTrak Studio** (KVR thread) is described as giving a chord track in REAPER that "uses the top Region lane while allowing you to use the other lanes as normal regions". KVR users call ReaTrak "more complex" and "overkill" for simple needs. — [KVR "Chord Track for REAPER ReaTrak Studio"](https://www.kvraudio.com/forum/viewtopic.php?t=513804); [KVR thread](https://www.kvraudio.com/forum/viewtopic.php?p=8242396)
- Forum snippets mention a "chord track by xupang" (forum thread t=285103), described by a 2025 poster as "good for adding diatonic chords, but that's it". — [Cockos forum search snippet, "Chord Track Feature in Reaper (like Studio One)"](https://forums.cockos.com/showthread.php?p=2882285)

### Inferences
- In the checked indexes, no Hooktheory importer was found from X-Raym, Stevie, Thonex, Tagirijus or cfillion. A dedicated "Show chord names" action is also absent, apart from FTC's tools and Mordi's URL lookup.
- Writing chord names as regions or text events is an established convention (FTC, ReaTrak, xupang). EON Chords should be compatible with it, for example by reading and writing the same region or text-event labels.

### Gaps
- The xupang chord-track script and ReaTrak could not be inspected (forum blocked). Licence and maintenance status are unknown.
- A search snippet mentioned an audio chord-extraction script using Sonic Annotator and the Chordino VAMP plugin. The source page was not identified, so it is unverified.
- Hooktheory-import scripts: none found.

## 5. JSFX (real-time MIDI effects)

### Takeaway
No major JSFX developer (Saike, tilr, Geraint Luff, mschnell, X-Raym) ships a chord-detection or Scaler-style JSFX. What exists: Geraint Luff's MIDI Harmony (octave-folding and re-casting chords, 2023), ALBtheALBatross's MIDI Chord Strummer (2025), Shawn Bulen's GPL Harmonist/ChordGen/Transposer JSFX, X-Raym's scale CC mapper, and the experimental MIT "Akkorder" JSFX+ReaImGui chord-follow system (Oct 2026), which uses gmem to share a chord track.

### Cited Findings
- **Akkorder** (m-lab, Codeberg), MIT. It is a Studio One-style chord/scale follow system: a track named "Chord Track"/"Chords"/"Akkord" defines harmony. A ReaImGui Lua script conforms selected MIDI items into a new take, with Parallel, Narrow (voice-led), Scale, Bass and Diatonic modes. JSFX instances share chord state via `gmem` in three roles: Chord Track (broadcast), Chord Follower (transform incoming MIDI) and Standalone (local detection). Detection is bass-aware and densest-first. v4.1.0; last commit 2026-10-20; 0 stars; "experimental". — [Codeberg m-lab/akkorder](https://codeberg.org/m-lab/akkorder)
- **Geraint Luff "MIDI Harmony"** v1.0.5 (2023-07-31) shifts MIDI notes by octaves to fit a target range. It has chord mode, a sequencer/arpeggiator, and a MIDI-input mode where a second channel (16) defines the target chord or scale, to "re-cast it into a different scale or a different chord". — [Geraint Luff index](https://raw.githubusercontent.com/geraintluff/jsfx/master/index.xml)
- **ALBtheALBatross "MIDI Chord Strummer"** v2.0-1 (2025-09-17, ReaTeam JSFX) offers up/down strum with speed and velocity curves, skip end notes, keyswitches and a "Ring Current Notes" key. — [ReaTeam JSFX index](https://raw.githubusercontent.com/ReaTeam/JSFX/master/index.xml); [source](https://raw.githubusercontent.com/ReaTeam/JSFX/master/MIDI/albthealbatross_MIDI%20Chord%20Strummer.jsfx)
- **ee33 "Triggered Random Modal Riffer"** (2021) builds riffs from modal scales on a MIDI trigger. — [ReaTeam JSFX index](https://raw.githubusercontent.com/ReaTeam/JSFX/master/index.xml)
- **Shawn Bulen (sbulen/ReaScripts)**, repo-level GPL-3.0: `sjrb-MIDI-Harmonist.jsfx` (real-time chords for jamming: set chord, scale and intervals) and `sjrb-MIDI-ChordGen.jsfx` (real-time chords for exploring keys). There is also `sjrb-MIDI-Transposer.jsfx` (key/scale to key/scale). — [GitHub sbulen/ReaScripts](https://github.com/sbulen/ReaScripts)
- **X-Raym "MIDI CC Mapper (scale)"** JSFX v1.1 (2023-12-13). — [X-Raym index](https://raw.githubusercontent.com/X-Raym/REAPER-ReaScripts/master/index.xml)
- The Saike (Joep Vanlier) index has no chord or scale tool. The nearest is `saike_midi_arp.jsfx` v0.44 (2025-06-05), and Swellotron was updated 2026-10-17. tilr's index likewise has no chord or scale tools. — [Saike index](https://raw.githubusercontent.com/JoepVanlier/JSFX/master/index.xml); [tilr index](https://raw.githubusercontent.com/tiagolr/tilr_jsfx/master/index.xml)
- Stock/IX: a Cockos-wiki-derived snippet describes a "MIDI Note constrain" effect that replaces or blocks notes using a scale file in REAPER's Data folder (ix_scales). A third-party resource list names "MIDI Chordizer" and "MIDI Chord Splitter". — [search snippet of Cockos Jesusonic Effects Documentation](https://www.cockos.com/wiki/index.php/Jesusonic_Effects_Documentation); [rmmedia JSFX resource](https://rmmedia.ru/attachments/233231/)
- "Chordback JSFX" by Paul Heams is cited as the chord-recognition basis of the Grand Staff MIDI Visualizer (VST). — [Grand Staff MIDI Visualizer](https://sites.google.com/view/brynjarsoftware/grandstaffmidivisualizer)

### Inferences
- A JSFX "chord track broadcaster plus follower via gmem" architecture is proven feasible (Akkorder). EON Chords could use the same pattern for live chord-follow on MIDI tracks, which ChordGrid does not advertise.
- A polished JSFX with gfx UI that detects and displays chord names from live MIDI input appears to be an open gap. Chordback is the only named precedent and could not be located.

### Gaps
- The exact list of stock Cockos MIDI JSFX that deal with chords could not be verified: the Cockos wiki redirected and the stock JSFX are not in a public repo. Check `<REAPER>/Effects/IX` and `<REAPER>/Effects/MIDI` locally.
- Tale's JSFX index and Sonic Anomaly / TJF repos were not checked (URLs failed or were not tried). Licence and date of Chordback are unknown.

## 6. What REAPER users ask for (chord track / Scaler-like features)

### Takeaway
A native chord track has been requested repeatedly since at least 2015 and is still absent. Users want Studio One/Cubase-style chord tracks that detect chords from MIDI and audio, have tracks "follow" the chord track, snap MIDI to chord tones, and integrate with Melodyne/ARA. No Cockos commitment was found.

### Cited Findings
- July 2025 "Chord Track Feature in Reaper (like Studio One)" asks for a dedicated chord track that detects chords from dropped MIDI or audio. A reply says xupang's script is diatonic-only and that the feature "has been requested for years". — [Cockos forum (search snippet)](https://forums.cockos.com/showthread.php?p=2882285)
- "Reaper Chord Track (ARA Dreams?)" asks for "an option on each track to follow Chord track, snap midi to chord notes" and for sending chord data to Melodyne. — [Cockos forum (snippet)](https://forums.cockos.com/showthread.php?p=2726777)
- "Better ARA features" (2020): "Implement chord detection via Melodyne, this would also make a much needed chord track implemented". — [Cockos forum (snippet)](https://forum.cockos.com/showthread.php?t=240875)
- "What Features are you Hoping/Looking forward to in Reaper 8": "I would love to see a chord track and chord track follow feature." — [Cockos forum (snippet)](https://forums.cockos.com/showthread.php?p=2864188)
- "REAL TIME Chord identifier" (2020) and "chord track in reaper" (2015); one reply says an extension "would be a big job to code". — [Cockos forum t=?p=2380401](https://forums.cockos.com/showthread.php?p=2380401); [Cockos forum t=164497](https://forums.cockos.com/showthread.php?t=164497)
- Reapertips stresses that Chordbox's exported chord track does not play back, unlike Cubase's. — [Reapertips](https://reapertips.com/post/level-up-your-transport-bar-with-gridbox-and-chordbox-for-reaper)
- Cross-DAW comment: a Cakewalk poster claims REAPER "has a script that basically does the same thing [as Scaler] for free"; a reply notes Scaler works in any DAW. — [Cakewalk forum](https://discuss.cakewalk.com/topic/80234-question-is-scaler-2-worth-it-for-35/page/2)

### Inferences
- Unmet needs, in order of how often they appear: (1) a chord track that drives or follows other tracks during playback; (2) chord and key detection from audio (not just MIDI); (3) non-diatonic and borrowed-chord support in chord-track scripts; (4) snap/conform MIDI to chord tones; (5) live chord identification from MIDI input. FTC covers (5) and MIDI labelling, Akkorder experimentally covers (1) and (4), and ChordGrid covers authoring. None covers (2) inside REAPER.

### Gaps
- Full thread contents and any Cockos staff replies were inaccessible because of the forum bot check. r/Reaper threads were not surfaced by search.

## 7. Licences and reusability

### Takeaway
MIT tools to study or reuse (with attribution) include ChordGun, Advanced ChordGun, Lil Chordbox/Chordbox and Akkorder. GPLv3 tools include Lokasenna Theory Helper, AccessiChords and the sbulen JSFX; reusing their code would force GPL on the derived file or bundle. ReaChorder/GuitarChorder are all-rights-reserved, and ChordGrid is closed source.

### Cited Findings
- MIT: ChordGun ([header](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/Various/pandabot_ChordGun.lua)), Advanced ChordGun ([GitHub](https://github.com/del-paso/AdvancedChordGun)), FTC Lil Chordbox/Chordbox ([LICENSE](https://raw.githubusercontent.com/iliaspoulakis/Reaper-Tools/master/LICENSE)), Akkorder ([Codeberg](https://codeberg.org/m-lab/akkorder)).
- GPLv3: Lokasenna Theory Helper ([source header](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/MIDI%20Editor/Lokasenna_Theory%20Helper.lua)), AccessiChords ([LICENSE](https://raw.githubusercontent.com/Timtam/AccessiChords/master/LICENSE)), sbulen JSFX ([GitHub](https://github.com/sbulen/ReaScripts)).
- All rights reserved: Flaneurette ReaChorder ([ReaTeam index text](https://raw.githubusercontent.com/ReaTeam/ReaScripts/master/index.xml)).
- Closed and free: ChordGrid ([Gumroad](https://phaselabaudio.gumroad.com/l/chordgrid)).

### Inferences
- If the ReaKit FX bundle is not GPL, limit reuse to MIT sources (FTC chord naming, Akkorder gmem/follow modes, ChordGun interaction model) and treat GPL tools as reference only.

### Gaps
- Licence not verified for: MIDI Chord Strummer (no licence line seen in the first 40 lines), Geraint Luff JSFX (LICENSE fetch failed), MPL scripts, me2beats, Mordi, xupang, ReaTrak, Chordback.

### Summary table

| Name | Author | Type | What it does | Licence | Last update | Reusable? |
|---|---|---|---|---|---|---|
| ChordGun | pandabot (Ben Johnson) | Lua (gfx, inferred) | Scale-degree chord/note pads, preview, insert into MIDI editor or record; key shortcuts | MIT | v1.9, 2022-02-03 (stale) | Yes |
| Advanced ChordGun | del-paso | Lua | ChordGun++: 50+ chord types, full grid, suggestion engine, arp/humanize, piano finder | MIT | ~Apr–May 2026 | Yes |
| AccessiChords | Timtam | Lua | Accessible chord injection at pitch cursor | GPL-3.0 | v1.1, 2020-09-15 (stale) | Copyleft only |
| ChordGrid | PhaseLab Audio (phaselab) | Native C++ extension (Mac/Win) | Scale grid, piano roll, pads, 60+ progression library, generator, voice-lead, reharmonize, next-chord | Closed, free (donation key) | 2026 (exact date unknown) | No |
| Lil Chordbox | FTC (Ilias-Timon Poulakis) | Lua + js_ReaScriptAPI (LICE overlay) | Chord name + Roman degree in MIDI editor; live input; export to regions/markers/take markers/text events | MIT | v2.7.2, 2026-11-11 | Yes |
| Chordbox | FTC | Lua + js_ReaScriptAPI | Transport-bar chord display from live input, cursors, multi-item; export chord track/regions/markers | MIT | v1.3.2, 2026-11-11 | Yes |
| Theory Helper | Lokasenna | Lua (Lokasenna_GUI gfx) + SWS | Scale search, legal chords per key, auto-harmonize | GPL-3.0 | v1.40, 2017-08-28 (dead) | Copyleft only |
| Scale mute/delete/diatonic duplicate | Lokasenna | Lua | Scale-based note filtering/duplication | Not verified | 2016–2018 (dead) | Unknown |
| Search notes in chord/scale finder | Mordi / AHmusic | Lua | Opens scales-chords.com with selected notes | Not verified | 2022 / 2016 | Unknown |
| Chord voicing / Snap to scale actions | MPL | Lua | Randomize voicing, select top/bottom notes, reverse chord, snap to scale | Not verified | 2025-12-16 | Unknown |
| Chord select/shuffle | me2beats | Lua | Select chord under mouse, shuffle preserving chords | Not verified | 2017 (dead) | Unknown |
| ReaChorder / GuitarChorder | Flaneurette (A. van den Heetkamp) | Python + SWS | Song/progression generator via circle of fifths; guitar chord drawing | All rights reserved | v2.3 / v2.1, 2026-07-22 | No |
| xupang chord track | xupang | Script (type unverified) | Diatonic chord track | Unknown | ~2023–2025 (unverified) | Unknown |
| ReaTrak Studio | (unverified) | Script suite | Chord track on top region lane, arranger | Unknown | Unknown | Unknown |
| Akkorder | m-lab | JSFX (gmem) + ReaImGui Lua | Chord track broadcast/follow, conform MIDI (5 modes), live detection | MIT | v4.1.0, 2026-10-20 (experimental) | Yes |
| MIDI Harmony | Geraint Luff | JSFX | Fold or re-cast notes into a target chord/scale/range; arp | Not verified | v1.0.5, 2023-07-31 | Unknown |
| MIDI Chord Strummer | ALBtheALBatross | JSFX | Guitar-style strum of held chords, keyswitches | Not verified | v2.0-1, 2025-09-17 | Unknown |
| Harmonist / ChordGen / Transposer | Shawn Bulen (sbulen) | JSFX | Real-time chord generation from single notes; key transposer | GPL-3.0 | Not shown | Copyleft only |
| Triggered Random Modal Riffer | ee33 | JSFX | Modal riffs on MIDI trigger | Not verified | 2021-04-18 | Unknown |
| MIDI CC Mapper (scale) | X-Raym | JSFX | Map CC to scale | Not verified | 2023-12-13 | Unknown |
| MIDI Note Constrain (stock IX) | Cockos/IX | JSFX (stock) | Constrain/block notes to scale file | Cockos stock | Ships with REAPER | Reference only |
| Chordback | Paul Heams | JSFX | Chord recognition (per third-party mention) | Unknown | Unknown | Unknown |
