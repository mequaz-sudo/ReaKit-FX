"""The same properties at other sample rates and block sizes."""
import pytest
from rig import *

SETUPS = [(44100, 16), (44100, 1024), (48000, 2048), (96000, 64), (192000, 512)]
def noise_at(sr, seconds, seed=1): return np.random.default_rng(seed).uniform(-0.5, 0.5, (int(sr * seconds), 2))

@pytest.mark.parametrize('sr,block', SETUPS)
def test_mid_dip_lands_on_its_knob(sr, block):
    fx = Fx(NEW, sr, block); smooth(fx, mid=-9, lo=300, hi=600); f, d = audible(*fx.response()); fx.close()
    assert abs(d.min() - (-9.0 * KNOB)) < 0.02, 'the dip reaches %.3f dB' % d.min()

@pytest.mark.parametrize('sr,block', SETUPS)
def test_copy_saved_with_1_4_2_plays_as_it_did(sr, block):
    old = Fx(OLD, sr, block); smooth(old, low=3, mid=-9, high=-2, lo=300, hi=600); old.settle(); state = old.save(); old.close()
    a, b = Fx(OLD, sr, block), Fx(NEW, sr, block); a.load(state); b.load(state)
    x = noise_at(sr, 0.2); ya, yb = a.run(x), b.run(x)
    for fx in (a, b): fx.set(MID, 12); fx.set(F_HI, 2500); fx.set(HIGH_ON, 0)
    x2 = noise_at(sr, 0.2, 2); ya2, yb2 = a.run(x2), b.run(x2); a.close(); b.close()
    assert np.array_equal(ya, yb) and np.array_equal(ya2, yb2)

@pytest.mark.parametrize('sr,block', SETUPS)
def test_classic_plays_as_1_4_2(sr, block):
    a, b = Fx(OLD, sr, block), Fx(NEW, sr, block)
    for fx in (a, b): fx.set(LOW, 4); fx.set(MID, -6); fx.set(HIGH, 3); fx.set(F_LO, 150); fx.set(F_HI, 3000)
    x = noise_at(sr, 0.2); ya, yb = a.run(x), b.run(x); a.close(); b.close()
    assert np.array_equal(ya, yb)

@pytest.mark.parametrize('sr,block', SETUPS)
def test_new_smooth_copy_at_0_db_passes_the_input_untouched(sr, block):
    fx = Fx(NEW, sr, block); fx.set(FILTER, 1); fx.run(noise_at(sr, 0.05, 9))
    x = noise_at(sr, 0.2); y = fx.run(x); fx.close()
    assert np.array_equal(y, x)

@pytest.mark.parametrize('sr,block', SETUPS)
def test_low_tone_holds_still_while_mid_is_switched_in(sr, block):
    n1, n2 = int(sr * 0.2), int(sr * 0.3); t = np.arange(n1 + n2) / sr; env = []
    for ph in (0.0, math.pi / 2):
        fx = Fx(NEW, sr, block); smooth(fx, mid=-24, lo=300, hi=600); fx.set(MID_ON, 0)
        x = 0.25 * np.sin(2 * math.pi * 40 * t + ph)
        a = fx.run(x[:n1])[:, 0]; fx.set(MID_ON, 1); b = fx.run(x[n1:])[:, 0]; fx.close(); env.append(np.concatenate([a, b]))
    g = 20 * np.log10(np.maximum(np.sqrt(env[0] ** 2 + env[1] ** 2) / 0.25, 1e-9))
    lo_, hi_ = min(g[n1 - 1], g[-1]), max(g[n1 - 1], g[-1]); during = g[n1:n1 + int(sr * 0.1)]
    stray = max(during.max() - hi_, lo_ - during.min(), 0.0)
    assert stray < 1.5, 'the tone strays %.2f dB' % stray

@pytest.mark.parametrize('sr,block', SETUPS)
def test_output_is_finite_and_bounded_through_fast_knob_moves(sr, block):
    # every level and both crossovers thrown about each block on the fixed curve: no blow-up, no NaN
    fx = Fx(NEW, sr, block); fx.set(FILTER, 1); rng = np.random.default_rng(5); peak = 0.0
    for i in range(200):
        fx.set(LOW, rng.uniform(-24, 24)); fx.set(MID, rng.uniform(-24, 24)); fx.set(HIGH, rng.uniform(-24, 24))
        fx.set(F_LO, 10 ** rng.uniform(1.3, 4.3)); fx.set(F_HI, 10 ** rng.uniform(1.3, 4.3))
        y = fx.run(rng.uniform(-0.5, 0.5, (max(block, 256), 2)))
        assert np.isfinite(y).all(); peak = max(peak, np.abs(y).max())
    fx.close()
    assert peak < 0.5 * 10 ** (60 / 20), 'peak %.1f' % peak      # nothing past what 48 dB of inside level and 24 of a band could give
