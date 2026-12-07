# Generates the 4 feature Lottie animations (Nexora line icons, 3 s at 30 fps; the page plays them at half speed).
# Run: python3 tools/lottie.py
import json, pathlib
out = pathlib.Path(__file__).resolve().parent.parent / 'public/assets/lottie'
OP = 90
LINE = [0.655, 0.545, 0.980, 1]   # #A78BFA
GLOW = [0.545, 0.361, 0.965, 1]   # #8B5CF6
E = {'i': {'x': [0.4], 'y': [1]}, 'o': {'x': [0.6], 'y': [0]}}
def st(v): return {'a': 0, 'k': v}
def kf(*pairs):  # (frame, value) pairs
    ks = []
    for n, (t, v) in enumerate(pairs):
        k = {'t': t, 's': v if isinstance(v, list) else [v]}
        if n < len(pairs) - 1: k.update(E)
        ks.append(k)
    return {'a': 1, 'k': ks}
def tr(p=(0, 0), o=None, s=None):
    return {'ty': 'tr', 'p': p if isinstance(p, dict) else st(list(p)), 'a': st([0, 0]), 's': s or st([100, 100]), 'r': st(0), 'o': o or st(100), 'sk': st(0), 'sa': st(0)}
def path(pts, closed=True, k=3, off=-36):
    v = [[x * k + off, y * k + off] for x, y in pts]
    return {'ty': 'sh', 'ks': st({'i': [[0, 0]] * len(v), 'o': [[0, 0]] * len(v), 'v': v, 'c': closed})}
def stroke(w=4): return {'ty': 'st', 'c': st(LINE), 'o': st(100), 'w': st(w), 'lc': 2, 'lj': 2, 'ml': 4}
def trim(start=0, end=35, out_at=66):  # draw on, hold, erase forward: loops cleanly
    return {'ty': 'tm', 's': kf((0, 0), (out_at, 0), (OP - 2, 100)), 'e': kf((start, 0), (end, 100)), 'o': st(0), 'm': 1}
def group(items, t=None): return {'ty': 'gr', 'it': items + [t or tr()]}
def layer(shapes, ind):
    return {'ddd': 0, 'ind': ind, 'ty': 4, 'nm': f'l{ind}', 'sr': 1, 'ao': 0, 'ip': 0, 'op': OP, 'st': 0, 'bm': 0,
            'ks': {'o': st(100), 'r': st(0), 'p': st([48, 48, 0]), 'a': st([0, 0, 0]), 's': st([100, 100, 100])}, 'shapes': shapes}
def glow():
    return layer([group([{'ty': 'el', 'p': st([0, 0]), 's': st([76, 76])}, {'ty': 'fl', 'c': st(GLOW), 'o': kf((0, 10), (45, 24), (OP, 10)), 'r': 1}])], 99)
def anim(name, shapes):
    data = {'v': '5.7.4', 'fr': 30, 'ip': 0, 'op': OP, 'w': 96, 'h': 96, 'nm': name, 'ddd': 0, 'assets': [], 'layers': [layer(shapes, 1), glow()]}
    (out / f'{name}.json').write_text(json.dumps(data, separators=(',', ':')))

# Fast Processing: lightning bolt drawn on, with a small spark line.
anim('fast', [
    group([path([(13, 2), (4, 14), (11, 14), (10, 22), (19, 10), (12, 10)]), trim(0, 32), stroke()]),
    group([path([(19, 3), (21, 1)], False), path([(21, 6), (23, 6)], False), trim(28, 40), stroke(3)]),
])
# Secure Payments: shield, then the check mark.
anim('secure', [
    group([path([(12, 3), (4, 6), (4, 12), (5, 16), (8, 19.5), (12, 21), (16, 19.5), (19, 16), (20, 12), (20, 6)]), trim(0, 34), stroke()]),
    group([path([(9, 12), (11, 14), (15, 10)], False), trim(30, 46), stroke()]),
])
# Easy Top-Up: phone outline, a gem drops in.
anim('easy', [
    group([{'ty': 'rc', 'p': st([0, 0]), 's': st([36, 58]), 'r': st(8)}, trim(0, 34), stroke()]),
    group([path([(12, 6), (8, 10), (12, 15), (16, 10)], True, 1.6, -19.2), {'ty': 'fl', 'c': st(LINE), 'o': st(100), 'r': 1}],
          tr(kf((26, [0, -22]), (44, [0, 0])), kf((0, 0), (26, 0), (36, 100), (68, 100), (OP - 4, 0)))),
])
# Responsive Support: chat bubble, three dots appear one by one.
dots = [group([{'ty': 'el', 'p': st([x, -4]), 's': st([6, 6])}, {'ty': 'fl', 'c': st(LINE), 'o': st(100), 'r': 1}],
              tr(o=kf((0, 0), (30 + i * 8, 0), (38 + i * 8, 100), (68, 100), (OP - 4, 0)))) for i, x in enumerate((-10, 0, 10))]
anim('support', [group([path([(4, 5), (20, 5), (20, 16), (9, 16), (4, 20)]), trim(0, 32), stroke()])] + dots)
print('wrote', sorted(p.name for p in out.iterdir()))
