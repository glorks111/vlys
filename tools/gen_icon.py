import sys, math, random
from PIL import Image, ImageDraw, ImageFilter
out = sys.argv[1]
S = 2048  # süper örnekleme
OUT = "#1c1418"
def bg(size):
    im = Image.new("RGBA", (size, size))
    d = ImageDraw.Draw(im)
    c = size / 2
    for r in range(int(size * 0.75), 0, -4):
        t = r / (size * 0.75)
        col = (int(150 * (1 - t) + 30 * t), int(28 * (1 - t) + 8 * t), int(24 * (1 - t) + 12 * t), 255)
        d.ellipse([c - r, c * 0.9 - r, c + r, c * 0.9 + r], fill=col)
    # kan ayı
    return im
def head(size, scale=1.0):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = size / 1024 * scale
    cx, cy = size / 2, size / 2 + 40 * k
    def P(x, y): return (cx + x * k, cy + y * k)
    def ell(x0, y0, x1, y1, **kw): d.ellipse([P(x0, y0), P(x1, y1)], **kw)
    ow = int(22 * k)
    # gölge
    ell(-300, 330, 300, 420, fill=(0, 0, 0, 90))
    # boyun / omuzlar (yırtık gömlek)
    d.polygon([P(-330, 470), P(-250, 250), P(250, 250), P(330, 470)], fill="#3d4a66", outline=OUT, width=ow)
    d.polygon([P(-90, 250), P(0, 380), P(90, 250)], fill="#7d9470", outline=OUT, width=ow)
    # kafa (hafif yamuk)
    head_pts = [P(-250, -120), P(-215, -300), P(-80, -380), P(90, -385), P(230, -300), P(265, -110),
                P(240, 120), P(150, 260), P(0, 300), P(-150, 255), P(-235, 120)]
    d.polygon(head_pts, fill="#8fae7a", outline=OUT, width=ow)
    # yan gölge (hacim)
    d.polygon([P(120, -360), P(230, -300), P(265, -110), P(240, 120), P(150, 260), P(60, 290), P(150, 120), P(190, -100)],
              fill="#6f8c5e")
    d.line(head_pts + [head_pts[0]], fill=OUT, width=ow, joint="curve")
    # alın ışığı (ayrı katmanda karıştır)
    hl = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(hl).ellipse([P(-175, -335), P(-45, -265)], fill=(255, 255, 255, 70))
    hl = hl.filter(ImageFilter.GaussianBlur(10 * k))
    im = Image.alpha_composite(im, hl)
    d = ImageDraw.Draw(im)
    # açık kafatası yarası / beyin
    d.polygon([P(-40, -385), P(60, -395), P(140, -340), P(80, -300), P(0, -320), P(-60, -300)], fill="#c25d7a", outline=OUT, width=int(14 * k))
    d.arc([P(-20, -380), P(60, -320)], 200, 340, fill="#8a3550", width=int(10 * k))
    # kaşlar (öfkeli)
    d.line([P(-200, -150), P(-60, -100)], fill=OUT, width=int(30 * k))
    d.line([P(200, -150), P(60, -100)], fill=OUT, width=int(30 * k))
    # göz çukurları
    ell(-195, -110, -55, 10, fill="#3c4a33")
    ell(55, -110, 195, 10, fill="#3c4a33")
    # parlayan gözler
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for (x, y) in [(-125, -50), (125, -50)]:
        gd.ellipse([P(x - 90, y - 90), P(x + 90, y + 90)], fill=(255, 230, 80, 150))
    glow = glow.filter(ImageFilter.GaussianBlur(40 * k))
    im = Image.alpha_composite(im, glow)
    d = ImageDraw.Draw(im)
    for (x, y) in [(-125, -50), (125, -50)]:
        ell(x - 48, y - 48, x + 48, y + 48, fill="#ffe45c", outline=OUT, width=int(12 * k))
        ell(x - 14, y - 22, x + 14, y + 22, fill="#c0392b")
    # burun
    d.polygon([P(-25, 40), P(0, 0), P(25, 40)], fill="#4a5c3e")
    # ağız (dişli, sırıtan)
    mouth = [P(-160, 110), P(-60, 150), P(60, 150), P(160, 110), P(110, 200), P(0, 225), P(-110, 200)]
    d.polygon(mouth, fill="#3a1418", outline=OUT, width=int(14 * k))
    for i in range(6):
        x = -125 + i * 50
        d.polygon([P(x, 128 + abs(x) * -0.15), P(x + 34, 128 + abs(x) * -0.15), P(x + 17, 175)], fill="#e8e0c8", outline=OUT, width=int(6 * k))
    # dikiş izi (yanak)
    d.line([P(150, 20), P(205, 150)], fill=OUT, width=int(12 * k))
    for t in range(4):
        x = 160 + t * 14; y = 40 + t * 33
        d.line([P(x - 22, y + 6), P(x + 22, y - 6)], fill=OUT, width=int(10 * k))
    # kan damlaları
    for (x, y, l) in [(-130, 200, 110), (40, 222, 160), (105, 200, 80)]:
        d.polygon([P(x - 16, y), P(x + 16, y), P(x + 9, y + l - 10), P(x - 9, y + l - 10)], fill="#8a1f22")
        ell(x - 20, y + l - 30, x + 20, y + l + 18, fill="#8a1f22")
        ell(x - 8, y + l - 18, x + 2, y + l - 4, fill=(255, 140, 140, 255))
    return im
full = Image.alpha_composite(bg(S), head(S))
# kenarlarda koyu çerçeve
v = Image.new("RGBA", (S, S), (0, 0, 0, 0)); vd = ImageDraw.Draw(v)
for i in range(60):
    a = int(3 * i)
    vd.rectangle([i * 6, i * 6, S - i * 6, S - i * 6], outline=(0, 0, 0, max(0, 180 - a)), width=6)
full = Image.alpha_composite(full, v)
full.resize((1024, 1024), Image.LANCZOS).save(f"{out}/icon.png")
full.resize((192, 192), Image.LANCZOS).save(f"{out}/assets/icons/icon_192.png")
# Adaptive: ön plan güvenli alanda (ortadaki ~%66) kafa, arka plan ayrı
fg = head(S, 0.62)
fg.resize((432, 432), Image.LANCZOS).save(f"{out}/assets/icons/icon_fg_432.png")
bg(S).resize((432, 432), Image.LANCZOS).save(f"{out}/assets/icons/icon_bg_432.png")
# Android 13+ temalı simge: ön planın tek renkli (beyaz) silüeti
mono = Image.open(f"{out}/assets/icons/icon_fg_432.png").convert("RGBA")
a = mono.getchannel("A")
white = Image.new("RGBA", mono.size, (255, 255, 255, 0))
white.putalpha(a)
white.save(f"{out}/assets/icons/icon_mono_432.png")
