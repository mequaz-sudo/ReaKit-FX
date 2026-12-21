// jsfxrun: runs a JSFX headless (ysfx: REAPER's EEL2 underneath) from a script of commands on stdin.
//   srate N | block N | open FILE.jsfx | set SLIDER VALUE | get SLIDER | var NAME | setvar NAME VALUE
//   run IN.f64 OUT.f64 (stereo, interleaved doubles) | save FILE | load FILE | sliders
// Every command answers one line on stdout: "ok ..." or "err ...".
#include "ysfx.h"
#include <cstdio>
#include <cstring>
#include <cmath>
#include <string>
#include <vector>
#include <iostream>
#include <sstream>

static ysfx_t *fx = nullptr;
static double g_srate = 48000; static unsigned g_block = 64;
static std::string g_log;
static void log_cb(intptr_t, ysfx_log_level lvl, const char *msg) { g_log += std::string(ysfx_log_level_string(lvl)) + ": " + msg + " | "; }

static bool open_fx(const std::string &path) {
    if (fx) { ysfx_free(fx); fx = nullptr; }
    ysfx_config_t *cfg = ysfx_config_new();
    ysfx_register_builtin_audio_formats(cfg);
    ysfx_guess_file_roots(cfg, path.c_str());
    ysfx_set_log_reporter(cfg, log_cb);
    fx = ysfx_new(cfg); ysfx_config_free(cfg);
    g_log.clear();
    if (!ysfx_load_file(fx, path.c_str(), 0)) return false;
    if (!ysfx_compile(fx, 0)) return false;
    ysfx_set_sample_rate(fx, g_srate); ysfx_set_block_size(fx, g_block);
    ysfx_init(fx);
    return true;
}

int main() {
    std::string line;
    while (std::getline(std::cin, line)) {
        std::istringstream in(line); std::string cmd; in >> cmd;
        if (cmd.empty() || cmd[0] == '#') continue;
        if (cmd == "srate") { in >> g_srate; printf("ok\n"); }
        else if (cmd == "block") { in >> g_block; printf("ok\n"); }
        else if (cmd == "open") {
            std::string p; std::getline(in, p); p.erase(0, p.find_first_not_of(' '));
            if (open_fx(p)) printf("ok %s\n", ysfx_get_name(fx)); else printf("err %s\n", g_log.c_str());
        }
        else if (!fx) { printf("err no effect open\n"); }
        else if (cmd == "set") { unsigned i; double v; in >> i >> v; ysfx_slider_set_value(fx, i - 1, v, true); printf("ok\n"); }
        else if (cmd == "get") { unsigned i; in >> i; printf("ok %.17g\n", ysfx_slider_get_value(fx, i - 1)); }
        else if (cmd == "has") { unsigned i; in >> i; printf("ok %d\n", ysfx_slider_exists(fx, i - 1) ? 1 : 0); }
        else if (cmd == "var") { std::string n; in >> n; ysfx_real *p = ysfx_find_var(fx, n.c_str()); if (p) printf("ok %.17g\n", *p); else printf("err no variable %s\n", n.c_str()); }
        else if (cmd == "setvar") { std::string n; double v; in >> n >> v; ysfx_real *p = ysfx_find_var(fx, n.c_str()); if (p) { *p = v; printf("ok\n"); } else printf("err no variable %s\n", n.c_str()); }
        else if (cmd == "run") {
            std::string a, b; in >> a >> b;
            FILE *fi = fopen(a.c_str(), "rb"); if (!fi) { printf("err cannot read %s\n", a.c_str()); continue; }
            std::vector<double> L, R; double v[2];
            while (fread(v, sizeof(double), 2, fi) == 2) { L.push_back(v[0]); R.push_back(v[1]); } fclose(fi);
            size_t n = L.size(); std::vector<double> oL(n), oR(n);
            for (size_t off = 0; off < n; off += g_block) {
                uint32_t c = (uint32_t)std::min<size_t>(g_block, n - off);
                const double *ins[2] = { L.data() + off, R.data() + off }; double *outs[2] = { oL.data() + off, oR.data() + off };
                ysfx_process_double(fx, ins, outs, 2, 2, c);
            }
            FILE *fo = fopen(b.c_str(), "wb"); for (size_t i = 0; i < n; i++) { v[0] = oL[i]; v[1] = oR[i]; fwrite(v, sizeof(double), 2, fo); } fclose(fo);
            printf("ok %zu\n", n);
        }
        else if (cmd == "save") {
            std::string p; in >> p; ysfx_state_t *s = ysfx_save_state(fx); if (!s) { printf("err save failed\n"); continue; }
            FILE *f = fopen(p.c_str(), "wb"); uint32_t n = s->slider_count; uint64_t sz = s->data_size;
            fwrite(&n, 4, 1, f); for (uint32_t i = 0; i < n; i++) { fwrite(&s->sliders[i].index, 4, 1, f); fwrite(&s->sliders[i].value, 8, 1, f); }
            fwrite(&sz, 8, 1, f); if (sz) fwrite(s->data, 1, sz, f); fclose(f);
            printf("ok sliders %u data %llu\n", n, (unsigned long long)sz); ysfx_state_free(s);
        }
        else if (cmd == "load") {
            std::string p; in >> p; FILE *f = fopen(p.c_str(), "rb"); if (!f) { printf("err cannot read %s\n", p.c_str()); continue; }
            uint32_t n = 0; uint64_t sz = 0; fread(&n, 4, 1, f); std::vector<ysfx_state_slider_t> sl(n);
            for (uint32_t i = 0; i < n; i++) { fread(&sl[i].index, 4, 1, f); fread(&sl[i].value, 8, 1, f); }
            fread(&sz, 8, 1, f); std::vector<uint8_t> data(sz); if (sz) fread(data.data(), 1, sz, f); fclose(f);
            ysfx_state_t st{ sl.data(), n, data.data(), (size_t)sz };
            printf(ysfx_load_state(fx, &st) ? "ok\n" : "err load failed\n");
        }
        else printf("err unknown command %s\n", cmd.c_str());
        fflush(stdout);
    }
    if (fx) ysfx_free(fx);
    return 0;
}
