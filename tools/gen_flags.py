#!/usr/bin/env python3
"""Draws the small flag icons used in the language dropdown (assets/flags/*.png).

    python3 tools/gen_flags.py

nb = Norway, en = United Kingdom, ar = United Arab Emirates, zh = China, hi = India,
es = Spain, fr = France, bn = Bangladesh, pt = Brazil, id = Indonesia, ur = Pakistan,
he = Israel, da = Denmark, sv = Sweden, de = Germany, ja = Japan, ko = South Korea.
Drawn at 4x and scaled down for smooth edges; corners are slightly rounded.
"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "flags")
W, H = 48, 32       # final size (3:2)
S = 4               # supersampling


def canvas():
    return Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))


def finish(img, name):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius=5 * S, fill=255)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    # thin soft border so white parts read on white buttons
    ImageDraw.Draw(out).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius=5 * S,
                                          outline=(28, 35, 64, 50), width=S)
    out.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, name))
    print("wrote", name)


def norway():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    u = h / 16  # flag is 22 x 16 units
    d.rectangle([0, 0, w, h], fill=(186, 12, 47))
    d.rectangle([6 * u, 0, 10 * u, h], fill="white")
    d.rectangle([0, 6 * u, w, 10 * u], fill="white")
    d.rectangle([7 * u, 0, 9 * u, h], fill=(0, 32, 91))
    d.rectangle([0, 7 * u, w, 9 * u], fill=(0, 32, 91))
    finish(img, "nb.png")


def uk():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    blue, red = (1, 33, 105), (200, 16, 46)
    d.rectangle([0, 0, w, h], fill=blue)
    d.line([(0, 0), (w, h)], fill="white", width=int(h * 0.2))
    d.line([(0, h), (w, 0)], fill="white", width=int(h * 0.2))
    d.line([(0, 0), (w, h)], fill=red, width=int(h * 0.07))
    d.line([(0, h), (w, 0)], fill=red, width=int(h * 0.07))
    d.rectangle([w / 2 - h * 0.17, 0, w / 2 + h * 0.17, h], fill="white")
    d.rectangle([0, h / 2 - h * 0.17, w, h / 2 + h * 0.17], fill="white")
    d.rectangle([w / 2 - h * 0.1, 0, w / 2 + h * 0.1, h], fill=red)
    d.rectangle([0, h / 2 - h * 0.1, w, h / 2 + h * 0.1], fill=red)
    finish(img, "en.png")


def uae():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h / 3], fill=(0, 115, 47))
    d.rectangle([0, h / 3, w, 2 * h / 3], fill="white")
    d.rectangle([0, 2 * h / 3, w, h], fill=(0, 0, 0))
    d.rectangle([0, 0, w / 4, h], fill=(255, 0, 0))
    finish(img, "ar.png")


import math


def star(d, cx, cy, r, rot=0.0, fill="white"):
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * 0.382
        a = -math.pi / 2 + rot + i * math.pi / 5
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=fill)


def stripes(name, colors, vertical=False):
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    n = len(colors)
    for i, c in enumerate(colors):
        if vertical:
            d.rectangle([w * i / n, 0, w * (i + 1) / n, h], fill=c)
        else:
            d.rectangle([0, h * i / n, w, h * (i + 1) / n], fill=c)
    return img, d


def nordic(name, bg, cross):
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill=bg)
    t = h * 0.2
    x = w * 0.36
    d.rectangle([x - t / 2, 0, x + t / 2, h], fill=cross)
    d.rectangle([0, h / 2 - t / 2, w, h / 2 + t / 2], fill=cross)
    finish(img, name)


def china():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill=(238, 28, 37))
    u = h / 20
    star(d, 5 * u, 5 * u, 3 * u, fill=(255, 255, 0))
    for (x, y) in [(10, 2), (12, 4), (12, 7), (10, 9)]:
        star(d, x * u, y * u, 1 * u, rot=math.atan2(5 - y, 5 - x) + math.pi / 2, fill=(255, 255, 0))
    finish(img, "zh.png")


def india():
    img, d = stripes("hi", [(255, 153, 51), (255, 255, 255), (19, 136, 8)])
    w, h = W * S, H * S
    r = h / 6 * 0.9
    d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], outline=(0, 0, 128), width=S)
    for i in range(12):
        a = i * math.pi / 12
        d.line([(w / 2 - math.cos(a) * r, h / 2 - math.sin(a) * r), (w / 2 + math.cos(a) * r, h / 2 + math.sin(a) * r)], fill=(0, 0, 128), width=max(1, S // 2))
    finish(img, "hi.png")


def spain():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill=(170, 21, 27))
    d.rectangle([0, h / 4, w, h * 3 / 4], fill=(241, 191, 0))
    finish(img, "es.png")


def france():
    img, d = stripes("fr", [(0, 35, 149), (255, 255, 255), (237, 41, 57)], vertical=True)
    finish(img, "fr.png")


def bangladesh():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill=(0, 106, 78))
    r = h * 0.3
    cx = w * 0.45
    d.ellipse([cx - r, h / 2 - r, cx + r, h / 2 + r], fill=(244, 42, 65))
    finish(img, "bn.png")


def brazil():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill=(0, 156, 59))
    m = h * 0.12
    d.polygon([(w / 2, m), (w - m, h / 2), (w / 2, h - m), (m, h / 2)], fill=(255, 223, 0))
    r = h * 0.25
    d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], fill=(0, 39, 118))
    d.arc([w / 2 - r * 1.6, h / 2 - r * 0.6, w / 2 + r * 1.2, h / 2 + r * 2.4], 230, 300, fill="white", width=S * 2)
    finish(img, "pt.png")


def indonesia():
    img, d = stripes("id", [(206, 17, 38), (255, 255, 255)])
    finish(img, "id.png")


def pakistan():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill=(1, 65, 28))
    d.rectangle([0, 0, w / 4, h], fill="white")
    cx, cy, r = w * 0.625, h / 2, h * 0.3
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill="white")
    r2 = r * 0.82
    ox, oy = cx + r * 0.22, cy - r * 0.18
    d.ellipse([ox - r2, oy - r2, ox + r2, oy + r2], fill=(1, 65, 28))
    star(d, cx + r * 0.42, cy - r * 0.3, r * 0.3, rot=0.6)
    finish(img, "ur.png")


def israel():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    blue = (0, 56, 184)
    d.rectangle([0, 0, w, h], fill="white")
    d.rectangle([0, h * 0.1, w, h * 0.25], fill=blue)
    d.rectangle([0, h * 0.75, w, h * 0.9], fill=blue)
    cx, cy, r = w / 2, h / 2, h * 0.2
    for rot in (0, math.pi):
        pts = [(cx + math.cos(-math.pi / 2 + rot + i * 2 * math.pi / 3) * r, cy + math.sin(-math.pi / 2 + rot + i * 2 * math.pi / 3) * r) for i in range(3)]
        d.polygon(pts, outline=blue, width=S)
    finish(img, "he.png")


def germany():
    img, d = stripes("de", [(0, 0, 0), (221, 0, 0), (255, 206, 0)])
    finish(img, "de.png")


def japan():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill="white")
    r = h * 0.3
    d.ellipse([w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r], fill=(188, 0, 45))
    finish(img, "ja.png")


def korea():
    img = canvas()
    d = ImageDraw.Draw(img)
    w, h = W * S, H * S
    d.rectangle([0, 0, w, h], fill="white")
    cx, cy, r = w / 2, h / 2, h * 0.25
    red, blue = (205, 46, 58), (0, 71, 160)
    # taegeuk: red top half, blue bottom half, with the two small swirls
    d.pieslice([cx - r, cy - r, cx + r, cy + r], 180, 360, fill=red)
    d.pieslice([cx - r, cy - r, cx + r, cy + r], 0, 180, fill=blue)
    d.ellipse([cx - r, cy - r / 2, cx, cy + r / 2], fill=red)
    d.ellipse([cx, cy - r / 2, cx + r, cy + r / 2], fill=blue)
    # trigrams (simplified as three bars) in the corners
    for (fx, fy) in [(0.2, 0.22), (0.8, 0.22), (0.2, 0.78), (0.8, 0.78)]:
        for k in range(3):
            y = h * fy + (k - 1) * h * 0.06
            d.rectangle([w * fx - h * 0.09, y - h * 0.018, w * fx + h * 0.09, y + h * 0.018], fill=(0, 0, 0))
    finish(img, "ko.png")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    norway()
    uk()
    uae()
    china()
    india()
    spain()
    france()
    bangladesh()
    brazil()
    indonesia()
    pakistan()
    israel()
    nordic("da.png", (200, 16, 46), "white")
    nordic("sv.png", (0, 106, 167), (254, 204, 0))
    germany()
    japan()
    korea()
