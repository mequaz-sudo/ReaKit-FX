#!/bin/sh
# Builds the headless JSFX runner (./jsfxrun) from a checkout of ysfx (https://github.com/JoepVanlier/ysfx, which
# carries REAPER's EEL2): its core only, no graphics and no audio-file readers (audio_stub.cpp stands in for those,
# so the dr_libs submodule is not needed).   usage: sh build.sh /path/to/ysfx
set -e
cd "$(dirname "$0")"
Y="$1"; [ -d "$Y/sources" ] || { echo "usage: sh build.sh /path/to/ysfx"; exit 1; }
W="$Y/thirdparty/WDL/source"; mkdir -p obj
DEFS="-DWDL_FFT_REALSIZE=8 -DWDL_LINEPARSE_ATOF=ysfx_wdl_atof -DYSFX_NO_GFX -D_FILE_OFFSET_BITS=64"
INC="-I$Y/include -I$Y/sources -I$W -I$Y/thirdparty/json -I$Y/thirdparty/stb -I$Y/thirdparty"
for f in fft; do gcc -O2 -w -fsigned-char $DEFS $INC -c "$W/WDL/$f.c" -o obj/$f.o; done
for f in nseel-caltab nseel-cfunc nseel-compiler nseel-eval nseel-lextab nseel-ram nseel-yylex; do
  gcc -O2 -w -fsigned-char $DEFS -DNSEEL_ATOF=ysfx_wdl_atof $INC -c "$W/WDL/eel2/$f.c" -o obj/$f.o; done
gcc -c "$Y/sources/eel2-gas/sources/asm-nseel-x64-sse.S" -o obj/asm-nseel.o
for f in ysfx ysfx_config ysfx_midi ysfx_reader ysfx_parse ysfx_parse_menu ysfx_preset ysfx_utils ysfx_utils_fts ysfx_api_eel ysfx_gmem ysfx_api_reaper ysfx_api_file ysfx_api_gfx ysfx_eel_utils ysfx_preprocess; do
  g++ -std=c++17 -O2 -w -fsigned-char $DEFS $INC -c "$Y/sources/$f.cpp" -o obj/$f.o; done
g++ -std=c++17 -O2 -w $DEFS $INC -c audio_stub.cpp -o obj/audio_stub.o
ar rcs libysfx_core.a obj/*.o
g++ -std=c++17 -O2 -w -I"$Y/include" jsfxrun.cpp libysfx_core.a -lpthread -ldl -o jsfxrun
echo built "$(pwd)/jsfxrun"
