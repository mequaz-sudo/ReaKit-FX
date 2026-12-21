"""Writes the 1.5.0 preset file from 1.4.2's: every preset sets the fixed curve (slider 16 = 1); a SMOOTH preset
whose MID is the peak or the dip gets its MID knob relabelled to what its curve reached in 1.4.2, so it sounds the same."""
import sys, re, base64, os
from rig import *
from test_presets import play_preset
SRC = OLD + '.rpl'; DST = SHIPPED + '.rpl'

def fmt(v):
    s = ('%.1f' % v); s = s[:-2] if s.endswith('.0') else s
    return '0' if s == '-0' else s

def encode(payload):
    b = base64.b64encode(payload.encode()).decode()
    return '\r\n'.join('    ' + b[i:i + 128] for i in range(0, len(b), 128))

s = open(SRC, newline='').read()
pat = re.compile(r'(<PRESET `([^`]*)`\r\n)(.*?)(\r\n  >)', re.S)
# the encoder must reproduce 1.4.2's file byte for byte before anything is changed with it
assert pat.sub(lambda m: m.group(1) + encode(base64.b64decode(''.join(m.group(3).split())).decode()) + m.group(4), s) == s

def redo(m):
    name = m.group(2); payload = base64.b64decode(''.join(m.group(3).split())).decode()
    tok = payload.split(' '); old = list(tok[:64])
    tok[CURVE - 1] = '1'
    low, mid, high = (float(tok[i - 1]) for i in (LOW, MID, HIGH))
    if tok[FILTER - 1] == '1' and (mid > max(low, high) or mid < min(low, high)):
        ref = play_preset(OLD, old)
        reach = (ref.max() if mid > max(low, high) else ref.min()) / KNOB
        best = None
        for k in range(-3, 4):
            cand = round(reach, 1) + k / 10; t = list(tok[:64]); t[MID - 1] = fmt(cand)
            d = np.abs(play_preset(NEW, t) - ref).max()
            if best is None or d < best[0]: best = (d, cand)
        print('%-16s MID %5s -> %5s   (1.4.2 reached %+.2f; now within %.3f dB of 1.4.2)' % (name, tok[MID - 1], fmt(best[1]), reach, best[0]))
        tok[MID - 1] = fmt(best[1])
    else: print('%-16s unchanged but for the curve' % name)
    return m.group(1) + encode(' '.join(tok)) + m.group(4)

out = pat.sub(redo, s)
open(DST, 'w', newline='').write(out)
