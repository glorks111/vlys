"""Deadwave simge + açılış ekranı üretici (ana menüyle aynı dil: kan ayı, siyah silüet, kızıl kenar ışığı).
Kullanım: python3 tools/gen_icon.py <proje_kökü>
Üretir: icon.png, assets/icons/*.png, assets/splash.png
"""
import sys, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

root = sys.argv[1]
BG = (18, 13, 15)          # project.godot boot_splash/bg_color ile aynı
RIM = (255, 92, 60)
FONT_LOGO = f"{root}/assets/fonts/Anton-Regular.ttf"
FONT_SUB = f"{root}/assets/fonts/Oswald-SemiBold.ttf"


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def radial(w, h, cx, cy, r, inner, outer, step=3):
    im = Image.new("RGBA", (w, h), outer + (255,))
    d = ImageDraw.Draw(im)
    for rr in range(int(r), 0, -step):
        t = rr / r
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=lerp(inner, outer, t ** 0.8) + (255,))
    return im


def moon(size, seed=3):
    """Kan ayı: koyu kenarlı kızıl disk + krater lekeleri + üstte bulut şeritleri."""
    s = size
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for rr in range(s // 2, 0, -2):
        t = rr / (s / 2)
        d.ellipse([s / 2 - rr, s / 2 - rr, s / 2 + rr, s / 2 + rr], fill=lerp((214, 84, 62), (150, 38, 32), t ** 2.2) + (255,))
    rnd = random.Random(seed)
    cr = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cr)
    for _ in range(14):
        a = rnd.random() * math.tau
        dist = rnd.random() * 0.38 * s
        rad = (0.015 + rnd.random() * 0.05) * s
        x, y = s / 2 + math.cos(a) * dist, s / 2 + math.sin(a) * dist
        cd.ellipse([x - rad, y - rad, x + rad, y + rad], fill=(120, 26, 24, 60))
    cr = cr.filter(ImageFilter.GaussianBlur(s * 0.012))
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, s - 1, s - 1], fill=255)
    cr.putalpha(ImageChops.multiply(cr.getchannel("A"), mask))
    im = Image.alpha_composite(im, cr)
    # bulut şeritleri
    cl = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    cdd = ImageDraw.Draw(cl)
    for (y, h, x0, x1) in [(0.58, 0.018, 0.0, 0.7), (0.66, 0.028, 0.3, 1.05), (0.73, 0.014, 0.05, 0.55)]:
        cdd.ellipse([x0 * s, y * s, x1 * s, (y + h) * s], fill=(50, 12, 16, 120))
    cl = cl.filter(ImageFilter.GaussianBlur(s * 0.012))
    return Image.alpha_composite(im, cl)


def glow_disc(w, h, cx, cy, r, col, alpha):
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse([cx - r, cy - r, cx + r, cy + r], fill=col + (alpha,))
    return g.filter(ImageFilter.GaussianBlur(r * 0.45))


def rim_light(mask, dx, dy, col, blur):
    """Siluetin ışığa bakan kenarına ince kızıl çizgi."""
    shifted = ImageChops.offset(mask, int(dx), int(dy))
    edge = ImageChops.subtract(mask, shifted)
    edge = edge.filter(ImageFilter.GaussianBlur(blur))
    layer = Image.new("RGBA", mask.size, col + (0,))
    layer.putalpha(edge)
    return layer


