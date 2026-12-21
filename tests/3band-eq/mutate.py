"""Mutation check: break one thing in a copy of the plugin, run the tests, report which fail. Usage: mutate.py NAME"""
import sys, subprocess, os
import rig
SRC = rig.SHIPPED
DST = os.path.join(rig.work_tree('mut'), '3BandEQ_ReaKit.jsfx')
MUT = {
  'old state loads as fixed curve': ("eq3_curve_srz = eq3_curve_srz >= 0.5 ? 1 : 0; ) : eq3_curve_srz = 0;", "eq3_curve_srz = eq3_curve_srz >= 0.5 ? 1 : 0; ) : eq3_curve_srz = 1;"),
  'curve not written': ("  file_var(0, eq3_curve_srz);\n) : eq3_srz_rd ? (", ") : eq3_srz_rd ? ("),
  'curve not taken again': ("    eq3_curve != eq3_curve_srz ? ( eq3_curve = eq3_curve_srz; slider_automate(eq3_curve); );", "    0;"),
}
def run(name, tests=()):
    a, b = MUT[name]; s = open(SRC, newline='').read(); assert s.count(a) == 1, name
    open(DST, 'w', newline='').write(s.replace(a, b))
    r = subprocess.run([sys.executable, '-m', 'pytest', '-q', '--no-header', '-p', 'no:cacheprovider', *tests],
                       env=dict(os.environ, EQ3_JSFX=DST), capture_output=True, text=True, cwd=os.path.dirname(os.path.abspath(__file__)))
    failed = [l.split(' - ')[0].replace('FAILED ', '') for l in r.stdout.splitlines() if l.startswith('FAILED')]
    print('%-34s -> %s' % (name, r.stdout.strip().splitlines()[-1]));
    for f in failed: print('      ' + f)
if __name__ == '__main__':
    for n in (sys.argv[1:] or MUT): run(n)
