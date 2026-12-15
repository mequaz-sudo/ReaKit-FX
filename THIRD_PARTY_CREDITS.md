# Third-Party Credits

ReaKit stands on the shoulders of the REAPER JSFX community. The knob and
button styles listed below derive from other authors' work and are included
here alongside EON Studios' original code (MIT — see LICENSE). Huge thanks to
all of them.

---

## Analog VU (`rk_vu.jsfx-inc`)

Original EON Studios code, written clean-room in 2026 to replace an earlier
port of ZenoMOD's VU meter that shipped in versions before 1.3.0. Nothing in
it is copied from another plugin: the movement is a damped second-order system
whose two constants were solved against the VU standard's step response, and
the scale is computed every frame from the physics of a VU (a needle that is
linear in rectified amplitude, so each dB mark sits at 10^(dB/20)). That same
equation appears in Lubomir I. Ivanov's 2009 tutorial "Designing an analog VU
meter in DSP", which is acknowledged here as the published reference for it.

## Knob styles (`knobs_kbsg.jsfx-inc`)

- **BirdBird** — the look of the rainbow-arc knob (style 9), after his Very
  Important Compressor. ReaKit 1.5.3 and earlier carried a few lines of his
  drawing code; the knob has been EON Studios' own code since September 2026.
- **Joanny / MacFizz** — the blue pot knob (style 6).
- **Spice Pro** — the blue arc-fill knob (style 10).
- **Witti Sound** — the clean arc + dot knob (style 4).

## Button styles (`buttons_kbsg.jsfx-inc`)

- **Joanny** — the green checkbox style.
- **Spice** — the segmented-bar selector style.

## The effects

GainKit, Stereo Width, Filter, Quezy, Gate and Limiter are EON Studios' own code (EON Free Licence 1.0).

The **1175 Compressor** runs **Thomas Scott Stillwell's** "1175 Compressor" (REAPER's stock
`sstillwell/1175`), (C) 2006, under his BSD licence, printed in full in the plugin file. EON
Studios wrote the interface.

**Dirt Squeeze** runs **Thomas Scott Stillwell's** "Dirt Squeeze Compressor" (REAPER's stock
`sstillwell/dirtsqueeze`), (C) 2006, under his BSD licence, changed by EON Studios as the
plugin's header lists. **Express Bus** is built on **chokehold's** "Bus Compressor" (MIT), the
soft-knee gain computer of **Saike's** (Joep Vanlier) "Tight Compressor" (MIT) and the classic
release and feedback detection of **Stillwell's** "Express Bus Compressor" (BSD). The **4-Band
EQ** runs on the state-variable filter of **Justin Johnson's ReEQ** (MIT), through `rk_svf`.
Their notices are printed in full in each plugin file. EON Studios wrote the interfaces.

**Quezy** follows **Justin Johnson's ReEQ** (MIT). Since Quezy 1.0.5 its bands run on
the filter engine of his **ReEQ 2** (version 2.4.0), shipped unchanged as the six
`reeq2_*` files; that engine is built on **Yuriy Ivantsov's** `ivantsov-filters` model
(MIT, Copyright (c) 2025-2026 Yuriy Ivantsov). Also from ReEQ: its band shapes, the
state-variable filter behind its detectors and listen (`rk_svf`, a port of his
svf_filter include), its spectrum analyser (`rk_spectrum`, a port of his spectrum
include), its dynamics (after ReEQ 2) and its mouse gestures. The detectors'
magnitude-matched coefficients (`rk_svf_match`) follow Ivantsov's filter maps (MIT).
Their MIT notices are kept in those files and in `Quezy_ReaKit.jsfx`.

Filter's stages,
and the 3-Band EQ's SMOOTH voice, are the trapezoidal state-variable filter as
Andrew Simper (Cytomic) derived it in his technical papers ("Solving the
continuous SVF equations using trapezoidal integration and equivalent
currents"), acknowledged here as the published reference for the form; the
code is EON's. The other four run their authors' own DSP and keep their
original headers:

- **Michael Gruhn (LOSER)** — Saturation, 3-Band EQ and DDC (Digital Drum
  Compressor), (C) 2006–2007.
- **Lubomir I. Ivanov (Liteon)** — the De-Esser's LR2 crossover and peak
  compressor, (C) 2009.

Both released these free with REAPER, for use "in the sense of the author's
intention" and with acknowledgement, so they are free here and credited in
each plugin. EON Studios wrote the interfaces. Details: `LICENSE.md`.

---

All remaining widgets — including the hardware-inspired knob styles (SSL, Neve,
API, Pultec, Vari-Mu, MPC, Ableton, Pro Tools, FabFilter, Serum, Roland,
encoders, jog wheels and both 2026 additions), the full slider/fader library,
the remaining buttons, the analog VU and all of the meters DSP/drawing — are original
EON Studios code, drawn from hardware reference photos, not from other plugins'
source.