def zombie_mask(size, scale=1.0, oy=0.0, ox=0.0):
    """Baş-omuz zombi silüeti + yukarı uzanan pençeli el (1024 birimlik koordinat)."""
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    k = size / 1024 * scale
    cx, cy = size / 2 + ox * size, size / 2 + oy * size

    def P(x, y):
        return (cx + x * k, cy + y * k)

    tilt = math.radians(-11)

    def H(x, y):  # baş noktaları boyun etrafında eğik
        y2 = y - 150
        return P(x * math.cos(tilt) - y2 * math.sin(tilt), x * math.sin(tilt) + y2 * math.cos(tilt) + 150)

    # omuzlar / gövde (yırtık yaka, düşük omuz)
    d.polygon([P(-470, 560), P(-420, 330), P(-300, 240), P(-150, 205), P(-95, 150), P(95, 150), P(160, 210),
               P(310, 255), P(420, 350), P(460, 560)], fill=255)
    # baş: yana eğik, düzensiz kafatası, sarkık çene
    d.polygon([H(-150, 40), H(-185, -90), H(-170, -210), H(-110, -290), H(-20, -325), H(80, -315), H(160, -260),
               H(195, -160), H(190, -40), H(175, 30), H(205, 60), H(170, 90), H(110, 160), H(60, 225), H(-20, 245),
               H(-90, 200), H(-130, 110), H(-175, 70), H(-160, 50)],
              fill=255)
    # seyrek, dağınık saç tutamları
    rnd = random.Random(4)
    for i in range(13):
        t = i / 12
        a = math.pi + t * math.pi
        bx, by = math.cos(a) * 170, -120 + math.sin(a) * 195
        l = rnd.uniform(18, 48)
        aa = a + rnd.uniform(-0.5, 0.5)
        d.polygon([H(bx - 12, by), H(bx + 12, by), H(bx + math.cos(aa) * l, by + math.sin(aa) * l)], fill=255)
    # kol + pençe (sol, aya doğru)
    d.polygon([P(-400, 560), P(-420, 300), P(-450, 80), P(-405, 70), P(-350, 290), P(-290, 560)], fill=255)
    d.ellipse([P(-495, -20), P(-375, 100)], fill=255)  # avuç
    for (ax, ay, ang, ln) in [(-485, 20, -2.25, 130), (-460, -5, -1.9, 165), (-430, -12, -1.6, 175),
                              (-400, 0, -1.3, 150), (-385, 60, -0.7, 105)]:
        tx, ty = ax + math.cos(ang) * ln, ay + math.sin(ang) * ln
        nx, ny = -math.sin(ang) * 17, math.cos(ang) * 17
        mx, my = ax + math.cos(ang) * ln * 0.55 + nx * 0.6, ay + math.sin(ang) * ln * 0.55 + ny * 0.6  # bükük boğum
        d.polygon([P(ax + nx, ay + ny), P(mx + nx, my + ny), P(tx, ty), P(mx - nx, my - ny), P(ax - nx, ay - ny)], fill=255)
    return m


def eyes(size, scale=1.0, oy=0.0, ox=0.0):
    k = size / 1024 * scale
    cx, cy = size / 2 + ox * size, size / 2 + oy * size
    g = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    pts = [(-62, -110), (82, -95)]
    # aralık ağız: sönük kızıl, dişli
    tilt = math.radians(-11)
    def H(x, y):
        y2 = y - 150
        return (cx + (x * math.cos(tilt) - y2 * math.sin(tilt)) * k, cy + (x * math.sin(tilt) + y2 * math.cos(tilt) + 150) * k)
    md = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mdd = ImageDraw.Draw(md)
    mdd.polygon([H(-70, 70), H(-20, 60), H(40, 66), H(85, 80), H(60, 140), H(0, 160), H(-50, 130)], fill=(120, 18, 16, 255))
    for i in range(5):
        x = -60 + i * 30
        mdd.polygon([H(x, 64), H(x + 20, 66), H(x + 10, 92)], fill=(10, 6, 8, 255))
        mdd.polygon([H(x + 5, 150 - abs(x) * 0.3), H(x + 22, 150 - abs(x) * 0.3), H(x + 13, 122)], fill=(10, 6, 8, 255))
    for (x, y) in pts:
        r = 60 * k
        gd.ellipse([cx + x * k - r, cy + y * k - r, cx + x * k + r, cy + y * k + r], fill=(255, 40, 20, 150))
    g = g.filter(ImageFilter.GaussianBlur(26 * k))
    d = ImageDraw.Draw(g)
    for (x, y) in pts:
        d.ellipse([cx + (x - 26) * k, cy + (y - 12) * k, cx + (x + 26) * k, cy + (y + 12) * k], fill=(255, 120, 70, 255))
        d.ellipse([cx + (x - 10) * k, cy + (y - 5) * k, cx + (x + 10) * k, cy + (y + 5) * k], fill=(255, 235, 200, 255))
    return Image.alpha_composite(md, g)


