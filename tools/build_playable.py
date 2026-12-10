#!/usr/bin/env python3
"""Oynanabilir reklamı paketler: marketing/playable/index.html + Anton yazı tipi (base64, gömülü).
Çıktı (OUT dizini, varsayılan build/web):
  playable/index.html            denemek için (GitHub Pages: /playable/)
  deadwave_playable_google.zip   Google Ads (App kampanyası, HTML5): ExitApi betiği eklenir
  deadwave_playable_mraid.html   Unity / AppLovin / ironSource / Mintegral (MRAID, tek dosya)
Sınırlar: Google Ads HTML5 zip <= 5 MB; diğer ağlar tek HTML <= 5 MB."""
import base64, os, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'build', 'web')
src = open(os.path.join(ROOT, 'marketing', 'playable', 'index.html'), encoding='utf-8').read()
font = base64.b64encode(open(os.path.join(ROOT, 'assets', 'fonts', 'Anton-Regular.ttf'), 'rb').read()).decode()
src = src.replace('/*FONT*/', "@font-face{font-family:'Anton';src:url(data:font/ttf;base64,%s) format('truetype');}" % font)

os.makedirs(os.path.join(OUT, 'playable'), exist_ok=True)
plain = src.replace('<!--EXITAPI-->', '')
open(os.path.join(OUT, 'playable', 'index.html'), 'w', encoding='utf-8').write(plain)

google = src.replace('<!--EXITAPI-->', '<script type="text/javascript" src="https://tpc.googlesyndication.com/pagead/gadgets/html5/api/exitapi.js"></script>')
zp = os.path.join(OUT, 'deadwave_playable_google.zip')
with zipfile.ZipFile(zp, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('index.html', google)

mraid = src.replace('<!--EXITAPI-->', '<script src="mraid.js"></script>')
open(os.path.join(OUT, 'deadwave_playable_mraid.html'), 'w', encoding='utf-8').write(mraid)

for p in [os.path.join(OUT, 'playable', 'index.html'), zp, os.path.join(OUT, 'deadwave_playable_mraid.html')]:
    kb = os.path.getsize(p) / 1024
    print('%s: %.0f KB' % (p, kb))
    assert kb < 5 * 1024, 'playable 5 MB sınırını aşıyor'
