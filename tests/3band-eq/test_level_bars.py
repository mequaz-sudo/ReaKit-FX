"""SMOOTH's level bars show what SMOOTH puts out in each band (the display's bars read eq3_lvl / eq3_lvm / eq3_lvh)."""
from rig import *
from test_unchanged import noise
from test_presets import presets

BARS = ('eq3_lvl', 'eq3_lvm', 'eq3_lvh')
def db(v): return 20 * np.log10(np.maximum(v, 1e-12))

def tone_bars(fx, hz, amp=0.25):
    """A steady tone: (the three bars' readings, the output's level), all linear, once everything has settled."""
    n = int(FS * max(0.1, 6 / hz)); t = np.arange(2 * n) / FS; x = amp * np.sin(2 * math.pi * hz * t)
    fx.run(x[:n])
    for b in BARS: fx.setvar(b, 0)
    y = fx.run(x[n:])[:, 0]
    return np.array([fx.var(b) for b in BARS]), math.sqrt(2 * np.mean(y ** 2))   # a sine's peak from its power

def open_display(fx): fx.setvar('eq3_lv_on', 1)   # what @gfx sets while the band display shows

def test_mid_bar_shows_what_a_narrow_cut_band_puts_out():
    # one octave, MID cut 9 dB, a tone in the middle of it. LOSER's split times the knob read 9 dB too low.
    fx = Fx(NEW); smooth(fx, mid=-9, lo=300, hi=600); open_display(fx); fx.settle()
    bars, out = tone_bars(fx, 424); fx.close()
    assert abs(db(bars[1]) - db(out)) < 1.2, 'MID bar %.1f dB, the output %.1f dB' % (db(bars[1]), db(out))

def test_bars_of_the_bands_a_tone_is_not_in_stay_low():
    fx = Fx(NEW); smooth(fx, mid=-9, lo=300, hi=600); open_display(fx); fx.settle()
    bars, out = tone_bars(fx, 424); fx.close()
    assert db(bars[0]) < db(bars[1]) - 20 and db(bars[2]) < db(bars[1]) - 20, \
        'LOW %.1f, MID %.1f, HIGH %.1f dB' % tuple(db(bars))

def test_a_tone_deep_inside_a_band_reads_its_output_level():
    fx = Fx(NEW); smooth(fx, low=-6, mid=3, high=4, lo=200, hi=2000); open_display(fx); fx.settle()
    for hz, k in ((50, 0), (630, 1), (7919, 2)):   # none a whole fraction of the sample rate
        bars, out = tone_bars(fx, hz)
        assert abs(db(bars[k]) - db(out)) < 0.1, '%d Hz: bar %.2f dB, the output %.2f dB' % (hz, db(bars[k]), db(out))
    fx.close()

# The spec's release check, measured as the mockup did: how far each bar moves from all bands at 0 dB with pink noise,
# against how much the output changes inside that band's range. Pink noise = equal energy per step on a log axis: the
# bars from a tone every semitone, the output's level in a range from the plugin's response at 96 points an octave.
TONES = 20 * 2 ** (np.arange(0, 120) / 12.0)
GRID = 20 * 2 ** (np.arange(0, 960) / 96.0)
def put(fx, tokens):
    for i, tok in enumerate(tokens):
        if tok != '-': fx.set(i + 1, float(tok))

def bar_power(path, tokens):
    fx = Fx(path); put(fx, tokens); open_display(fx); fx.settle()
    rows = np.array([tone_bars(fx, hz)[0] for hz in TONES]); fx.close()
    return (rows ** 2).sum(axis=0)

def bar_stray(path, tokens):
    lo, hi = sorted((float(tokens[F_LO - 1]), float(tokens[F_HI - 1])))
    flat = list(tokens); flat[LOW - 1] = flat[MID - 1] = flat[HIGH - 1] = '0'
    moved = 10 * np.log10(bar_power(path, tokens) / bar_power(path, flat))
    fx = Fx(path); put(fx, tokens); f, d = fx.response(); fx.close()
    out = 10 ** (np.interp(GRID, f, d) / 10)
    zone = np.where(GRID < lo, 0, np.where(GRID < hi, 1, 2))
    real = np.array([10 * np.log10(out[zone == k].mean()) for k in range(3)])
    return np.abs(moved - real).max()

def nine_settings():
    smooth_presets = [(n, t) for n, t in presets(NEW) if t[FILTER - 1] == '1']
    octave = ['0', '300', '-9', '600', '0', '0', '1', '1', '1', '1', '-', '-', '-', '1', '-', '1'] + ['-'] * 48
    return smooth_presets + [('one octave, MID -9', octave)]

def test_bars_stay_within_half_a_db_of_the_output_on_the_nine_settings():
    assert len(nine_settings()) == 9
    for name, tokens in nine_settings():
        s = bar_stray(NEW, tokens)
        assert s < 0.5, '%s: a bar strays %.2f dB from the output in its range' % (name, s)

# ── what must not change ──
def test_classic_bars_are_the_ones_1_4_2_shows():
    a, b = Fx(OLD), Fx(NEW)
    for fx in (a, b): fx.set(LOW, 4); fx.set(MID, -6); fx.set(HIGH, 3); open_display(fx); fx.run(noise(0.3))
    va, vb = [a.var(v) for v in BARS], [b.var(v) for v in BARS]; a.close(); b.close()
    assert va == vb and min(va) > 0

def test_open_display_changes_no_sample_of_the_sound():
    a, b = Fx(NEW), Fx(NEW)
    for fx in (a, b): smooth(fx, low=3, mid=-9, high=-2, lo=300, hi=600)
    open_display(b); x = noise(0.3); ya, yb = a.run(x), b.run(x); a.close(); b.close()
    assert np.array_equal(ya, yb)

def test_bars_rest_while_the_display_is_closed():
    fx = Fx(NEW); smooth(fx, mid=-9, lo=300, hi=600); fx.run(noise(0.3))
    v = [fx.var(b) for b in BARS]; fx.close()
    assert v == [0, 0, 0]