def silhouette(size, scale, oy, ox=0.0, light=(-0.6, -0.8)):
    m = zombie_mask(size, scale, oy, ox)
    body = Image.new("RGBA", (size, size), (8, 5, 7, 0))
    body.putalpha(m)
    w = size / 1024 * scale
    out = Image.alpha_composite(Image.new("RGBA", (size, size), (0, 0, 0, 0)),
                                rim_light(m, -light[0] * 10 * w, -light[1] * 10 * w, RIM, 3 * w))
    out = Image.alpha_composite(out, body)
    out = Image.alpha_composite(out, rim_light(m, -light[0] * 4 * w, -light[1] * 4 * w, (255, 150, 110), 1.2 * w))
    return Image.alpha_composite(out, eyes(size, scale, oy, ox))


def embers(im, n, seed, area):
    rnd = random.Random(seed)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    x0, y0, x1, y1 = area
    for _ in range(n):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        r = rnd.uniform(1.5, 4.5) * im.size[0] / 1024
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, rnd.randint(110, 180), 70, rnd.randint(120, 230)))
    glow = lay.filter(ImageFilter.GaussianBlur(im.size[0] / 300))
    return Image.alpha_composite(Image.alpha_composite(im, glow), lay)


def icon_bg(S):
    im = radial(S, S, S * 0.5, S * 0.38, S * 0.9, (120, 26, 22), BG)
    im = Image.alpha_composite(im, glow_disc(S, S, S * 0.58, S * 0.34, S * 0.36, (255, 70, 40), 110))
    ms = int(S * 0.56)
    im.alpha_composite(moon(ms), (int(S * 0.58 - ms / 2), int(S * 0.34 - ms / 2)))
    # alt sis
    fog = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fog)
    for i in range(80):
        y = S * (0.62 + i * 0.005)
        fd.rectangle([0, y, S, y + S * 0.006], fill=(30, 8, 10, min(255, int(i * 3.2))))
    return Image.alpha_composite(im, fog)


def vignette(im, strength=200):
    S = im.size[0]
    v = Image.new("L", im.size, 0)
    vd = ImageDraw.Draw(v)
    for i in range(100):
        a = int(strength * (1 - i / 100) ** 2)
        inset = i * S / 300
        vd.rectangle([inset, inset, im.size[0] - inset, im.size[1] - inset], outline=a, width=int(S / 300) + 1)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    lay.putalpha(v.filter(ImageFilter.GaussianBlur(S / 60)))
    return Image.alpha_composite(im, lay)


# ---------------- simge ----------------
S = 2048
full = icon_bg(S)
full = Image.alpha_composite(full, silhouette(S, 0.82, 0.13, 0.05))
full = embers(full, 40, 7, (0, S * 0.1, S, S * 0.9))
full = vignette(full)
full.convert("RGB").resize((1024, 1024), Image.LANCZOS).save(f"{root}/icon.png")
full.convert("RGB").resize((192, 192), Image.LANCZOS).save(f"{root}/assets/icons/icon_192.png")
# Adaptive: arka plan (ay) + ön plan (silüet, güvenli alan ~%66)
icon_bg(S).convert("RGB").resize((432, 432), Image.LANCZOS).save(f"{root}/assets/icons/icon_bg_432.png")
fg = silhouette(S, 0.58, 0.07, 0.04)
fg.resize((432, 432), Image.LANCZOS).save(f"{root}/assets/icons/icon_fg_432.png")
white = Image.new("RGBA", (432, 432), (255, 255, 255, 0))
white.putalpha(zombie_mask(S, 0.58, 0.07, 0.04).resize((432, 432), Image.LANCZOS))
white.save(f"{root}/assets/icons/icon_mono_432.png")


