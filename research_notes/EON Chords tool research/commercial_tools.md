# Commercial & Free Chord/Harmony Tools: Competitive Landscape (as of Dec 2026)

Scope: plugins and DAW built-ins relevant to planning "EON Chords" (free REAPER chord tool: live chord trigger + progression library + chord track + key/chord detection from MIDI/audio + writing MIDI into items). Research done 2026-12-21, about 20 web lookups. Several sources are affiliate roundups with inconsistent prices. These are flagged where used.

## Scaler 3: release, features, changes from Scaler 2, price, complaints

### Takeaway
Scaler 3 (Scaler Music, released 25 March 2025, $99 list, often $69-79 on sale) is the market leader. It went from "chord browser + drag" to a mini-DAW with plugin hosting, a multi-lane Arrange timeline synced to a chord track, "Motions" (phrases, melodies, basslines) and modulation pathways. Its weak spots are detection accuracy, chord entry and drag UX regressions from Scaler 2, backward compatibility, and REAPER-specific MIDI drag and output problems.

### Cited Findings
- Released 25 March 2025; VST2, VST3, AU, AAX and Standalone on PC and Mac; intro price $79, then $99; upgrade $29 through the original vendor. — [KVR](https://www.kvraudio.com/news/scaler-music-releases-scaler-3-vst-au-aax-standalone-63331)
- Scaler 3 feature list per KVR:
  - Chord Sets organized by artist and mood, with suggested parent scales and next chords.
  - Hosts third-party VST/AU instruments and FX on Chord Tracks and MIDI Lanes.
  - Multitrack Arrange: a multi-lane timeline (chords, melody, bass, phrases) synced to the chord track.
  - Explore page with scale-agnostic progressions by feel (Dark, Bright and so on).
  - Colors page: voicings plus parallel and relative alternatives.
  - Motions (Phrases, Performances, Melodies, Basslines, plus a new "Passages" type) with mood tags.
  - Circle of Fifths alternatives.
  - Modulation pathways using secondary scale, modal interchange, mediant and neo-Riemannian methods.
  - A note editing matrix for Motions; MIDI lanes can follow chords or run independently, with range, density, pitch and clip rotation controls.
  — [KVR](https://www.kvraudio.com/news/scaler-music-releases-scaler-3-vst-au-aax-standalone-63331)
- Detects chords, keys and scales from MIDI or audio. Ships 1,000+ chord sets by mood, artist and genre, and 929 Motions at launch. Sends MIDI to other tracks, syncs multiple instances, and "Divisi" splits chord voices across instruments. — [themusic.tech review](https://themusic.tech/company/scaler)
- v3.4.0 (11 Nov 2026) replaced Suggest with "Discover" and "Variations", added Diatonic, Borrowed and Adventurous suggestion modes, plus 30 Explore "constellations" across 10 new genres and selectable Sketch Lanes. — [themusic.tech](https://themusic.tech/company/scaler)
- Pricing in Dec 2026: $99 list, $79 in the 10 Dec 2026 holiday sale; education $49 on sale; Scaler 2 upgrade $39 list or $29 on sale; 14-day full trial; online account activation; separate iPad (AUv3) purchase. — [themusic.tech](https://themusic.tech/company/scaler). Beat Community listed a $69 desktop sale in Nov 2026. — [The Beat Community](https://thebeatcommunity.com/2026/11/12/scaler-3-has-been-updated-on-offer-2/)
- Changes from Scaler 2: the Arrange page, Motions, plugin hosting, a larger library, and removal of the 8-chord drag-and-drop limit. The reviewer says Scaler 3 is less worth it if you only used Scaler for basic chord drag-and-drop. — [Audioblob](https://audioblob.com/scaler-3-review-and-first-impressions/)
- Complaints from users on the official Scaler 3 feedback thread:
  - Dragged chords "turn into augmented chords" or land in the wrong slot, and chord entry feels less solid than in Scaler 2.
  - Slash chords such as G/F are hard to enter.
  - Voicing drops the chosen bass inversion.
  - Arranger progressions disappear after a single edit.
  - Calls to "rethink the interface", which the developer pushed back on.
  - Scaler 2.9 projects and chord sets do not open in Scaler 3.
  - Audio detection is "hit-and-miss", with requests for Melodyne ARA integration and better detection from melody.
  — [Scaler forum feedback p.10](https://forum.scalermusic.com/t/scaler-3-user-feedback-suggestions/20730?page=10)
- REAPER-specific problems reported on the Scaler forum:
  - Drag into REAPER fails about half the time for one user.
  - Drags import twice, stacked on top of each other (also seen with other drag plugins).
  - Dragging a REAPER clip into Scaler 3.2 does nothing, although a file from Explorer works.
  - Slash-bass is lost in exported chord-name markers.
  - On REAPER 7.6.1, Scaler 3 emits no MIDI to the host when notes are played from its UI.
  - Hangs and crashes with 3.2; loop sync loss on Windows 11.
  Other users report no problems. — [Scaler forum REAPER tag](https://forum.scalermusic.com/tag/Reaper), [drag into Scaler 3.2](https://forum.scalermusic.com/t/drag-and-drop-midi-clips-from-reaper-into-scaler-3-2/24067), [no MIDI output](https://forum.scalermusic.com/t/scaler-3-plugin-no-midi-output-to-daw/24367), [slash notes in markers](https://forum.scalermusic.com/t/drag-doesnt-seem-to-include-slash-notes-for-midi-markers/7661), [barriers in REAPER](https://forum.scalermusic.com/t/reaper-has-these-barriers-to-doing-basic-things/10522), [loop sync](https://forum.scalermusic.com/t/perte-de-synchro-midi-en-boucle-sur-reaper-windows-11-lost-of-midi-synchronization-in-a-loop-in-reaper/24671)
- A Jan 2025 pre-order article quoted $49, which conflicts with every other source and is probably an outlier. — [WeRaveYou](https://weraveyou.com/2025/01/scaler-3-plugin-features-price-release-date/)

### Inferences
- Scaler's pain points in REAPER all come from a plugin talking to the DAW from outside: drag-and-drop, MIDI out to the host, and chord-name markers. A native REAPER tool that writes straight into items and takes through the API, and creates real project markers or regions, avoids that whole class of bugs. This is EON Chords' clearest edge.
- Scaler's chord track lives inside the plugin, not in the DAW. A true REAPER-timeline chord track (regions, markers or a dedicated track) that other tracks can follow would be a differentiator.
- Detection accuracy, especially from audio, is a known weakness even at the top. EON can compete by making detection easy to correct (editable chord lane) rather than claiming perfect accuracy.

### Gaps
- No source confirmed Scaler 3's current status for MPE, "Scaler Control", keyswitch/"Bind" mode, built-in sound library size, or CPU complaints. These existed in Scaler 2 according to model memory, which is unverified, so check the Scaler 3 manual.
- No Reddit-specific Scaler 3 threads surfaced in search.

## Other third-party chord tools

### Takeaway
The field splits into four groups: (a) all-in-one composers (Scaler 3, Captain Plugins Epic); (b) cheap live chord triggers (Cthulhu, InstaChord 2, Chord Prism 2, free Ripchord); (c) chord-to-pattern reshapers (ChordPotion); (d) browser or education tools (Hookpad). Only Scaler, among plugins, clearly advertises audio chord detection. Free options are trigger-only (Ripchord) or analysis-only (Dusk Audio Chord Analyzer).

### Cited Findings
- **Captain Plugins Epic (Mixed In Key)**:
  - Five plugins: Chords, Melody, Deep, Beat, Play. Chords sets the key and scale for Melody and Deep, imports MIDI, and allows on-canvas edits and velocity changes.
  - Claimed ~96,000+ progressions and 250+ instruments.
  - $99 with a $29 upgrade; this is 2023-era pricing, unconfirmed for 2026.
  — [rekkerd](https://rekkerd.org/mixed-in-key-releases-captain-plugins-epic-plugin-suite), [Mixed In Key](https://mixedinkey.com/captain-plugins/captain-plugins-epic-welcome)
- Captain Play triggers chords live from a computer or MIDI keyboard. "Sync" aligns Captain Chords to the DAW timeline, and the Captain plugins sync to each other. The official page does not mention audio chord detection. — [Mixed In Key](https://mixedinkey.com/captain-plugins/)
- Captain Chords is sold only in the Epic bundle; one roundup calls it a subscription. Features listed: next-chord suggestions, genre rhythms, a hit-song progression library, MIDI import. No free trial, 30-day money back. — [royaltyfreemusichub](https://royaltyfreemusichub.com/best-chord-and-melody-plugins/), [musehub](https://www.musehub.com/learn/best-chord-progression-generators)
- **Cthulhu (Xfer)**: $39; VST, AU and AAX; 150+ chord memory presets that you can record or import as MIDI; polymetric arpeggiator with an 8-step sequencer whose lanes run at independent lengths. It "doesn't suggest progressions". — [royaltyfreemusichub](https://royaltyfreemusichub.com/best-chord-and-melody-plugins/)
- **InstaChord 2 (W. A. Production)**:
  - $89 list, $12.90-14.90 on sale in Dec 2026; VST, VST3, AU, AAX.
  - 60+ chord shapes, 24 chord keys, custom chords learned from MIDI.
  - Pattern Editor for strums and arpeggios, five hold modes, MIDI drag.
  - Steeper learning curve; MIDI only, no sound.
  — [royaltyfreemusichub](https://royaltyfreemusichub.com/best-chord-and-melody-plugins/)
- **Chord Prism 2 (Mozaic Beats)**: $49.99 list, $29.99 sale. One key plays a triad, 7th or 9th with chosen inversion and voice leading. Strum, repeat and velocity FX. Tracks share key, scale and chord. Genre presets. — [royaltyfreemusichub](https://royaltyfreemusichub.com/best-chord-and-melody-plugins/)
- **Ripchord (Trackbout)**: free and open source. One-note chord trigger, user presets, MIDI import into presets, reads MPC chord progression files, strum and humanize. Mac AU/VST3, Windows VST3 (v2.7.0). — [royaltyfreemusichub](https://royaltyfreemusichub.com/best-chord-and-melody-plugins/)
- **ChordPotion (FeelYourSound)**: reshapes existing chord input into patterns rather than generating progressions; ~$57. — [chordcreate / roundup](https://chordcreate.com/blog/best-chord-progression-generators), [musehub](https://www.musehub.com/learn/best-chord-progression-generators) (affiliate roundups)
- **Hookpad (Hooktheory)**: browser app, no plugin. Diatonic chord palette, colour-coded chords and melody, MIDI keyboard input; paid plan adds MIDI and MP3 export. Standard plan is $7.99/month or $199 lifetime. The "Aria" AI add-on (+$14.99/month) writes chords and melody, and users call it too expensive and prefer one-time pricing. — [Hooktheory](https://www.hooktheory.com/hookpad/plus), [Hooktheory forum](https://forum.hooktheory.com/t/hook-theory-aria-too-expensive-i-think/8913)
- **Dusk Audio Chord Analyzer** (Apr 2026, free): real-time MIDI chord ID across 45 chord types, Roman numeral and function, inversions and slash notation, three-tier next-chord suggestions, session recording with JSON export. VST3 (Windows, Linux), AU, LV2. — [Bedroom Producers Blog](https://bedroomproducersblog.com/2026/04/02/dusk-audio-chord-analyzer/)
- **ChordGrid (PhaseLab Audio)**: the Gumroad product title is "CHORDGRID – Chord Progression Editor for REAPER". No other content could be retrieved, so features, price and format are unknown. — [Gumroad](https://phaselabaudio.gumroad.com/l/chordgrid)
- Roundups place Cthulhu as the budget pick for chord triggering and arpeggios (not for discovering progressions), and recommend Chord Prism 2 for one-finger chords. — [musehub](https://www.musehub.com/learn/best-chord-progression-generators)

### Inferences
- Live-trigger plugins are a commodity: Ripchord is free and Cthulhu costs $39. EON's trigger only needs parity (chord memory, strum, humanize, voice leading). The value comes from combining trigger, library, chord track, detection and write-to-item in one free, REAPER-native package. Nobody does that for REAPER.
- The free Dusk Analyzer shows that real-time MIDI chord ID with Roman numerals and suggestions is now expected as a free feature.

### Gaps
- No verified current info on Chordz, Orb Producer, "Odin", Harmony Navigator, Melodyne chord detection, Mixed In Key key detection, Antares Auto-Key, Komplete Kontrol scale/chord modes, or Captain Chords' audio detection. The search budget ran out, so these are not researched rather than confirmed absent.
- ChordGrid details (the closest direct REAPER competitor) are unknown. The Gumroad page did not render, so a manual visit is needed.

## DAW built-ins: what each lets you do with chords

### Takeaway
Cubase, Studio One/Fender Studio Pro and Logic Pro 12 each have a global chord track that detection can fill and that MIDI and some audio can follow. Studio One goes furthest on audio reharmonization; Cubase does it for monophonic audio via VariAudio. Logic 12 added "Chord ID" (Jan 2026) feeding Session Players. Ableton 12 and FL Studio have scale awareness and progression generators but no follow-able chord track. REAPER has none of this natively, which is EON's opening.

### Cited Findings
- **Logic Pro 12** (available by 28 Jan 2026), Chord ID:
  - Analyzes audio, MIDI or Voice Memos, transcribes chords and harmonic rhythm into the Chord Track. Imperfect on dense material but easy to correct. Apple Sound Library loops come pre-analyzed.
  - Session Players (including new Synth Chord and Bass Synth players) and the Step Sequencer (Pitch Source = Chord Track, key or mode, or region chords) follow the track.
  — [CDM](https://cdm.link/?p=163041)
- Logic 11 introduced the Chord Track with Session Players. If no chord exists, players fall back to the tonic of the key signature. — [Apple Logic guide](https://support.apple.com/guide/logicpro/lgcp70dd5af3/mac). Before Chord ID, users had no auto-detect in Logic 11. — [Apple Discussions](https://discussions-jp-prz.apple.com/thread/255901158)
- **Cubase**:
  - The global Chord Track drives transform and harmonize functions; MIDI and VariAudio-processed monophonic audio can follow it. "Follow" is older (Cubase 7-era) text.
  - Dragging audio onto the Chord Track analyzes chords and key or scale, with imperfect accuracy.
  - Chord Pads sit between MIDI input and tracks; "assign pads from chord track"; the Chord Assistant (with Circle of Fifths) suggests alternatives for selected chord events.
  - Users want better Chord Track and Pads integration.
  — [SOS search summary](https://www.soundonsound.com/techniques/cubase-12-audio-midi-chords), [SOS Chord Pads](https://www.soundonsound.com/techniques/cubase-using-chord-pads?amp), [Steinberg forum](https://forums.steinberg.net/t/cubase-14-chord-track-pads/949322), [Steinberg forum, C13/14 requests](https://forums.steinberg.net/t/composition-chord-track-improvements-for-c13-and-c14/877099)
- **Studio One / Fender Studio Pro**:
  - Audio/Detect Chords on parts; Follow Chords is enabled on both the chord track and each track.
  - Follow modes include Narrow, plus Scale and Universal for audio. Universal needs no prior detection.
  - Editing chords pitch-shifts the audio in real time.
  - Wrong detection gives bad results; MIDI detection is more accurate than audio.
  — [Fender Studio Pro manual](https://fenderstudiopromanual.fender.com/en/Content/Arranging_Topics/Chord%20Track.htm), [Audeobox](https://www.audeobox.com/learn/studio-one/chord-track-guide/), [MusicRadar](https://www.musicradar.com/how-to/how-to-use-presonus-studio-one-4s-chord-track)
- **Ableton Live 12**:
  - Set-level scale with clip scale awareness.
  - Scale-aware MIDI effects: Scale, Arpeggiator, Pitch, Random, Chord.
  - MIDI Generators include scale-degree chords and Stacks, with custom chord banks since 12.1.
  - Transformations include strum and connect.
  - Expressive Chords progressions do not track the global key.
  - No chord track.
  — [Ableton FAQ](https://help.ableton.com/hc/articles/11425083250972), [SOS Live 12 generators](https://www.soundonsound.com/techniques/ableton-live-12-midi-generators), [Ableton custom chord rules](https://help.ableton.com/hc/en-us/articles/14789643520668-How-to-Create-Custom-Chord-Rules-for-Stacks)
- **FL Studio**: Piano Roll Chord Progression Tool generates 4-chord progressions with a "Conventional-Adventurous" slider, can find chords matching existing notes, and lets you move, swap and resize chords. Also Chord Stamp and Riff Machine. — [Image-Line manual](https://www.image-line.com/fl-studio-learning/fl-studio-online-manual/html/pianoroll_chordprogression.htm)

### Inferences
- The table-stakes "chord track" loop in rival DAWs is: detect into a lane, edit the lane, and have other parts follow it. EON can match the MIDI side in REAPER: a chord lane stored as regions, markers or a dedicated track, plus a "conform MIDI items to chord lane" action. Audio following (Studio One style) would need pitch-shifting per note and is likely out of scope.
- FL's "find chords for existing notes" (melody harmonization) is a cheap feature worth copying.

### Gaps
- Bitwig (Note FX and harmony devices in Bitwig 5/6) and Cubase 14/15 specifics were not found. Studio One 7 docs were not directly confirmed (Fender Studio Pro docs used).

## Recurring user wishes and complaints

### Takeaway
Users repeatedly ask for reliable DAW integration (drag, MIDI out, markers), accurate and correctable detection, fast direct chord entry (including slash chords), voicings that respect the bass, project and preset compatibility across versions, and one-time pricing instead of subscriptions.

### Cited Findings
- Scaler users: drag and placement regressions, slash-chord entry, voicing losing bass, UI rethink, no backward compatibility, hit-and-miss audio detection, a wish for Melodyne ARA. — [Scaler forum](https://forum.scalermusic.com/t/scaler-3-user-feedback-suggestions/20730?page=10)
- REAPER users of Scaler: unreliable drag in either direction, missing MIDI to the host, crashes. — [Scaler forum REAPER tag](https://forum.scalermusic.com/tag/Reaper)
- Cubase users: chord track and pads need to "work better" together. — [Steinberg forum](https://forums.steinberg.net/t/cubase-14-chord-track-pads/949322)
- Hookpad users: AI add-on too expensive; prefer a one-time fee. — [Hooktheory forum](https://forum.hooktheory.com/t/hook-theory-aria-too-expensive-i-think/8913)
- Studio One: detection errors break harmonic editing. — [Fender manual](https://fenderstudiopromanual.fender.com/en/Content/Arranging_Topics/Chord%20Track.htm)

### Inferences
- The opening for a free REAPER-native tool: no drag-and-drop (write directly), a real DAW-timeline chord track, detection results you can edit, first-class slash and inversion handling, and free with no activation.

### Gaps
- Reddit (r/WeAreTheMusicMakers, r/edmproduction, r/Reaper), KVR and Gearspace threads did not surface in search. Forum sentiment above comes mainly from vendor forums.

## Comparison table

| Tool | Type | Price (Dec 2026) | Detect audio? | Detect MIDI? | Progression library | Live trigger | Chord track / timeline | Writes MIDI | Standout | Main complaint |
|---|---|---|---|---|---|---|---|---|---|---|
| Scaler 3 | Plugin + standalone | $99 list ($69-79 sale) | Yes | Yes | 1,000+ chord sets, 929+ Motions | Yes | Internal Arrange lanes synced to chord track | Drag / MIDI out | Modulation pathways, Motions, plugin hosting | Drag and entry UX, detection accuracy, REAPER drag and MIDI-out bugs |
| Captain Plugins Epic | Plugin suite | ~$99 (2023 figure) | Not confirmed | MIDI import | ~96k progressions (claimed) | Yes (Captain Play) | Syncs to DAW timeline | Drag | Linked chords, melody, bass, drums | Bundle-only; pricing model unclear |
| Cthulhu (Xfer) | MIDI plugin | $39 | No | No | 150+ chord memory presets | Yes | No | MIDI out | Polymetric arp | No progression suggestions |
| InstaChord 2 | MIDI plugin | $89 list ($13-15 sale) | No | Learns from MIDI keyboard | Shapes, no song library | Yes | No | Drag | Guitar strum patterns | Learning curve |
| Chord Prism 2 | MIDI plugin | $49.99 ($29.99 sale) | No | No | Genre presets | Yes | No | MIDI out | One-key voice-led chords | Needs separate instrument |
| Ripchord | MIDI plugin, open source | Free | No | MIDI import into presets | User and MPC presets | Yes | No | MIDI out | Free, open source | No Pro Tools; trigger only |
| ChordPotion | MIDI plugin | ~$57 | No | Uses input chords | Pattern presets | Yes (reshapes) | No | MIDI out | Chord-to-pattern | Unverified |
| Dusk Chord Analyzer | MIDI plugin | Free | No | Yes, real time | No | No | Session log (JSON) | No | 45 chord types plus Roman numerals | New, analysis only |
| Hookpad (+Aria) | Web app | $7.99/mo or $199 lifetime (+$14.99/mo Aria) | No | No | Theory-based | MIDI keyboard input | Own sketch timeline | Export | Teaching and theory view | Not a plugin; Aria price |
| ChordGrid (PhaseLab) | REAPER tool | Unknown | Unknown | Unknown | Unknown | Unknown | "Chord progression editor" | Presumably | REAPER-native | Unknown (page unreadable) |
| Logic Pro 12 | DAW built-in | DAW | Yes (Chord ID) | Yes | No | No | Global Chord Track | Session Players follow | Detect into players | Dense-material accuracy |
| Cubase | DAW built-in | DAW | Yes (drag to track) | Yes | Chord Assistant suggestions | Chord Pads | Global Chord Track | Follow (MIDI and mono VariAudio) | Pads + Assistant + track | Pads and track integration |
| Studio One / Fender Studio Pro | DAW built-in | DAW | Yes | Yes | No | No | Global Chord Track | Follow MIDI and audio | Real-time audio reharmonize | Detection errors break follow |
| Ableton Live 12 | DAW built-in | DAW | No | No | Generators | Chord MIDI FX | No | Generators write clips | Scale awareness everywhere | No chord track; Expressive Chords ignores key |
| FL Studio | DAW built-in | DAW | No | Matches existing notes | Generated | No | No | Yes (piano roll) | Chord-for-melody suggestion | Piano-roll only |
| REAPER (native) | DAW | $60 | No | No | No | No | No | n/a | (gap = EON's opening) | No chord features |

Note: the REAPER price of $60 is from model knowledge, not sourced here.
