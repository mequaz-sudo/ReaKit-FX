"""Which curve a copy uses, and that it survives being saved."""
from rig import *
from test_unchanged import noise

def test_copy_from_1_4_2_stays_on_its_curve_after_the_new_plugin_saves_it_again():
    old = Fx(OLD); smooth(old, low=3, mid=-9, high=-2, lo=300, hi=600); old.settle(); s142 = old.save()
    mid = Fx(NEW); mid.load(s142); mid.settle(); resaved = mid.save('resaved.bin'); mid.close()   # opened and saved by the new plugin
    new = Fx(NEW); new.load(resaved)
    old2 = Fx(OLD); old2.load(s142)
    x = noise(0.3); ya, yb = old2.run(x), new.run(x)
    old.close(); old2.close(); new.close()
    assert np.array_equal(ya, yb)

def test_new_copy_keeps_the_fixed_curve_through_save_and_load():
    a = Fx(NEW); smooth(a, mid=-9, lo=300, hi=600); a.settle(); state = a.save(); a.close()
    b = Fx(NEW); b.load(state)
    f, d = audible(*b.response()); b.close()
    assert abs(d.min() - (-9.0 * KNOB)) < 0.02, 'after a reload the dip reaches %.3f dB' % d.min()

def test_copy_from_1_4_2_shows_curve_0_in_its_slider():
    old = Fx(OLD); smooth(old, mid=-9, lo=300, hi=600); old.settle(); s142 = old.save(); old.close()
    new = Fx(NEW); new.load(s142); new.settle()
    curve = new.get(CURVE); new.close()
    assert curve == 0

def test_copy_from_1_4_2_saved_again_before_it_has_played_keeps_its_curve():
    # the host may put the curve slider back to its default (1) after the saved data was read, and save again
    # (an undo point) before a single block has run: what was read still goes back into the file
    old = Fx(OLD); smooth(old, low=3, mid=-9, high=-2, lo=300, hi=600); old.settle(); s142 = old.save(); old.close()
    mid = Fx(NEW); mid.load(s142); mid.setvar('slider16', 1); resaved = mid.save('resaved.bin'); mid.close()
    new = Fx(NEW); new.load(resaved); new.settle(); curve = new.get(CURVE); new.close()
    assert curve == 0

def test_copy_from_1_4_2_keeps_its_curve_if_the_host_resets_the_slider_after_loading():
    # a state from 1.4.2 has no value for the curve slider; a host that puts it to its default (1) after the saved
    # data was read must not change the copy's sound
    old = Fx(OLD); smooth(old, low=3, mid=-9, high=-2, lo=300, hi=600); old.settle(); s142 = old.save()
    new = Fx(NEW); new.load(s142); new.setvar('slider16', 1)
    old2 = Fx(OLD); old2.load(s142)
    x = noise(0.3); ya, yb = old2.run(x), new.run(x); curve = new.get(CURVE)
    old.close(); old2.close(); new.close()
    assert curve == 0 and np.array_equal(ya, yb)
