// The 3-Band reads no audio files: stand-ins for ysfx's WAV / FLAC readers (they need dr_libs), which refuse every file.
#include "ysfx.h"
static bool no_handle(const char *) { return false; }
static ysfx_audio_reader_t *no_open(const char *) { return nullptr; }
static void no_close(ysfx_audio_reader_t *) {}
static ysfx_audio_file_info_t no_info(ysfx_audio_reader_t *) { return ysfx_audio_file_info_t{}; }
static uint64_t no_avail(ysfx_audio_reader_t *) { return 0; }
static void no_rewind(ysfx_audio_reader_t *) {}
static uint64_t no_read(ysfx_audio_reader_t *, ysfx_real *, uint64_t) { return 0; }
extern const ysfx_audio_format_t ysfx_audio_format_wav = { no_handle, no_open, no_close, no_info, no_avail, no_rewind, no_read };
extern const ysfx_audio_format_t ysfx_audio_format_flac = { no_handle, no_open, no_close, no_info, no_avail, no_rewind, no_read };
