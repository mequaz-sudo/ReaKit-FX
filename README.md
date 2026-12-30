# ReaKit FX

Free effects for REAPER that live right in your mixer strip: **GainKit**, **Filter**, **Quezy**,
**4-Band EQ**, **De-Esser**, **Saturation**, **3-Band EQ**, **DDC**, the **1175 Compressor**, **Dirt Squeeze**, **Express Bus**,
**Gate**, **Limiter** and **Stereo Width**. Pick a theme or a knob style on one and
the rest follow. Every face is drawn in code, so it stays sharp at any size and on HiDPI screens. **GainKit Plus** adds
actions and a dock that keeps the selected track's effects in view. **Dish** turns REAPER's mixer into a console.

The full guide, every knob explained: [eonaudio.pro/reakit-free-fx](https://eonaudio.pro/reakit-free-fx).
To install, see [Install](#install-reapack).

![The effects in every mixer strip of the 16 track board, on the EON theme](screenshots/session/board_mixer_full.png)

*The 16 track board from the templates package: GainKit, Filter, De-Esser, Saturation, 3-Band EQ, DDC and Stereo
Width on every channel and bus. Click a strip's empty space to open a plugin's window, click again to close it.*

## The plugins

![The plugin windows on the EON theme](screenshots/session/seven_windows_eon.png)

### GainKit

Gain staging on a VU meter: one GAIN knob, a STEREO / MONO key and twenty meter faces. The needle reads the
louder side; set METERS to TWO for a meter per side, with a trim for each. In the mixer strip it shows the VU
over the knob, the VU alone or the knob alone, with the track's name on top. With **VU DRAG** on, the strip's
meter is the gain control: drag it, scroll it, double-click for 0 dB.

A low and a high cut are options in the THEME panel (off to start): FILTERS on the LOOK page for the window, on
the STRIP page for the strip. With GainKit Plus running, the strip's cut bar gets an arrow that opens the **long
view**, the curve right in the mixer; the strip grows to fit and the sound plays straight through. The Filter
has the same arrow.

![The long view opening and closing, on a Filter and then on a GainKit](screenshots/session/long_view.gif)

The METER page sets where 0 VU sits (-18, -20 or -14 dBFS), how fast the needle moves, what marks the last high,
and when the PEAK light comes on.

Set **GAIN KNOB** to HIDDEN in the THEME panel and the floating window shows the meter alone. A gain set before
stays in place and shows as a small GAIN badge; click the badge for 0 dB.

![GainKit with its GAIN knob, then with GAIN KNOB set to HIDDEN: the meter alone, the gain on a badge](screenshots/session/gainkit_meter_only.png)

Six **look presets** in REAPER's preset menu set GainKit up for the job: Mono track (MONO on), Stereo track, Bus,
Headphone cue and Master; Default look puts it back. The gain, trims and cuts stay where they are.

![GainKit with METERS on ONE and on TWO](screenshots/session/gainkit_one_two.png)

### Filter

A high-pass and a low-pass, each 20 Hz to 20 kHz, 12 or 24 dB per octave. A knob at the end of its travel is
off, and a click on its light switches the filter off and back to where it was. Sweeps and automation are smooth.
The CURVE drawer shows the response with a node per filter to drag. In the mixer it is the two knobs.

![The Filter with both filters off, then at 86 Hz and 9.9 kHz with the CURVE drawer open](screenshots/session/filter_curve.png)

### Quezy

![Quezy on a drum bus: band 5 reacting to the music, band 4 being listened to](screenshots/web/quezy.jpg)

A parametric EQ with up to sixteen bands. Double-click the graph to add a band, drag its dot, wheel for its width; each
band picks one of seventeen shapes (bell, shelves, cuts with slopes up to 120 dB per octave, notch, band-pass,
tilt and more) and works on both sides, the mid, the side, the left or the right. Any band can react to the music:
**WHEN LOUD** moves the band as that part gets loud, **WHEN QUIET** as it gets quiet (Range sets how far, and
which way), with threshold, ratio, attack and release beside the band's own settings, and lookahead. **SIDECHAIN**
makes the reacting bands follow another track instead: send that track to channels 3/4. A live spectrum, auto gain,
a LISTEN key to hear one band alone, and the **0** key (or the right-click menus) to set every band's gain to zero.
Dots always show by default, and the text comes in three sizes. Its own action **Quezy helper** lets it dock and
float with a double-click on its name at the top, without GainKit Plus.

### 4-Band EQ

An EQ where every band has its job: a high-pass, a low shelf, four bells, a high shelf and a low-pass, with an
output level. The button at the top right picks the view: **CURVE** draws the curve over a live spectrum with a dot
per band to drag, **STRIP** puts the bands on knobs under the curve, and **KNOBS** folds the graph away and leaves the
knobs (a new 4-Band opens this way; the handle on the right edge opens and closes the graph). Presets can switch the
bands on and off. **RESET** sits alone at the bottom right: double-click it. Right-click the graph to choose how the
bands and dots are drawn. In the mixer it shows the curve with its dots, or a column of knobs.

![The 4-Band EQ in the KNOBS view](screenshots/session/4bandeq_knobs.png)

![The 4-Band EQ at work: the curve, a dot per band, the shape each band adds, and the live spectrum behind them](screenshots/session/4bandeq.png)

### De-Esser

Threshold, frequency, bandwidth, ratio and lookahead, a time setting, a band-pass or
high-pass target, and MONITOR to hear only what it catches. The display shows the band it listens to.

### Saturation

One DRIVE knob, an on / off light and an output meter. The CURVE drawer shows what the drive
does to the signal.

### 3-Band EQ

Low, mid and high, 24 dB up or down, two crossovers, an output level and a switch per
band, in two voices, CLASSIC and SMOOTH. With every knob at zero the sound comes out as it went in. The band
display drawer has a dot per band to drag, and the crossover lines drag too.

![The three drawers: Saturation's CURVE, the 3-Band EQ's band display, Stereo Width's STEREO FIELD](screenshots/session/drawers.png)

### DDC

The Digital Drum Compressor: threshold, ratio, attack, hold, release, knee, mix, a sidechain high-pass,
stereo link, up to 5 ms of lookahead, RMS or peak, feed-forward, feedback or an external sidechain, auto makeup,
DET 2x (the level detector at double rate) and a gain-reduction meter.

### 1175 Compressor

A FET-style compressor on a VU face: threshold, ratio
(4, 8, 12, 20, all, and each of them "blown"), attack, release, output, mix, an external sidechain, the "blown
capacitors" switch and a gain-reduction VU.

![The 1175 Compressor at work: the gain-reduction needle moving](screenshots/session/1175.png)

### Dirt Squeeze

A character compressor on three knobs, threshold, ratio and gain, with **AUTO GAIN** to make up the level for
you and a gain-reduction VU.

![Dirt Squeeze at work: three knobs, the gain-reduction VU and AUTO GAIN](screenshots/session/dirtsqueeze.png)

### Express Bus

A bus compressor: threshold, ratio, attack, release, knee and makeup; an internal or external
sidechain with a high-pass; feed-forward or feedback detection; a manual, classic or auto release; stereo link,
saturation, mix and a gain-reduction VU.

![Express Bus at work: the gain-reduction VU over its knobs and switches](screenshots/session/expressbus.png)

### Gate

A noise gate: threshold with hysteresis (it opens and closes at two levels, so it doesn't chatter), attack, hold,
release, a range floor, up to 5 ms of lookahead, a sidechain high-pass and low-pass with a listen switch, peak or
RMS detection, an external sidechain and mix.

![The Gate: its curve, the three level bars and the sidechain filters](screenshots/session/gate.png)

### Limiter

A brickwall limiter: ceiling, input gain, release or auto release, up to 5 ms of lookahead, a true-peak stage that
keeps fast peaks under the ceiling (on to start; it adds a few samples of delay, which REAPER compensates), three modes (transparent, punch, aggressive), mix and a delta switch that plays only what the limiter takes away.

![The Limiter taking five decibels off: the reduction history along the top](screenshots/session/limiter.png)

### Stereo Width

One knob, 0 to 200 %: mono, the recorded width at 100 %, twice as wide at 200 %. The middle of the mix stays
where it is. A correlation meter sits under the knob, and the STEREO FIELD drawer shows the stereo picture live.

## Dish

A console for REAPER's mixer, on Windows. Every track gets a needle, a gain knob and low and high cuts at the top of its
strip, and a fader with sends at the bottom. **WARM** colors a track, **CONSOLE** blends them all on the master, and
**GLUE** sets how much the tracks lean on each other.

Install **Dish** from the same repository, with js_ReaScriptAPI. Open a copy of your song, run the action **EON Dish -
Options window** and press **Put on**. One undo, or **Take off**, removes it again. For strips that are all Dish, pick the
theme **Dish 7** in Options > Themes. The guide is [DISH GUIDE.txt](Dish/Scripts/DISH%20GUIDE.txt).

## GainKit Plus

Install **GainKit Plus** from the same repository. Its actions are in the Actions list:

- **GainKit Plus**: every GainKit shows its track's name, colour and icon; the master shows the project's name.
  It also runs the THEME panel's EMBED row and the long-view arrow. Run it again to stop.
- **ReaKit FX - Start with REAPER**: GainKit Plus and EON Floatter on at every launch, all of them set to open in the
  mixer strip; it offers a track with all of them, the 16 track board and a faster meter refresh.
- **GainKit Plus - Start with REAPER**: starts only GainKit Plus with REAPER.
- **Insert on selected tracks**, **GainKit first in every chain**, **GainKit first on selected tracks**,
  **GainKit last on the master**.
- **Copy look to all**, **Reset all gains**, **All MONO**, **All STEREO**, **Bypass all**, **Remove all GainKits**.
- **ReaKit FX - Add a track with all eight**: one track, their windows open side by side.
- **ReaKit FX - Dock following the selected track**: [the dock](#the-reakit-fx-dock). **ReaKit FX - Dock
  GainKit**, **- Dock Quezy** and one for each of the others: that effect alone in its own docker tab. Every effect
  lives in its own tab to start; the gear menu of any dock has a button per effect to move it into the full dock instead.
- **ReaKit FX - Mixer slot next**, **- previous**, **- top**: every mixer strip scrolls to the same effect row, for a
  key or a toolbar button (the MIXER SLOT button on every dock's bar does the same).
- **Quezy helper**: a double-click on Quezy's name docks it in its own tab and floats it back out, GainKit Plus
  running or not. Run it again to stop.
- **ReaKit FX - Docker tabs off-on**: REAPER's tab bar off for every docker holding one window, and back.

![The same strips with GainKit Plus off, then on](screenshots/session/plus_off_on.png)

## The ReaKit FX dock

![The REAPER window with the dock under the tracks: Lead Vox selected, its four effects side by side](screenshots/session/dock_overview.png)

Select a track and its ReaKit FX open in a docker, whole and working. **PIN** keeps the dock on one track. A dock
with none of its effect anywhere in the project closes itself; it opens again when you select a track that has one.
**STRIP** shows every effect on the track side by side; with it off, the one you pick fills the dock, and the wheel
over the bar steps to the track's next or previous effect. With GainKit Plus running, double-click a plugin's name
(at the top of its window; the Limiter's and Express Bus's are at the bottom left, the 1175's is its big numerals) to move it into the dock, and double-click it there to pop it back out.
The dock runs on Windows and needs js_ReaScriptAPI.

![The bar, each part named](screenshots/session/dock_bar.png)

The bar along the top shows the track's number, icon and name: click the number for a colour palette, the
name to rename the track, the icon to pick a new one. There is a chip per effect in chain order. Drag a chip to
move the effect, click it to bring it on view, and right-click a dim one to add that effect to the track.
**MIXER SLOT** scrolls every mixer strip on screen to the same effect row at once. **STRIP** on gathers the
effects from their own tabs (a pinned tab keeps its own); off hands them back.

![SLOT scrolling every mixer strip to Slot 3, to Slot 5, then back to the top](screenshots/session/dock_slot.gif)

The icon picker sorts REAPER's icons and our own 110 into groups, with groups inside them (Drums, then Kick,
Snare, Toms...). It has a search box, a size slider, favourites, and your own folders and groups. **Icons follow
the track colour** (off to start) paints a coloured track's icon in its colour. The picker and the gear menu use
ReaImGui; without it the gear shows a plain menu and REAPER's own icon dialog opens instead.

![The icon picker on the Kick track: Drums picked, its own groups in the second row](screenshots/session/dock_icon_picker.png)

![The ReaKit FX track icons (the first 104; six orchestral ones joined later)](screenshots/session/track_icons.png)

## Themes

Three themes are built in, **EON**, **Dark** and **Light**, plus **NATIVE**, each plugin in its own colours, and
21 knob styles. Pick one on any of them and the rest follow; a project opens on the theme it was saved
with. With EON Swing running, they also follow the theme picked in Swing (SSL, Neve, API and more).

![The Gate's THEME panel with TEXT on LARGER and TYPEFACE on SEGOE](screenshots/session/text_rows.png)

![A 37-track session on the Dark theme, ReaKit FX in its mixer strips](screenshots/session/mix_dark.png)

![The same session on the Light theme, out to the master](screenshots/session/mix_light.png)

## Across the plugins

- **Presets**: 157 factory presets in REAPER's preset menu, named for the job (Vocal Smooth, Kick Punch, Drum Bus
  Glue, Hi-Hat Tame, De-Mud...). A preset sets the sound and leaves the look alone; GainKit's six look presets set
  the look (Mono track and Stereo track also set MONO).
- **Bigger windows, bigger text**: knobs, labels, the plugin's name and the THEME button grow with the window, and
  large, square or tall windows fill up. The THEME panel's **TEXT** row makes the text larger and **TYPEFACE**
  picks another typeface, on every plugin.
- **Mixer strip or track panel**: the THEME panel's EMBED row moves a plugin between the two, with GainKit Plus
  running.
- **Link groups**: most of them have sixteen link groups; turn a knob on one and its group follows.
- **The mouse**: drag a knob, Ctrl for fine, Shift for finer (press or let go of either mid-drag and the knob carries
  on from where it is); the wheel steps the knob under the pointer; double-click resets it.
- **The track's name** follows each plugin's title (REAPER 7.81 or newer).
- **Snappier strips**: set Preferences > Appearance > Track meter settings > Meter update frequency to 120
  (the Start action offers it) and the knobs in the strips answer quicker.

## Install (ReaPack)

1. No Extensions menu in REAPER? Get ReaPack free at [reapack.com](https://reapack.com). In REAPER, open
   **Options > Show REAPER resource path**, put the file in the **UserPlugins** folder there, and restart REAPER.
2. **Extensions > ReaPack > Import repositories**, paste this address and click OK:

   ```
   https://raw.githubusercontent.com/mequaz-sudo/ReaKit-FX/main/index.xml
   ```

3. **Extensions > ReaPack > Browse packages.** Type **ReaKit**, check that six packages show (ReaKit FX, GainKit
   Plus, EON Floatter, Dish, ReaKit FX templates, ReaKit FX track icons), click **Select all**, then **Actions >
   Install/update selection**. Then install **js_ReaScriptAPI** the same way, and **ReaImGui** (the one called
   "ReaImGui: ReaScript binding for Dear ImGui"). Click **Apply** and restart REAPER.
4. **Actions > Show action list**, type **ReaKit FX - Start**, pick it and click **Run/close**. Leave **Faster
   mixer strips** on in the window it shows, click **OK** and restart REAPER.
5. Add a track, click its **FX** button, type **EON** and add `JS: EON: GainKit` (the others, Quezy among
   them, are in the same list). Or **Track > Insert track from template > ReaKit FX - All eight**, or start a mix from **File > New
   project from template > ReaKit FX - 16 track board**.

To change the look, open a plugin's window and click **THEME**. Updates arrive through **Extensions > ReaPack >
Synchronize packages**. Bought ReaKit FX before, as a download? Delete those old files from REAPER's Effects folder
first, so nothing shows up twice. Installed "ReaKit Free FX" from the ReaKit repository? ReaPack lists it as
obsolete: uninstall it and install this one.

**EON Floatter** opens every EON window at its designed size, captures a size of your own for any JSFX, and
scales them all with one dial. While GainKit Plus runs and EON Floatter does not, a bar at the bottom of each window
offers to start it. It needs js_ReaScriptAPI; its panel needs ReaImGui.

## Licence

Saturation, 3-Band EQ and DDC keep their DSP author's terms, Michael Gruhn (LOSER); the De-Esser's crossover and
detector are Lubomir I. Ivanov's (Liteon), under the GPL as he released it, with the GPL's full text beside it
([DeEsser_ReaKit.GPL-3.0.md](Eon_JSFX/FX/DeEsser_ReaKit.GPL-3.0.md)). Each plugin file carries its author's
original header, word for word. The 1175's compressor is Thomas Scott Stillwell's, under his BSD licence, printed
in the plugin; Dirt Squeeze's is his too, under the same licence. Express Bus is built on chokehold's Bus
Compressor and Saike's Tight Compressor (both MIT) and Stillwell's Express Bus Compressor (BSD), and the 4-Band
EQ runs on the filter of Justin Johnson's ReEQ (MIT); each notice is printed in its plugin. GainKit, Stereo
Width, Filter, Quezy, the Gate, the Limiter, the interfaces of the 1175, Dirt Squeeze, Express Bus and the 4-Band
EQ, the GainKit Plus scripts, EON Floatter,
the templates, the track icons and Dish are EON Studios' own work under the EON Free Licence 1.0
([LICENSE-EON-FREE.md](LICENSE-EON-FREE.md)): free to use in any work, not for sale or redistribution. The
`ReaKit/` includes stay MIT, except Quezy's own `qz_*` files (`qz_face`, `qz_engine` and `qz_reng`), which are
under the EON Free Licence like the rest of Quezy. Quezy's bands run on the filter engine of Justin Johnson's
ReEQ 2 (the `reeq2_*` files, unchanged), built on Yuriy Ivantsov's filter model, both MIT. Two ideas in Dish follow
MIT-licensed work ([NOTICES.txt](Dish/NOTICES.txt)); its theme, Dish 7, is REAPER's Default 7 theme with mixer layouts
added and stays under the LGPL ([LGPL-3.0.md](Dish/Theme/LGPL-3.0.md)).
Details in [LICENSE.md](LICENSE.md).

## Building on it

The `ReaKit/` folder holds the ReaKit files the plugins import (`import ../../ReaKit/<file>`); install the package
and the plugins compile. To write your own, start from the [ReaKit](https://github.com/mequaz-sudo/ReaKit)
repository's showcase and Starter.
