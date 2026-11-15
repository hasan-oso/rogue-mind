"""Regenerate every logo raster from docs/store/brand/rogue-mind-icon-A.svg (single source).
  python tool/gen_logo.py
Outputs: android launcher (legacy + adaptive foreground/background), store/icon-512.png,
docs/store/icon-512.png, assets/icons/logo.png (rounded UI emblem), site/privacy.html favicon.
Requires: pymupdf, pillow.
"""
import base64
import io
import os
import re

import fitz
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SVG = os.path.join(ROOT, "docs", "store", "brand", "rogue-mind-icon-A.svg")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
src = open(SVG, encoding="utf-8").read()
src = re.sub(r"<metadata>.*?</metadata>", "", src, flags=re.S)


GLOW_TAG = '<circle cx="214" cy="292" r="90" fill="url(#glow)"/>'
BG_TAG = '<rect width="512" height="512" fill="url(#bg)"/>'


def _raster(svg, px):
    doc = fitz.open(stream=svg.encode("utf-8"), filetype="svg")
    page = doc[0]
    z = px / page.rect.width
    pm = page.get_pixmap(matrix=fitz.Matrix(z, z), alpha=True)
    return Image.open(io.BytesIO(pm.tobytes("png"))).convert("RGBA")


def _radial(px, vb, cx, cy, r, stops):
    """Radial gradient layer (MuPDF renders SVG gradients as solid black, so they are drawn here).
    vb = (x0, y0, side) of the viewBox; stops = [(offset, (r, g, b, a))]."""
    import numpy as np
    x0, y0, side = vb
    ys, xs = np.mgrid[0:px, 0:px].astype("float64")
    ux, uy = x0 + (xs + 0.5) * side / px, y0 + (ys + 0.5) * side / px
    t = np.clip(np.hypot(ux - cx, uy - cy) / r, 0, 1)
    offs = [o for o, _ in stops]
    out = np.stack([np.interp(t, offs, [c[i] for _, c in stops]) for i in range(4)], axis=-1)
    return Image.fromarray(out.round().astype("uint8"), "RGBA")


def render(svg, px):
    """svg is the logo (optionally foreground-only). Layers: bg gradient, plate+grid, glow gradient, network+ring."""
    m = re.search(r'viewBox="([-\d.]+) ([-\d.]+) ([\d.]+) ', svg)
    vb = (float(m.group(1)), float(m.group(2)), float(m.group(3)))
    has_bg = BG_TAG in svg
    head_end = svg.index(GLOW_TAG)
    defs_end = svg.index("</defs>") + len("</defs>")
    head = svg[:head_end].replace(BG_TAG, "") + "</g></svg>"
    tail = svg[:defs_end] + '<g clip-path="url(#g)">' + svg[head_end + len(GLOW_TAG):]
    out = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    if has_bg:
        out.alpha_composite(_radial(px, vb, 256, 194.56, 399.36, [(0, (0x17, 0x43, 0x5E, 255)), (1, (0x06, 0x15, 0x1F, 255))]))
    out.alpha_composite(_raster(head, px))
    glow = _radial(px, vb, 214, 292, 90, [(0, (255, 231, 176, 255)), (0.35, (255, 181, 71, 140)), (1, (255, 181, 71, 0))])
    # glow is clipped to the orb circle (r=178)
    clip = Image.new("L", (px * 4, px * 4), 0)
    k = px * 4 / vb[2]
    ImageDraw.Draw(clip).ellipse([(256 - 178 - vb[0]) * k, (256 - 178 - vb[1]) * k, (256 + 178 - vb[0]) * k, (256 + 178 - vb[1]) * k], fill=255)
    glow.putalpha(Image.fromarray(__import__("numpy").minimum(__import__("numpy").array(clip.resize((px, px), Image.Resampling.LANCZOS)), __import__("numpy").array(glow.getchannel("A")))))
    out.alpha_composite(glow)
    out.alpha_composite(_raster(tail, px))
    return out


def thick(svg):  # smallest sizes only: thicker network lines, same shape
    return svg.replace('stroke="#FFB547" stroke-width="8"', 'stroke="#FFB547" stroke-width="12"')


def foreground_svg(svg):
    # drop the full-bleed background rect; enlarge the viewBox so the orb (r=178) spans 62/108 of the canvas
    svg = svg.replace('<rect width="512" height="512" fill="url(#bg)"/>', "")
    return svg.replace('viewBox="0 0 512 512" width="512" height="512"', 'viewBox="-54 -54 620 620" width="620" height="620"')


def save(im, path, mode=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if mode:
        im = im.convert(mode)
    im.save(path, format="PNG", optimize=True)
    print("wrote", os.path.relpath(path, ROOT))


dens = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
for d, k in dens.items():
    s = thick(src) if d in ("mdpi", "hdpi") else src
    save(render(s, int(48 * k)), os.path.join(RES, f"mipmap-{d}", "ic_launcher.png"))
    save(render(foreground_svg(s), int(108 * k)), os.path.join(RES, f"mipmap-{d}", "ic_launcher_foreground.png"))

os.makedirs(os.path.join(RES, "mipmap-anydpi-v26"), exist_ok=True)
with open(os.path.join(RES, "mipmap-anydpi-v26", "ic_launcher.xml"), "w", encoding="utf-8") as f:
    f.write('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@drawable/ic_launcher_background"/>\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
with open(os.path.join(RES, "drawable", "ic_launcher_background.xml"), "w", encoding="utf-8") as f:
    f.write('<?xml version="1.0" encoding="utf-8"?>\n<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">\n'
            '    <gradient android:type="radial" android:centerX="0.5" android:centerY="0.38" android:gradientRadius="78%p"\n'
            '        android:startColor="#17435E" android:endColor="#06151F"/>\n</shape>\n')

icon = render(src, 512)
for p in (os.path.join(ROOT, "store", "icon-512.png"), os.path.join(ROOT, "docs", "store", "icon-512.png")):
    save(icon, p, "RGB")

# UI emblem: rounded square, transparent corners
em = render(src, 512)
mask = Image.new("L", (2048, 2048), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, 2047, 2047], radius=448, fill=255)
em.putalpha(mask.resize((512, 512), Image.Resampling.LANCZOS))
save(em.resize((256, 256), Image.Resampling.LANCZOS), os.path.join(ROOT, "assets", "icons", "logo.png"))

# privacy page favicon
buf = io.BytesIO()
em.resize((64, 64), Image.Resampling.LANCZOS).save(buf, format="PNG", optimize=True)
uri = "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()
p = os.path.join(ROOT, "site", "privacy.html")
h = open(p, encoding="utf-8").read()
h = re.sub(r'<link rel="icon"[^>]*>\n?', "", h)
h = h.replace("<title>", f'<link rel="icon" type="image/png" href="{uri}">\n<title>', 1)
with open(p, "w", encoding="utf-8", newline="") as f:
    f.write(h)
print("updated", p)
