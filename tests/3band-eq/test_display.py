"""The band display draws what the plugin plays (its curves come from its own copy of the maths, in @gfx)."""
from rig import *

def played(path, **kw):
    """The plugin's measured response at the display's points, in the knobs' dB."""
    fx = Fx(path); smooth(fx, **kw)
    if 'curve' in played.extra: fx.set(CURVE, played.extra['curve'])
    f, d = fx.response(); fx.close()
    return np.interp(DISPLAY_HZ, f, d) / KNOB
played.extra = {}

def test_display_draws_the_fixed_curve_the_plugin_plays():
    kw = dict(low=6, mid=-9, high=0, lo=300, hi=600)
    fx = Fx(hooked(NEW)); smooth(fx, **kw); d = drawn(fx)['sum']; fx.close()
    diff = np.abs(d - played(NEW, **kw)).max()
    assert diff < 0.1, 'the drawn curve is %.2f dB off the played one (its dip %.2f dB)' % (diff, d.min())

def test_display_draws_mid_alone_as_mid_plays_alone():
    fx = Fx(hooked(NEW)); smooth(fx, low=6, mid=-9, high=0, lo=300, hi=600); d = drawn(fx)['mid']; fx.close()
    diff = np.abs(d - played(NEW, low=0, mid=-9, high=0, lo=300, hi=600)).max()
    assert diff < 0.1, 'the drawn MID curve is %.2f dB off (its dip %.2f dB)' % (diff, d.min())

def test_display_redraws_when_a_copy_changes_curve():
    fx = Fx(hooked(NEW)); smooth(fx, mid=-9, lo=300, hi=600)
    fixed = drawn(fx)['sum'].min(); fx.set(CURVE, 0); old = drawn(fx)['sum'].min(); fx.close()
    assert abs(fixed - -9) < 0.05 and abs(old - -5.3) < 0.1, 'dips drawn: %.2f then %.2f dB' % (fixed, old)

# ── what must not change ──
def test_display_of_a_copy_on_the_1_4_curve_is_1_4_2s():
    a, b = Fx(hooked(OLD)), Fx(hooked(NEW))
    for fx in (a, b): smooth(fx, low=6, mid=-9, high=0, lo=300, hi=600)
    b.set(CURVE, 0); da, db_ = drawn(a), drawn(b); a.close(); b.close()
    assert all(np.array_equal(da[k], db_[k]) for k in da) and da['sum'].min() < -4

def test_classic_display_is_1_4_2s():
    a, b = Fx(hooked(OLD)), Fx(hooked(NEW))
    for fx in (a, b): fx.set(LOW, 4); fx.set(MID, -6); fx.set(HIGH, 3); fx.set(F_LO, 150); fx.set(F_HI, 3000)
    da, db_ = drawn(a), drawn(b); a.close(); b.close()
    assert all(np.array_equal(da[k], db_[k]) for k in da) and da['mid'].min() < -3

def test_low_and_high_alone_are_drawn_as_in_1_4_2():
    a, b = Fx(hooked(OLD)), Fx(hooked(NEW))
    for fx in (a, b): smooth(fx, low=6, mid=-9, high=-3, lo=300, hi=600)
    da, db_ = drawn(a), drawn(b); a.close(); b.close()
    assert np.array_equal(da['low'], db_['low']) and np.array_equal(da['high'], db_['high']) and da['low'].max() > 5
