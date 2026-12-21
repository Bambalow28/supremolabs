"""One 1200x630 share card per live product -> web/social/<slug>.png.
Run by hand when a product's name, tagline, icon or color changes; the PNGs are
committed. Reads lib/data/products.dart so there is one source of truth."""
import re, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

src = open('lib/data/products.dart').read()
FONT = '/System/Library/Fonts/Supplemental/Bodoni 72.ttc'
ITAL = '/System/Library/Fonts/Supplemental/Baskerville.ttc'
for blk in re.findall(r"Product\((.*?)\n  \),", src, re.S):
    g = lambda k: (re.search(k + r": '([^']*)'", blk) or [None, None])[1]
    route, name, tag, icon = g('route'), g('name'), g('tagline'), g('icon')
    gnd = re.search(r"ground: Color\(0x([0-9A-Fa-f]{8})\)", blk)
    acc = re.search(r"accent: Color\(0x([0-9A-Fa-f]{8})\)", blk)
    if not (route and gnd and acc):
        continue
    hx = lambda m: tuple(int(m.group(1)[i:i + 2], 16) for i in (2, 4, 6))
    ground, accent = hx(gnd), hx(acc)
    im = Image.new('RGB', (1200, 630), ground)
    glow = Image.new('RGB', (1200, 630), ground)
    ImageDraw.Draw(glow).ellipse((-100, -250, 900, 650), fill=accent)
    im = Image.blend(im, glow.filter(ImageFilter.GaussianBlur(160)), .28)
    d = ImageDraw.Draw(im)
    x = 90
    if icon:
        ic = Image.open('assets/' + icon.removeprefix('assets/')).convert('RGBA').resize((300, 300), Image.LANCZOS)
        mask = Image.new('L', (300, 300), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, 299, 299), 66, fill=255)
        im.paste(ic, (x, 165), mask)
        x += 300 + 70
    d.text((x, 190), 'SUPREMO LABS PRESENTS', font=ImageFont.truetype(FONT, 24), fill=(205, 178, 122))
    size = 120
    f = ImageFont.truetype(FONT, size)
    while d.textlength(name, font=f) > 1200 - x - 60:
        size -= 6
        f = ImageFont.truetype(FONT, size)
    d.text((x, 235), name, font=f, fill=(238, 230, 211))
    d.text((x, 235 + size + 40), tag, font=ImageFont.truetype(ITAL, 38), fill=(190, 182, 165))
    slug = route.strip('/')
    import os; os.makedirs('web/social', exist_ok=True)
    im.save(f'web/social/{slug}.png', optimize=True)
    print(slug, file=sys.stderr)
