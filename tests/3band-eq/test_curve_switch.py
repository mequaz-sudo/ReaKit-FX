"""A copy changes curve while it plays (a preset loaded on a copy from 1.4.2): no jump on the way."""
from rig import *

def level_through_switch(curve_from, curve_to, probe_hz, **kw):
    """The level (dB) of a steady tone, sample by sample, with the curve switched at 0.2 s."""
    n1, n2 = int(FS * 0.2), int(FS * 0.2)
    t = np.arange(n1 + n2) / FS; env = []
    for ph in (0.0, math.pi / 2):
        fx = Fx(NEW); smooth(fx, **kw); fx.set(CURVE, curve_from)
        x = 0.25 * np.sin(2 * math.pi * probe_hz * t + ph)
        a = fx.run(x[:n1])[:, 0]; fx.set(CURVE, curve_to); b = fx.run(x[n1:])[:, 0]; fx.close()
        env.append(np.concatenate([a, b]))
    return 20 * np.log10(np.maximum(np.sqrt(env[0] ** 2 + env[1] ** 2) / 0.25, 1e-9)), n1

def stray_of(g, n1):
    before, after = g[n1 - 1], g[-1]; during = g[n1:]
    return max(during.max() - max(before, after), min(before, after) - during.min(), 0.0)

def test_low_tone_holds_its_level_when_a_1_4_copy_takes_the_fixed_curve():
    g, n1 = level_through_switch(0, 1, 40, low=0, mid=-12, high=0, lo=200, hi=2000)
    assert stray_of(g, n1) < 0.3, 'the tone strays %.1f dB' % stray_of(g, n1)

def test_low_tone_holds_its_level_when_a_copy_goes_back_to_the_1_4_curve():
    g, n1 = level_through_switch(1, 0, 40, low=0, mid=-12, high=0, lo=200, hi=2000)
    assert stray_of(g, n1) < 0.3, 'the tone strays %.1f dB' % stray_of(g, n1)

def test_mid_tone_glides_from_one_curve_to_the_other_without_overshoot():
    # one octave, MID -9: the 1.4 curve sits at -5.3 dB there, the fixed one at -9
    g, n1 = level_through_switch(0, 1, 424, low=0, mid=-9, high=0, lo=300, hi=600)
    assert g[n1 - 1] > -6 and g[-1] < -8.9 and stray_of(g, n1) < 0.3, \
        'from %.1f to %.1f dB, straying %.1f' % (g[n1 - 1], g[-1], stray_of(g, n1))
