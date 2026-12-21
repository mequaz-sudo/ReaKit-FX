# 3-Band EQ tests

Tests for `Eon_JSFX/FX/3BandEQ_ReaKit.jsfx`, written with the 1.5.0 change (SMOOTH's fixed curve, dB glide, output
level bars). They run the real plugin file headless and measure what comes out; nothing here is shipped.

## What runs the plugin

`runner/jsfxrun` loads a JSFX through [ysfx](https://github.com/JoepVanlier/ysfx), which carries REAPER's own EEL2
compiler. It takes commands on stdin (set a slider, run audio, save or load a state, read a variable). It has no
graphics, so `@gfx` never runs; the display's curve maths is tested through a hook the rig adds to a temporary copy
of the plugin (`rig.py`, `hooked`). REAPER itself is not involved: anything about how REAPER loads, saves or draws
still needs a check in REAPER.

## Setup

```sh
git clone https://github.com/JoepVanlier/ysfx /path/to/ysfx     # built against commit 5c3452f
sh runner/build.sh /path/to/ysfx                                # gcc and g++; builds runner/jsfxrun
sh setup_ref.sh                                                 # the 1.4.2 plugin from git into ./ref142
pip install numpy pytest
```

## Run

```sh
python3 -m pytest -q            # about a minute
python3 mutate.py               # breaks the plugin on a copy, one thing at a time, and shows which tests notice
```

`EQ3_JSFX=/path/to/3BandEQ_ReaKit.jsfx` tests another copy of the plugin (it must sit in an `Eon_JSFX/FX` folder
with `ReaKit` beside it, as in this repository); the presets and the demo project are always this repository's.

## What is covered

| File | What it holds the plugin to |
| --- | --- |
| `test_mid_lands.py` | On the fixed curve MID's peak or dip reads its knob; never past a knob; a MID between LOW and HIGH is left as 1.4.2 had it |
| `test_release_checks.py` | The same over a few thousand settings: within 0.05 dB wherever the 24 dB limit leaves room |
| `test_unchanged.py` | CLASSIC and a copy saved with 1.4.2 play sample for sample as in 1.4.2; 0 dB everywhere passes the input untouched |
| `test_saved_curve.py` | Which curve a copy loads on, and that it survives saving |
| `test_glide.py` | A moving knob leaves the other bands where they are; a moved crossover is solved in the same block |
| `test_curve_switch.py` | A copy changing curve while it plays does not jump |
| `test_level_bars.py` | SMOOTH's bars follow its output (within 0.5 dB on nine settings); CLASSIC's bars and the sound are untouched |
| `test_display.py` | The band display draws the curve that plays |
| `test_presets.py` | Every preset sets the fixed curve and sounds as it did; the demo project (saved by REAPER with 1.4) plays as it did |
| `test_rates_and_blocks.py` | The main properties again at 44.1 to 192 kHz and block sizes 16 to 2048 |

`make_presets.py` wrote the 1.5.0 preset file from 1.4.2's.
