"""Outline and glow from the mask passes (lib8.mask_pass). System Python with Pillow."""
import os
from PIL import Image, ImageFilter, ImageChops

def _load(p): return Image.open(p).convert("RGBA")

def outline(base, mask_path, px=4):
    """A Highlight-style outline: the flat-colour silhouette grown by px, drawn only outside the silhouette."""
    m = _load(mask_path)
    a = m.split()[3].point(lambda v: 255 if v > 100 else 0)
    k = 2 * px + 1
    grown_a = a.filter(ImageFilter.MaxFilter(k))
    rgb = Image.merge("RGB", [c.filter(ImageFilter.MaxFilter(k)) for c in Image.composite(m, Image.new("RGBA", m.size, (0, 0, 0, 0)), a).split()[:3]])
    ring = ImageChops.subtract(grown_a, a)
    lay = rgb.convert("RGBA"); lay.putalpha(ring)
    out = base.convert("RGBA"); out.alpha_composite(lay)
    return out

def glow(base, mask_path, radius=12, strength=0.42):
    """Neon bloom: the flat-colour mask blurred and screened over the render."""
    m = _load(mask_path)
    black = Image.new("RGB", m.size, (0, 0, 0))
    src = Image.composite(m.convert("RGB"), black, m.split()[3])
    bl = src.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: int(min(255, v * 1.6 * strength)))
    return ImageChops.screen(base.convert("RGB"), bl).convert("RGBA")

def finish(folder, name):
    p = os.path.join(folder, name + ".png")
    im = _load(p)
    mg, mo = os.path.join(folder, name + "_mg.png"), os.path.join(folder, name + "_mo.png")
    if os.path.exists(mg): im = glow(im, mg)
    if os.path.exists(mo): im = outline(im, mo)
    return im.convert("RGB")