# ---------------- açılış ekranı ----------------
def spaced(draw, text, font, cx, y, spacing, fill):
    widths = [draw.textlength(ch, font=font) for ch in text]
    total = sum(widths) + spacing * (len(text) - 1)
    x = cx - total / 2
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=font, fill=fill)
        x += w + spacing
    return total


W, H = 2400, 1500   # yatayda da dikeyde de ortada küçültülerek gösterilir
sp = radial(W, H, W * 0.5, H * 0.42, W * 0.62, (96, 20, 20), BG)
sp = Image.alpha_composite(sp, glow_disc(W, H, W * 0.5, H * 0.36, H * 0.34, (255, 70, 40), 90))
ms = int(H * 0.5)
sp.alpha_composite(moon(ms, 5), (int(W * 0.5 - ms / 2), int(H * 0.36 - ms / 2)))
# şehir silüeti
city = Image.new("L", (W, H), 0)
cd = ImageDraw.Draw(city)
rnd = random.Random(11)
x = -20
while x < W:
    bw = rnd.randint(70, 190)
    bh = rnd.randint(90, 330) * (0.55 if abs(x - W / 2) < 360 else 1.0)
    top = H * 0.66 - bh
    cd.rectangle([x, top, x + bw, H], fill=255)
    if rnd.random() < 0.35:   # yıkık köşe
        cd.polygon([(x + bw * 0.4, top), (x + bw, top), (x + bw, top + bh * 0.4)], fill=0)
    x += bw - rnd.randint(0, 20)
cl = Image.new("RGBA", (W, H), (34, 9, 12, 0))
cl.putalpha(city)
sp = Image.alpha_composite(sp, cl)
# yer sisi
fog = Image.new("RGBA", (W, H), (0, 0, 0, 0))
fd = ImageDraw.Draw(fog)
for i in range(120):
    y = H * 0.6 + i * 3
    fd.rectangle([0, y, W, y + 4], fill=(70, 16, 16, int(60 * math.sin(i / 120 * math.pi))))
sp = Image.alpha_composite(sp, fog.filter(ImageFilter.GaussianBlur(8)))
# zombi sürüsü (ufukta küçük silüetler)
horde = Image.new("L", (W, H), 0)
hd = ImageDraw.Draw(horde)
rnd = random.Random(21)
for row, (yb, sc, n) in enumerate([(0.70, 0.55, 26), (0.76, 0.8, 18)]):
    for i in range(n):
        hx = (i + rnd.random() * 0.6) / n * W
        if abs(hx - W / 2) < 120 * sc:
            continue
        s = sc * rnd.uniform(0.85, 1.15) * H / 1000
        by = H * yb
        lean = rnd.uniform(-12, 12) * s
        hd.polygon([(hx - 16 * s, by), (hx - 20 * s + lean, by - 75 * s), (hx + lean, by - 100 * s),
                    (hx + 20 * s + lean, by - 75 * s), (hx + 16 * s, by)], fill=255)
        hd.ellipse([hx + lean - 13 * s, by - 128 * s, hx + lean + 13 * s, by - 100 * s], fill=255)
        hd.line([(hx + lean, by - 88 * s), (hx + lean + rnd.choice([-1, 1]) * 40 * s, by - 80 * s)], fill=255, width=int(8 * s) + 1)
