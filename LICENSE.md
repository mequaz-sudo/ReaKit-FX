# ReaKit FX — licence

**GainKit** (gain staging on a VU), **Stereo Width** (a mid/side width control), **Filter**
(a high-pass and a low-pass), **Quezy** (a parametric EQ), **Gate** and **Limiter** are EON
Studios' own code, under the **EON Free Licence 1.0** (`LICENSE-EON-FREE.md`): use them
free in any work; don't sell, redistribute or reuse their code. So are the **GainKit
Plus** and ReaKit FX scripts, **EON Floatter**, the templates and the track icons.
Versions released before 2026-11-04 keep the MIT licence they came with.

**Dish** (the plugins and scripts in `Dish/`) is under the EON Free Licence 1.0 too. Two
ideas in it follow work by Chris Johnson (Airwindows) and Joep Vanlier (Saike), both MIT;
their notices are in `Dish/NOTICES.txt`. The ReaKit library files beside the plugins stay
MIT. Its theme, `Dish/Theme/Dish 7.ReaperThemeZip`, is REAPER's Default 7 theme with mixer
layouts added. The whole theme stays under that theme's licence, LGPL version 2 or later;
the copy in `Dish/Theme/LGPL-3.0.md` is version 3, which builds on the GPL text in
`Eon_JSFX/FX/DeEsser_ReaKit.GPL-3.0.md`.

Quezy's bands run on the filter engine of Justin Johnson's ReEQ 2 (MIT), shipped unchanged
as the six `ReaKit/reeq2_*.jsfx-inc` files; that engine is built on Yuriy Ivantsov's filter
model (MIT). Quezy's gestures follow ReEQ, and its detector filters follow Ivantsov's maps.
Those parts keep their authors' MIT notices, printed in `Quezy_ReaKit.jsfx`,
`rk_svf.jsfx-inc`, `rk_svf_match.jsfx-inc` and the `reeq2_*` files.

The **1175 Compressor**'s sound is Thomas Scott Stillwell's "1175 Compressor", released
with REAPER under his BSD licence, (C) 2006. The plugin file prints his copyright notice,
conditions and disclaimer in full, as that licence asks; EON Studios' interface in the same
file is under the EON Free Licence 1.0.

**Dirt Squeeze**'s sound is Thomas Scott Stillwell's "Dirt Squeeze Compressor", released
with REAPER under his BSD licence, (C) 2006, changed by EON Studios as the plugin's header
lists. **Express Bus** is built from three compressors: chokehold's "Bus Compressor" (MIT,
Copyright (c) 2019-2025 chokehold), the soft-knee gain computer of Saike's "Tight
Compressor" (MIT, Copyright (c) 2022 Joep Vanlier), and the classic release and feedback
detection of Stillwell's "Express Bus Compressor" (BSD, (C) 2006). The **4-Band EQ** runs
on the filter of Justin Johnson's ReEQ (MIT), through `rk_svf`. Each plugin file prints its
sources' copyright notices and licence texts in full; EON Studios' interface and own code in
those files are under the EON Free Licence 1.0.

The others, **Saturation**, **3-Band EQ**, **DDC** and **De-Esser**: their
sound is other people's code, released free with REAPER, and each plugin file
keeps its author's original header, word for word:

- **Saturation**, **3-Band EQ** and **DDC** (Digital Drum Compressor) — DSP by
  Michael Gruhn (LOSER), (C) 2006–2007.
- **De-Esser** — the LR2 crossover and peak compressor by Lubomir I. Ivanov
  (Liteon), (C) 2009, with Linkwitz-Riley filters by T. Lossius (the ttblue
  project).

Their terms, quoted from those headers:

> THE USE OF THE SOURCE CODE, EITHER PARTIALLY OR IN TOTAL, IS ONLY GRANTED,
> IF USED IN THE SENSE OF THE AUTHOR'S INTENTION, AND USED WITH
> ACKNOWLEDGEMENT OF THE AUTHOR.

Liteon's header adds: *"Released under GPL: <http://www.gnu.org/licenses/>."* The
De-Esser is therefore under the GNU General Public License here too, as he
released it: its source is the plugin file itself, and you may share and change
it under the GPL's terms. The GPL's full text is beside the plugin,
`Eon_JSFX/FX/DeEsser_ReaKit.GPL-3.0.md`. His header names no version, and the GPL
then lets anyone choose any version ever published; the copy here is version 3.

They gave these away, so they are free here too, and both authors stay credited
in the plugins' own interfaces. EON Studios added the interfaces.

The libraries in `ReaKit/` are EON Studios code under the MIT licence — see
`LICENSE` at the root of this repository — except Quezy's own `qz_*` files, `qz_face`,
`qz_engine` and `qz_reng` (EON Free Licence 1.0), and the six `reeq2_*` files, which are
Justin Johnson's and Yuriy Ivantsov's (MIT). `rk_svf` and
`rk_spectrum` are ports of Justin
Johnson's MIT includes and keep his notice. Five of them are also published in the
ReaKit library package (`buttons_kbsg`, `knobs_kbsg`, `meters_kbsg`,
`sliders_kbsg`, `rk_vu`); the others ship only here (`rk_theme`,
`rk_gmem_link`, `rk_playstate`, `rk_curve`, `rk_drawer`, `rk_handoff`, `rk_srf`,
`rk_menu`, `rk_knob_ring`, `rk_svf`, `rk_svf_match`, `rk_spectrum`,
`oversample_kbsg`, `smooth_kbsg`, `utils_kbsg`; `knobs_kbsg` comes in four parts).
The style credits for them are in `THIRD_PARTY_CREDITS.md`.
