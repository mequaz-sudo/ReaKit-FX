"""The spec's release checks that sweep many settings (the others each have their own test)."""
from rig import *
import itertools

LEVELS = (-24, -9, -3, 0, 6, 24)
def curves(spacings):
    """(setting, response in the knobs' dB, the inside MID level) for every level combination at each crossover
    pair, from one copy."""
    fx = Fx(NEW); fx.set(FILTER, 1)
    for lo, hi in spacings:
        fx.set(F_LO, lo); fx.set(F_HI, hi)
        for low, mid, high in itertools.product(LEVELS, repeat=3):
            fx.set(LOW, low); fx.set(MID, mid); fx.set(HIGH, high)
            f, d = audible(*fx.response(0.5))
            yield (lo, hi, low, mid, high), d / KNOB, fx.var('sq_dm')
    fx.close()

def test_mid_lands_within_0_05_db_on_bands_of_two_octaves_and_wider():
    for (lo, hi, low, mid, high), d, inside in curves(((200, 800), (200, 2000), (100, 6400), (500, 2000))):
        if mid > max(low, high): reach = d.max()
        elif mid < min(low, high): reach = d.min()
        else: continue
        if abs(inside - mid) > 24 - 1e-6: continue          # at the inside level's limit: the test below
        assert abs(reach - mid) < 0.05, '%d/%d Hz, LOW %g MID %g HIGH %g: reaches %.2f dB' % (lo, hi, low, mid, high, reach)

def test_curve_never_goes_past_a_knob_at_any_spacing():
    for (lo, hi, low, mid, high), d, _ in curves(((200, 283), (300, 600), (1000, 2828), (60, 120), (200, 2000), (4000, 8000))):
        top, bottom = max(low, mid, high), min(low, mid, high)
        assert d.max() < top + 0.02 and d.min() > bottom - 0.02, \
            '%d/%d Hz, LOW %g MID %g HIGH %g: the curve runs %.2f .. %.2f dB' % (lo, hi, low, mid, high, d.min(), d.max())

def test_at_the_inside_levels_limit_the_curve_still_comes_closer_than_1_4_2():
    # two octaves with MID 48 dB from both neighbours: the inside level stops 24 dB past the knob
    kw = dict(low=24, mid=-24, high=24, lo=200, hi=800); reach = {}
    for path in (OLD, NEW):
        fx = Fx(path); smooth(fx, **kw); f, d = audible(*fx.response()); reach[path] = d.min() / KNOB
        if path == NEW: inside = fx.var('sq_dm')
        fx.close()
    assert inside == -48 and -24 < reach[NEW] < reach[OLD] - 5, 'reaches %.1f dB, 1.4.2 %.1f' % (reach[NEW], reach[OLD])