hl = Image.new("RGBA", (W, H), (12, 4, 6, 0))
hl.putalpha(horde)
sp = Image.alpha_composite(sp, hl)
gr = Image.new("RGBA", (W, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(gr)
for i in range(200):
    y = H * 0.76 + i * 2
    gd.rectangle([0, y, W, y + 2], fill=BG + (min(255, int(i * 2.2)),))
sp = Image.alpha_composite(sp, gr)

# logo: ana menüdeki gibi kızıl gradyan dolgu + koyu dış çizgi + parlama
font = ImageFont.truetype(FONT_LOGO, 400)
tmp = ImageDraw.Draw(sp)
text = "DEADWAVE"
tw = tmp.textlength(text, font=font)
tx, ty = W / 2 - tw / 2, H * 0.5
asc, desc = font.getmetrics()
tmask = Image.new("L", (W, H), 0)
ImageDraw.Draw(tmask).text((tx, ty), text, font=font, fill=255)
outline = tmask.filter(ImageFilter.MaxFilter(17))
glow = Image.new("RGBA", (W, H), (255, 50, 30, 0))
glow.putalpha(outline.filter(ImageFilter.GaussianBlur(28)).point(lambda v: v * 0.6))
sp = Image.alpha_composite(sp, glow)
shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
shadow.putalpha(ImageChops.offset(outline, 0, 16).filter(ImageFilter.GaussianBlur(6)))
sp = Image.alpha_composite(sp, shadow)
ol = Image.new("RGBA", (W, H), (26, 6, 8, 0))
ol.putalpha(outline)
sp = Image.alpha_composite(sp, ol)
bbox = tmask.getbbox()
grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
gdd = ImageDraw.Draw(grad)
y0, y1 = bbox[1], bbox[3]
for y in range(y0, y1 + 1):
    t = (y - y0) / max(1, y1 - y0)
    col = lerp((255, 196, 150), (240, 70, 48), min(1, t * 1.6)) if t < 0.62 else lerp((240, 70, 48), (110, 14, 16), (t - 0.62) / 0.38)
    gdd.line([(0, y), (W, y)], fill=col + (255,))
# aşınma lekeleri
rnd = random.Random(31)
for _ in range(70):   # ince çizikler (menüdeki logo gibi hafif aşınma)
    gx, gy = rnd.uniform(bbox[0], bbox[2]), rnd.uniform(y0, y1)
    a = rnd.uniform(-0.5, 0.5)
    l = rnd.uniform(10, 40)
    gdd.line([(gx, gy), (gx + math.cos(a) * l, gy + math.sin(a) * l)], fill=(90, 14, 14, 150), width=2)
grad.putalpha(tmask)
sp = Image.alpha_composite(sp, grad)
# alt yazı
sd = ImageDraw.Draw(sp)
sfont = ImageFont.truetype(FONT_SUB, 86)
sub_y = y1 + 46
tw2 = spaced(sd, "ZOMBIE ARENA", sfont, W / 2, sub_y, 30, (236, 222, 214))
ly = sub_y + 62
for side in (-1, 1):
    xa = W / 2 + side * (tw2 / 2 + 40)
    xb = W / 2 + side * (tw / 2)
    sd.rectangle([min(xa, xb), ly - 3, max(xa, xb), ly + 3], fill=(200, 40, 34))
sp = embers(sp, 70, 9, (0, H * 0.1, W, H * 0.95))
# kenarları arka plan rengine erit (dik ekranda dikişsiz görünsün)
edge = Image.new("L", (W, H), 0)
ed = ImageDraw.Draw(edge)
for i in range(160):
    ed.rectangle([i * 2, i * 2, W - i * 2, H - i * 2], outline=int(255 * (1 - i / 160) ** 1.5), width=2)
bgl = Image.new("RGBA", (W, H), BG + (0,))
bgl.putalpha(edge.filter(ImageFilter.GaussianBlur(20)))
sp = Image.alpha_composite(sp, bgl)
sp.convert("RGB").resize((1200, 750), Image.LANCZOS).save(f"{root}/assets/splash.png")
print("ok")
