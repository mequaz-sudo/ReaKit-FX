#!/bin/sh
# Puts the 3-Band EQ as it shipped in 1.4.2 (commit d14b3bb, ReaKit FX 1.6.12) into ./ref142: the plugin, its presets
# and the includes it loads. The tests null the file under test against it.
set -e
cd "$(dirname "$0")"
rm -rf ref142; mkdir ref142
git -C ../.. archive d14b3bb Eon_JSFX/FX/3BandEQ_ReaKit.jsfx Eon_JSFX/FX/3BandEQ_ReaKit.jsfx.rpl ReaKit | tar -x -C ref142
echo "1.4.2 reference in $(pwd)/ref142"
