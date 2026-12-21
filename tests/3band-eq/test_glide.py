"""SMOOTH, the fixed curve, while a knob moves: the bands the knob does not belong to hold still."""
from rig import *

def stray(path, lo, hi, probe_hz, mid=-24.0, block=64):
    """MID switched in at `mid` dB while a steady tone plays in a neighbouring band (LOW and HIGH at 0 dB).
    Returns how far (dB) the tone's level leaves the span between where it was and where it ends up."""
    n1, n2 = int(FS * 0.2), int(FS * 0.3)
    t = np.arange(n1 + n2) / FS
    env = []
    for ph in (0.0, math.pi / 2):                       # two tones a quarter turn apart: together they give the level
        fx = Fx(path, block=block); smooth(fx, mid=mid, lo=lo, hi=hi); fx.set(MID_ON, 0)
        x = 0.25 * np.sin(2 * math.pi * probe_hz * t + ph)
        a = fx.run(x[:n1])[:, 0]
        fx.set(MID_ON, 1)
        b = fx.run(x[n1:])[:, 0]; fx.close()
        env.append(np.concatenate([a, b]))
    g = 20 * np.log10(np.maximum(np.sqrt(env[0] ** 2 + env[1] ** 2) / 0.25, 1e-9))
    before, after = g[n1 - 1], g[-1]
    during = g[n1:n1 + int(FS * 0.1)]
    return max(during.max() - max(before, after), min(before, after) - during.min(), 0.0)

def test_low_and_high_tones_hold_still_while_mid_is_switched_in():
    # 1.4.2 lets them jump about 10 dB for a few ms; the fixed curve's deeper inside level would make that worse
    worst = max(stray(NEW, 300, 600, 40), stray(NEW, 300, 600, 9000), stray(NEW, 200, 2000, 40), stray(NEW, 200, 2000, 9000))
    assert worst < 1.5, 'a neighbouring tone strays %.1f dB' % worst

def test_low_and_high_tones_stray_less_than_in_1_4_2_at_every_spacing():
    for lo, hi in ((60, 120), (300, 600), (200, 2000), (1000, 8000)):
        for hz in (30, 12000):
            new, old = stray(NEW, lo, hi, hz), stray(OLD, lo, hi, hz)
            assert new < old, '%d/%d Hz, a %d Hz tone: strays %.1f dB, 1.4.2 %.1f' % (lo, hi, hz, new, old)

def test_a_moved_crossover_takes_its_new_inside_level_in_the_same_block():
    # MID's inside level depends on how far apart the lines are: it must follow a line at once, not a block late
    fx = Fx(NEW, block=4096); smooth(fx, mid=-9, lo=300, hi=600); fx.settle()
    fx.set(F_HI, 2400)
    fx.run(np.zeros(4096)); first = fx.var('sq_dm')
    fx.run(np.zeros(8192)); later = fx.var('sq_dm'); fx.close()
    assert first == later, 'inside level %.3f dB in the first block, %.3f after' % (first, later)
