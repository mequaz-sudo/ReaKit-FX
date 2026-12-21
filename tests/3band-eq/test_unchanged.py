"""What the fix must leave alone: CLASSIC, a copy saved with 1.4.2, and silence at 0 dB."""
from rig import *

def noise(seconds, seed=1):
    return np.random.default_rng(seed).uniform(-0.5, 0.5, (int(FS * seconds), 2))

def test_classic_plays_as_1_4_2_sample_for_sample():
    a, b = Fx(OLD), Fx(NEW)
    for fx in (a, b): fx.set(LOW, 4); fx.set(MID, -6); fx.set(HIGH, 3); fx.set(F_LO, 150); fx.set(F_HI, 3000)
    x = noise(0.3); ya, yb = a.run(x), b.run(x)
    for fx in (a, b): fx.set(MID, 5); fx.set(F_HI, 900)          # a move while it plays: the glides too
    x2 = noise(0.3, 2); ya2, yb2 = a.run(x2), b.run(x2)
    a.close(); b.close()
    assert np.array_equal(ya, yb) and np.array_equal(ya2, yb2)

def test_copy_saved_with_1_4_2_on_smooth_plays_as_it_did():
    # a narrow MID cut on SMOOTH, saved by 1.4.2: exactly the setting the fix would change
    old = Fx(OLD); smooth(old, low=3, mid=-9, high=-2, lo=300, hi=600); old.settle(); state = old.save(); old.close()
    a, b = Fx(OLD), Fx(NEW); a.load(state); b.load(state)
    x = noise(0.3); ya, yb = a.run(x), b.run(x)
    for fx in (a, b): fx.set(MID, -20); fx.set(F_LO, 500)        # moved while it plays: the old glide as well
    x2 = noise(0.3, 2); ya2, yb2 = a.run(x2), b.run(x2)
    for fx in (a, b): fx.set(MID_ON, 0)                          # and a band switched off
    x3 = noise(0.2, 3); ya3, yb3 = a.run(x3), b.run(x3)
    a.close(); b.close()
    assert np.array_equal(ya, yb) and np.array_equal(ya2, yb2) and np.array_equal(ya3, yb3)

def test_new_copy_on_smooth_with_every_band_at_0_db_passes_the_input_untouched():
    fx = Fx(); fx.set(FILTER, 1)
    fx.run(noise(0.05, 9))                     # past the 10 ms crossfade from CLASSIC, where LOSER's sum rounds
    x = noise(0.3); y = fx.run(x); fx.close()
    assert np.array_equal(y, x)
