"""Postbuild: link previews read the HTML the server sends, and the SPA sends
one index.html for every path. Write a copy of it per public route with that
route's own title / description / share card, as <route>.html (firebase.json
has cleanUrls on, so /travelsync serves travelsync.html)."""
import os, re

W = 'build/web'
base = open(f'{W}/index.html').read()
prod = open('lib/data/products.dart').read()
router = open('lib/app/router.dart').read()
legal = open('lib/app/app_legal_pages.dart').read()

products = {}
for blk in re.findall(r"Product\((.*?)\n  \),", prod, re.S):
    g = lambda k: (re.search(k + r": '([^']*)'", blk) or [None, None])[1]
    if g('route'):
        products[g('route')] = (g('name'), g('tagline'), g('category'))

routes = set(re.findall(r"^\s*'(/[^']*)':", router, re.M))
legal_names = {}
for slug, nm in re.findall(r"^\s*'(\w+)': const _App\(\s*'([^']+)'", legal, re.M):
    legal_names[slug] = nm
    routes |= {f'/{slug}/privacy', f'/{slug}/support'}
    if slug == 'stanverse':  # the only app with terms here
        routes.add(f'/{slug}/terms')
routes = {r for r in routes if r != '/' and not r.endswith(('/desk', '/personal'))}
# only keep legal routes the app really registers

LEGAL = {'privacy': 'Privacy Policy', 'support': 'Support', 'terms': 'Terms of Use'}
SITE = 'https://supremolabs.com'

def meta(route):
    root = '/' + route.split('/')[1]
    name, tag, cat = products.get(root, (None, None, None))
    if not name and root[1:] in legal_names:
        name = legal_names[root[1:]]
    if route == '/about':
        return ('About · Supremo Labs',
                'An independent studio, quietly building the tools that run a life.', None)
    if not name:
        return None
    img = f'{SITE}/social/{root[1:]}.png' if os.path.exists(f'web/social/{root[1:]}.png') else None
    last = route.split('/')[-1]
    if route != root and last in LEGAL:  # also covers apps with no product page
        return (f'{name} {LEGAL[last]} · Supremo Labs', f'{name} {LEGAL[last].lower()}.', img)
    if not tag:
        return None
    return (f'{name} — {tag} · Supremo Labs', f'{name}: {tag} A {cat.lower()} app from Supremo Labs.', img)

def esc(s):
    return s.replace('&', '&amp;').replace('"', '&quot;').replace('<', '&lt;')

def sub(html, pat, rep):
    new, n = re.subn(pat, lambda _: rep, html, count=1)
    assert n == 1, pat
    return new

n = 0
for route in sorted(routes):
    m = meta(route)
    if not m:
        continue
    title, desc, img = m
    h = base
    h = sub(h, r'<title>.*?</title>', f'<title>{esc(title)}</title>')
    h = sub(h, r'<meta name="description"[^>]*>', f'<meta name="description" content="{esc(desc)}">')
    h = sub(h, r'<meta property="og:title"[^>]*>', f'<meta property="og:title" content="{esc(title)}">')
    h = sub(h, r'<meta property="og:description"[^>]*>', f'<meta property="og:description" content="{esc(desc)}">')
    h = sub(h, r'<meta property="og:url"[^>]*>', f'<meta property="og:url" content="{SITE}{route}">')
    h = sub(h, r'<meta name="twitter:title"[^>]*>', f'<meta name="twitter:title" content="{esc(title)}">')
    h = sub(h, r'<meta name="twitter:description"[^>]*>', f'<meta name="twitter:description" content="{esc(desc)}">')
    if img:
        h = sub(h, r'<meta property="og:image" [^>]*>', f'<meta property="og:image" content="{img}">')
        h = sub(h, r'<meta name="twitter:image"[^>]*>', f'<meta name="twitter:image" content="{img}">')
    h = h.replace('<meta property="og:url"', f'<link rel="canonical" href="{SITE}{route}">\n  <meta property="og:url"', 1)
    out = f'{W}{route}.html'
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(out, 'w').write(h)
    n += 1
print(f'seo: {n} route pages')
