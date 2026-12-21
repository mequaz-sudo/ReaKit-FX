"""Test rig for the 3-Band EQ: drives the real JSFX file through jsfxrun and measures what comes out."""
import os, subprocess, tempfile, math, re, base64
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
RUNNER = os.environ.get('EQ3_RUNNER', os.path.join(HERE, 'runner', 'jsfxrun'))                # runner/build.sh
SHIPPED = os.path.join(REPO, 'Eon_JSFX', 'FX', '3BandEQ_ReaKit.jsfx')
NEW = os.environ.get('EQ3_JSFX', SHIPPED)                                                    # the file under test
OLD = os.path.join(HERE, 'ref142', 'Eon_JSFX', 'FX', '3BandEQ_ReaKit.jsfx')                   # 1.4.2 (setup_ref.sh)

def work_tree(name):
    """A scratch folder laid out like the repository (work/<name>/Eon_JSFX/FX, with ReaKit beside it), so a changed
    copy of the plugin written there finds its includes. Returns the FX folder."""
    root = os.path.join(HERE, 'work', name); fxdir = os.path.join(root, 'Eon_JSFX', 'FX'); os.makedirs(fxdir, exist_ok=True)
    link = os.path.join(root, 'ReaKit')
    if not os.path.islink(link): os.symlink(os.path.join(REPO, 'ReaKit'), link)
    return fxdir
FS = 48000
# LOSER's gain constant (cAmpDB = 8.65617025, where 20 / ln 10 is 8.68589): a knob's dB plays as 1.0034 true dB,
# so 24 on a knob is 24.08 dB. SMOOTH uses the same constant. Tests compare against the knob in true dB.
KNOB = (20 / math.log(10)) / 8.65617025
# the plugin's sliders, by number
LOW, F_LO, MID, F_HI, HIGH, OUT, LOW_ON, MID_ON, HIGH_ON, OUT_ON, LINK, NAMEBAR, NATIVE, FILTER, DISPLAY, CURVE = range(1, 17)

class Fx:
    def __init__(self, path=NEW, srate=FS, block=64):
        self.tmp = tempfile.mkdtemp(prefix='eq3_')
        self.p = subprocess.Popen([RUNNER], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        self.srate = srate
        self.cmd('srate %d' % srate); self.cmd('block %d' % block); self.cmd('open ' + path)
        self.setvar('ext_nodenorm', 1)   # the host's own anti-denormal offset (1e-16 on every input sample) off: exact compares
    def cmd(self, line):
        self.p.stdin.write(line + '\n'); self.p.stdin.flush()
        ans = self.p.stdout.readline().strip()
        if not ans.startswith('ok'): raise RuntimeError('%s -> %s' % (line, ans))
        return ans[2:].strip()
    def set(self, slider, value): self.cmd('set %d %.17g' % (slider, value))
    def get(self, slider): return float(self.cmd('get %d' % slider))
    def has(self, slider): return self.cmd('has %d' % slider) == '1'
    def var(self, name): return float(self.cmd('var ' + name))
    def setvar(self, name, value): self.cmd('setvar %s %.17g' % (name, value))
    def run(self, x):
        """x: (n, 2) or (n,) samples in; returns (n, 2) out."""
        x = np.asarray(x, dtype='<f8'); x = np.stack([x, x], 1) if x.ndim == 1 else x
        a, b = os.path.join(self.tmp, 'in.f64'), os.path.join(self.tmp, 'out.f64')
        np.ascontiguousarray(x).tofile(a); self.cmd('run %s %s' % (a, b))
        return np.fromfile(b, dtype='<f8').reshape(-1, 2)
    def save(self, name='state.bin'): p = os.path.join(self.tmp, name); self.cmd('save ' + p); return p
    def load(self, path): self.cmd('load ' + path)
    def load_state(self, sliders, data=b''):
        """Load a state as a host does: sliders {number: value} and the @serialize data's bytes."""
        import struct
        p = os.path.join(self.tmp, 'given.bin')
        with open(p, 'wb') as f:
            f.write(struct.pack('<I', len(sliders)))
            for i, v in sorted(sliders.items()): f.write(struct.pack('<Id', i - 1, v))
            f.write(struct.pack('<Q', len(data))); f.write(data)
        self.load(p)
    def settle(self, seconds=0.25): self.run(np.zeros(int(self.srate * seconds)))
    def response(self, seconds=1.0):
        """The settled magnitude response in dB: (freqs, dB), from an impulse after the glides have landed."""
        self.settle()
        n = int(self.srate * seconds); x = np.zeros(n); x[0] = 1.0
        y = self.run(x)[:, 0]
        return np.fft.rfftfreq(n, 1 / self.srate), 20 * np.log10(np.maximum(np.abs(np.fft.rfft(y)), 1e-12))
    def close(self):
        try: self.p.stdin.close(); self.p.wait(timeout=5)
        except Exception: self.p.kill()

def smooth(fx, low=0, mid=0, high=0, lo=200, hi=2000):
    """Put a copy on SMOOTH with these band levels (dB) and crossovers (Hz)."""
    fx.set(FILTER, 1); fx.set(F_LO, lo); fx.set(F_HI, hi); fx.set(LOW, low); fx.set(MID, mid); fx.set(HIGH, high)

def band(f, d, lo, hi):
    m = (f >= lo) & (f <= hi); return f[m], d[m]
def at(f, d, hz): return float(d[np.argmin(np.abs(f - hz))])
def audible(f, d): return band(f, d, 20, 20000)

# ── the display's curves, headless ──
# No @gfx runs here, so a copy of the plugin gets two test-only lines: @block calls the display's own eq3_curves()
# when asked, and @sample then plays the curve table out instead of audio. The plugin file itself carries no hook.
HOOK_BLOCK = "eq3_t_go ? ( eq3_t_go = 0; eq3_curves(); eq3_t_n = 0; eq3_t_dump = 1; );\n"
HOOK_SAMPLE = "eq3_t_dump ? ( spl0 = eq3_t_n < 1024 ? eq3_cv[eq3_t_n] : 0; spl1 = 0; eq3_t_n += 1; );\n"
def hooked(path):
    s = open(path, newline='').read()
    assert s.count('\n@sample\n') == 1 and s.count('\n@gfx ') == 1
    s = s.replace('\n@sample\n', '\n' + HOOK_BLOCK + '\n@sample\n').replace('\n@gfx ', '\n' + HOOK_SAMPLE + '\n@gfx ')
    fxdir = work_tree('hooked') if path == NEW else os.path.dirname(OLD)
    out = os.path.join(fxdir, '3BandEQ_hooked.jsfx'); open(out, 'w', newline='').write(s); return out

DISPLAY_HZ = 20 * 1000 ** (np.arange(256) / 255.0)   # the display's 256 points
def drawn(fx):
    """What the display would draw now: {'sum', 'low', 'mid', 'high'} -> 256 dB values at DISPLAY_HZ."""
    fx.settle(0.05); fx.setvar('eq3_t_go', 1)
    y = fx.run(np.zeros(1024 + 64))[:1024, 0]; fx.setvar('eq3_t_dump', 0)
    return dict(sum=y[:256], low=y[256:512], mid=y[512:768], high=y[768:1024])
