"""The factory presets: each sets the fixed curve, and each still sounds as it did in 1.4.2."""
from rig import *

def presets(jsfx):
    """[(name, [64 slider tokens])] from the plugin's preset file (.rpl), in the file's order."""
    s = open((SHIPPED if jsfx == NEW else jsfx) + '.rpl', newline='').read(); out = []
    for m in re.finditer(r'<PRESET `([^`]*)`\r?\n(.*?)\r?\n\s*>', s, re.S):
        out.append((m.group(1), base64.b64decode(''.join(m.group(2).split())).decode().split(' ')[:64]))
    return out

def play_preset(jsfx, tokens):
    fx = Fx(jsfx)
    for i, tok in enumerate(tokens):
        if tok != '-': fx.set(i + 1, float(tok))
    f, d = audible(*fx.response()); fx.close(); return d

def test_the_presets_are_the_same_fifteen():
    assert [n for n, _ in presets(NEW)] == [n for n, _ in presets(OLD)] and len(presets(NEW)) == 15

def test_every_preset_sets_the_fixed_curve():
    without = [n for n, t in presets(NEW) if t[CURVE - 1] != '1']
    assert not without, 'no curve in: ' + ', '.join(without)

def test_every_preset_sounds_as_it_did_in_1_4_2():
    for (name, new), (_, old) in zip(presets(NEW), presets(OLD)):
        diff = np.abs(play_preset(NEW, new) - play_preset(OLD, old)).max()
        assert diff < 0.05, '%s differs from 1.4.2 by %.2f dB' % (name, diff)

def test_presets_change_nothing_but_mid_and_the_curve():
    for (name, new), (_, old) in zip(presets(NEW), presets(OLD)):
        moved = [i + 1 for i in range(64) if new[i] != old[i] and i + 1 not in (MID, CURVE)]
        assert not moved, '%s: sliders %s changed' % (name, moved)

# ── the demo project among the templates: REAPER saved it with 1.4 (its 3-Band on SMOOTH, the Vocal Presence preset
# as it was then, and @serialize data without a curve), so it is a copy from 1.4 and keeps its sound ──
DEMO = os.path.join(REPO, 'Templates', 'ReaKit FX - One track demo.rpp')
def demo_state():
    s = open(DEMO, newline='', errors='replace').read()
    m = re.findall(r'<JS "[^"]*3BandEQ_ReaKit\.jsfx" ""\r?\n\s*([^\r\n]*)\r?\n\s*>\s*JS_DIMS[^\r\n]*\r?\n\s*<JS_SER\r?\n(.*?)\r?\n\s*>', s, re.S)
    assert len(m) == 1
    tok = m[0][0].split(' ')[:64]
    return {i + 1: float(t) for i, t in enumerate(tok) if t != '-'}, base64.b64decode(''.join(m[0][1].split()))

def test_demo_project_saved_by_reaper_with_1_4_plays_as_it_did():
    sliders, data = demo_state()
    assert sliders[FILTER] == 1 and len(data) > 0                # a SMOOTH copy with saved data: what the fix must leave
    a, b = Fx(OLD), Fx(NEW); a.load_state(sliders, data); b.load_state(sliders, data)
    from test_unchanged import noise
    x = noise(0.3); ya, yb = a.run(x), b.run(x); curve = b.get(CURVE); a.close(); b.close()
    assert curve == 0 and np.array_equal(ya, yb)
