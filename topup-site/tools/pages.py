# Builds public/*.html from shared head/scripts + per-page bodies in tools/pages/*.html.
# Run: python3 tools/pages.py   (re-run after editing a body file)
import pathlib, re
root = pathlib.Path(__file__).resolve().parent.parent
HEAD = '''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="theme-color" content="#101116">
<meta name="description" content="Nexora: Your Digital Game Store. Top up game currencies and in-game items.">
<title>{title}</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap">
<link rel="icon" type="image/png" href="assets/brand/favicon.png">
<link rel="stylesheet" href="nx.css">
</head>
'''
SCRIPTS = '''<script src="https://cdnjs.cloudflare.com/ajax/libs/gsap/3.12.5/gsap.min.js"></script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/gsap/3.12.5/ScrollTrigger.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/lenis@1.1.13/dist/lenis.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/motion@11.11.13/dist/motion.js"></script>
<script src="https://cdn.jsdelivr.net/npm/rough-notation@0.5.1/lib/rough-notation.iife.js"></script>
<script src="https://cdn.jsdelivr.net/npm/animejs@3.2.2/lib/anime.min.js"></script>
<script src="catalog.js"></script>
<script src="api.js"></script>
<script src="app.js"></script>
'''
for src in sorted((root / 'tools/pages').glob('*.html')):
    body = src.read_text()
    m = re.match(r'<!--\s*title:\s*(.*?)\s*-->\n', body)
    title = m.group(1) if m else 'Nexora'
    body = body[m.end():] if m else body
    body = body.replace('<!-- scripts -->', SCRIPTS.rstrip())
    (root / 'public' / src.name).write_text(HEAD.format(title=title) + body + '</html>\n')
    print('built', src.name)
