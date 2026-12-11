"""iterate.py NN [gapfile]  -> render draft, score, compare, append to LOOP.md"""
import sys, os, subprocess, io, contextlib
HERE = os.path.dirname(os.path.abspath(__file__)); os.chdir(HERE)
nn = int(sys.argv[1]); name = f'iter_{nn:02d}'
full = len(sys.argv) > 3 and sys.argv[3] == 'full'
BL = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
env = dict(os.environ, OUT=os.path.join(HERE, f'raw_{name}.png'), DRAFT='0' if full else '1')
r = subprocess.run([BL, '-b', '--factory-startup', '--python', 'build.py'], env=env, capture_output=True, text=True)
print(chr(10).join(l for l in r.stdout.splitlines() if 'Error' in l or 'Traceback' in l or 'rendered' in l)); print(r.stderr[-800:] if r.returncode else '')
subprocess.run([sys.executable, 'post.py', f'raw_{name}.png', name + '.png'], check=True)
import gap
buf = io.StringIO()
with contextlib.redirect_stdout(buf): rows, n = gap.score(name + '.png')
refs = [('v2_0053_place_ghost_menu', 'v2_0186_hit_numbers'), ('v2_0075_upgrade_panel', 'v1b_0940_wave5_enemies_hp'), ('v2_0046_vote_start_hud', 'v2_0226_explosion_vfx')][nn % 3]
subprocess.run([sys.executable, 'compare.py', name + '.png', name + '_compare.jpg', *refs], check=True)
txt = f'\n## Iteration {nn:02d}\n\n```\n' + buf.getvalue().strip() + '\n```\n'
if len(sys.argv) > 2 and os.path.exists(sys.argv[2]): txt += '\nVisual gap list:\n' + open(sys.argv[2]).read().strip() + '\n'
if not os.path.exists('LOOP.md'): open('LOOP.md', 'w').write('# Aether match loop log\n\nBand = min..max over the 7 Aether gameplay frames (960x540 analysis). Pass = inside band or within 10% of band width of an edge.\n')
open('LOOP.md', 'a').write(txt)
print(buf.getvalue())
