"""SMOOTH, the fixed curve: MID's peak or dip lands on its knob."""
from rig import *

def test_one_octave_mid_dip_lands_on_its_knob():
    # LOW and HIGH at 0 dB, the crossovers an octave apart, MID cut 9 dB: 1.4.2 reaches only -5.3 dB.
    fx = Fx(); smooth(fx, mid=-9, lo=300, hi=600)
    f, d = audible(*fx.response()); fx.close()
    assert abs(d.min() - (-9.0 * KNOB)) < 0.02, 'the dip reaches %.3f dB' % d.min()

def response_of(path, **kw):
    fx = Fx(path); smooth(fx, **kw); f, d = audible(*fx.response()); fx.close(); return f, d

def test_curve_never_goes_past_a_knob_when_low_and_high_are_far_apart():
    # LOW -24, MID and HIGH +24: pinning the band's centre to the knob pushed the curve to +29 dB
    f, d = response_of(NEW, low=-24, mid=24, high=24, lo=1000, hi=2828)
    assert d.max() < 24 * KNOB + 0.01 and d.min() > -24 * KNOB - 0.01, 'the curve runs %.3f .. %.3f dB' % (d.min(), d.max())

def test_mid_between_low_and_high_is_left_as_1_4_2_had_it():
    # a staircase: there is no peak or dip to land
    kw = dict(low=-12, mid=-9, high=0, lo=300, hi=600)
    (f, new), (_, old) = response_of(NEW, **kw), response_of(OLD, **kw)
    assert np.abs(new - old).max() < 0.01, 'differs from 1.4.2 by %.2f dB' % np.abs(new - old).max()

def test_mid_level_with_a_neighbour_is_left_as_1_4_2_had_it():
    kw = dict(low=0, mid=-9, high=-9, lo=300, hi=600)
    (f, new), (_, old) = response_of(NEW, **kw), response_of(OLD, **kw)
    assert np.abs(new - old).max() < 0.01, 'differs from 1.4.2 by %.2f dB' % np.abs(new - old).max()

def test_dip_lands_on_its_knob_when_low_and_high_differ():
    f, d = response_of(NEW, low=6, mid=-9, high=0, lo=300, hi=600)
    assert abs(d.min() - (-9.0 * KNOB)) < 0.02 and d.max() < 6 * KNOB + 0.01, 'the curve runs %.3f .. %.3f dB' % (d.min(), d.max())

def test_peak_lands_on_its_knob():
    f, d = response_of(NEW, low=0, mid=6, high=-12, lo=300, hi=600)
    assert abs(d.max() - 6.0 * KNOB) < 0.02 and d.min() > -12 * KNOB - 0.01, 'the curve runs %.3f .. %.3f dB' % (d.min(), d.max())
