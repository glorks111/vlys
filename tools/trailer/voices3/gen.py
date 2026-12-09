# "SON TESLİMAT v3" seslendirmesi — çevrimdışı, duygulu Türkçe TTS.
# 1) Piper Türkçe sesleri (sherpa-onnx) ile her cümle parçası birkaç kez sentezlenir, tonlaması en canlı olan seçilir.
# 2) WORLD vokoderi (pyworld) ile oyunculuk: tonlama abartma, perde/formant (kadın, çocuk, yaşlı), fısıltı,
#    nefeslilik, ağlamaklı titreme, bağırma, soru yükselişi, cümle sonu düşüşü; parçalar arasına nefes/duraklama.
# 3) Çıktı: voices3/<id>.wav (48 kHz) + env.json (dudak senkronu için 30 fps genlik zarfı).
# Kullanım: python3 gen.py <piper_model_klasörü>   (vits-piper-tr_TR-{fettah,fahrettin,dfki}-medium klasörleri orada)
# Gerekenler: pip install sherpa-onnx==1.12.40 soundfile pyworld numpy scipy
import sys, os, json, re
import numpy as np, soundfile as sf, pyworld as pw, sherpa_onnx
from scipy.signal import butter, sosfilt, resample_poly

MD = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else '.')
OUT = os.path.dirname(os.path.abspath(__file__))
ONLY = set(sys.argv[2].split(',')) if len(sys.argv) > 2 else None
FS = 22050
_tts = {}

def tts(voice):
    if voice not in _tts:
        d = f'{MD}/vits-piper-tr_TR-{voice}-medium'
        cfg = sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(
            vits=sherpa_onnx.OfflineTtsVitsModelConfig(model=f'{d}/tr_TR-{voice}-medium.onnx', tokens=f'{d}/tokens.txt',
                                                      data_dir=f'{d}/espeak-ng-data', noise_scale=.8, noise_scale_w=1.0),
            num_threads=4))
        _tts[voice] = sherpa_onnx.OfflineTts(cfg)
    return _tts[voice]

# karakter tınıları: temel ses, perde çarpanı, formant çarpanı, hız, tonlama abartması, nefeslilik, titreme(jitter)
CAST = {
    'efe':      dict(v='fettah',    f0=.84, fm=1.0,  sp=1.08, ex=1.5, br=.05, ji=.0),
    'ela':      dict(v='fettah',    f0=1.62, fm=1.24, sp=.95, ex=1.7, br=.18, ji=.0),
    'hasan':    dict(v='fahrettin', f0=.8,  fm=.93,  sp=.86, ex=1.25, br=.1, ji=.012),
    'riza':     dict(v='fahrettin', f0=.93, fm=.97,  sp=.9,  ex=1.3, br=.22, ji=.03),
    'zeynep':   dict(v='fahrettin', f0=2.0, fm=1.17, sp=1.0, ex=1.45, br=.12, ji=.0),
    'can':      dict(v='dfki',      f0=1.12, fm=1.02, sp=1.22, ex=1.6, br=.04, ji=.0),
    'telsiz':   dict(v='fahrettin', f0=.95, fm=1.0,  sp=1.0, ex=1.1, br=.05, ji=.0),
    'telsiz2':  dict(v='fettah',    f0=1.18, fm=1.12, sp=.98, ex=1.2, br=.08, ji=.0),
    'avci':     dict(v='dfki',      f0=.82, fm=.96,  sp=.95, ex=1.2, br=.1, ji=.01),
    'madenci':  dict(v='fahrettin', f0=.9,  fm=.95,  sp=1.1, ex=1.4, br=.05, ji=.01),
    'boksor':   dict(v='fettah',    f0=.72, fm=.95,  sp=1.0, ex=1.4, br=.05, ji=.0),
    'kimyager': dict(v='dfki',      f0=1.0, fm=1.0,  sp=1.0, ex=1.3, br=.08, ji=.0),
}
# duygu kipleri: perde kayması, abartma ek çarpanı, hız çarpanı, nefes ek, fısıltı, ağlamaklı vibrato, enerji, eğim(dB), son kontur
MOOD = {
    'normal':  dict(),
    'sleepy':  dict(f0=.95, ex=.9, sp=.88, br=.15, en=.75, tilt=-4, end='fall'),
    'playful': dict(f0=1.06, ex=1.25, sp=1.05, en=1.0, tilt=1),
    'warm':    dict(f0=1.0, ex=1.15, sp=.95, br=.05, en=.9, tilt=-1, end='fall'),
    'sigh':    dict(f0=.94, ex=.85, sp=.9, br=.2, en=.75, tilt=-3, end='fall', pre='sigh'),
    'whisper': dict(whisper=True, sp=.85, en=.5),
    'panic':   dict(f0=1.3, ex=1.5, sp=1.18, br=.12, en=1.3, tilt=5, trem=(9, .025), end='rise'),
    'scared':  dict(f0=1.08, ex=1.1, sp=.92, br=.25, en=.7, tilt=-2, trem=(7, .035)),
    'gruff':   dict(f0=.98, ex=1.0, sp=.95, br=.05, en=1.05, tilt=1),
    'heavy':   dict(f0=.95, ex=.95, sp=.9, br=.08, en=.95, tilt=-1, end='fall'),
    'nervous': dict(f0=1.08, ex=1.35, sp=1.1, br=.06, en=1.0, tilt=2, trem=(6, .012)),
    'calm':    dict(f0=.97, ex=1.0, sp=.92, br=.08, en=.85, tilt=-2, end='fall'),
    'dry':     dict(f0=.97, ex=1.1, sp=.93, br=.06, en=.95, end='fall'),
    'sad':     dict(f0=.94, ex=1.15, sp=.86, br=.2, en=.75, tilt=-3, trem=(5.5, .02), end='fall'),
    'tearful': dict(f0=1.04, ex=1.3, sp=.88, br=.25, en=.8, tilt=-2, trem=(6, .04)),
    'firm':    dict(f0=1.0, ex=1.1, sp=.95, en=1.1, tilt=2, end='fall'),
    'excited': dict(f0=1.18, ex=1.5, sp=1.12, en=1.2, tilt=4, end='rise'),
    'shout':   dict(f0=1.32, ex=1.35, sp=1.0, en=1.35, tilt=6),
    'cool':    dict(f0=.96, ex=1.0, sp=.95, br=.05, en=.9, end='fall'),
    'cocky':   dict(f0=1.05, ex=1.35, sp=1.0, en=1.05, tilt=2, end='rise'),
    'wonder':  dict(f0=1.03, ex=1.1, sp=.85, br=.35, en=.6, tilt=-4),
    'stunned': dict(f0=1.1, ex=1.25, sp=.9, br=.15, en=.8, trem=(6, .015)),
    'hopeful': dict(f0=1.02, ex=1.2, sp=.92, br=.12, en=.85, tilt=-1),
    'terror':  dict(whisper=True, sp=.92, en=.55, trem=(7, .03)),
    'weak':    dict(f0=.92, ex=1.05, sp=.85, br=.4, en=.65, tilt=-5, trem=(5, .015), end='fall'),
    'laughcry': dict(f0=1.08, ex=1.35, sp=.9, br=.3, en=.85, tilt=-1, trem=(6.5, .05)),
    'radio':   dict(f0=1.0, ex=1.05, sp=.98, en=1.0),
    'confident': dict(f0=.98, ex=1.15, sp=.94, en=1.0, tilt=1, end='fall'),
    'laugh':   dict(f0=1.25, ex=1.8, sp=1.15, br=.35, en=.9, tilt=1),
}
# id: (karakter, duygu, metin). "..." parçalara böler (arada duraklama + nefes).
LINES = {
    'l01':  ('ela', 'sleepy', 'Abi... geliyor musun? Mumları yakmadım daha. Sensiz üflemem.'),
    'l02':  ('efe', 'playful', 'Ela, saat üç! Sen niye uyumadın kız?'),
    'l03':  ('ela', 'sleepy', 'Doğum günüm bitmesin diye.'),
    'l04':  ('efe', 'warm', 'Bitmez. Son bir teslimatım var, sonra eve. Söz.'),
    'l05a': ('ela', 'sleepy', 'Serçe parmak sözü mü?'),
    'l05b': ('efe', 'warm', 'Serçe parmak sözü.'),
    'l06':  ('efe', 'sigh', 'Tamam... sen de kendi evine teslim edersin, olur biter.'),
    'l07':  ('efe', 'whisper', 'Ela?'),
    'l08':  ('efe', 'panic', 'Hayır hayır hayır, bu gece olmaz, bu gece olmaz!'),
    'l09':  ('hasan', 'gruff', 'Isırıldın mı?'),
    'l10':  ('efe', 'scared', 'Ha... hayır.'),
    'l11':  ('hasan', 'heavy', 'İyi. Kapının önünden çekil evlat. Bu gece uzun sürecek.'),
    'l12':  ('can', 'nervous', 'Elektrik değil bu, şebeke tamamen gitti, trafo merkezleri, uydu, hepsi aynı anda, bu fiziksel olarak, yani...'),
    'l13a': ('zeynep', 'calm', 'Can. Nefes al.'),
    'l13b': ('can', 'nervous', 'Alıyorum. Hızlı alıyorum.'),
    'l14':  ('telsiz', 'radio', 'Acil durum... tüm hayatta kalanlar... şafağa kadar dayanın... dalgalar halinde geliyorlar... yirmi dalga...'),
    'l15':  ('riza', 'dry', 'Yirmi dalga. Ben bu ülkede yirmi vergi zammı atlattım, evladım.'),
    'lx1':  ('efe', 'laugh', 'Ha ha ha!'),
    'lx2':  ('zeynep', 'laugh', 'Ha ha.'),
    'l16':  ('hasan', 'calm', 'Kimin için?'),
    'l17':  ('efe', 'sad', 'Kardeşim. Sekiz yaşına girdi. Mumları bensiz üflemem dedi.'),
    'l18':  ('hasan', 'warm', 'O zaman üflesin... Seni ben götürürüm o kapıya. Şafak olunca.'),
    'l19':  ('zeynep', 'firm', 'Kahraman olmamız gerekmiyor. Sadece işimizi yapacağız.'),
    'l20':  ('riza', 'dry', 'İşte en sevdiğim plan.'),
    'l21a': ('hasan', 'firm', 'Arkamda kalın.'),
    'l21b': ('can', 'nervous', 'Önünde kalsak?'),
    'l21c': ('hasan', 'gruff', 'Arkamda, dedim.'),
    'l22a': ('efe', 'wonder', 'Bunlar... sıcak.'),
    'l22b': ('can', 'excited', 'Bu enerji. Saf enerji. Topla, topla, hepsini topla!'),
    'l23':  ('riza', 'dry', 'Kırk yıldır bunu bekliyordum.'),
    'l24':  ('avci', 'cool', 'Aşağıdakiler sizin.'),
    'l25':  ('madenci', 'shout', 'Kulaklarınızı kapatın!'),
    'l26':  ('boksor', 'cocky', 'Sırada kim var?'),
    'l27':  ('kimyager', 'cool', 'Kimya dersi başladı.'),
    'l28':  ('riza', 'calm', 'Gençler. Biraz geri çekilin.'),
    'l29a': ('can', 'stunned', 'Bu... bu yasal mı?'),
    'l29b': ('riza', 'dry', 'Kıyamet bu evladım. Her şey yasal.'),
    'l30a': ('zeynep', 'hopeful', 'Altı dakika. Altı dakika sonra güneş doğuyor.'),
    'l30b': ('efe', 'hopeful', 'Duydun mu Ela. Altı dakika.'),
    'l31':  ('can', 'terror', 'Yirmi dalga dediler... Bunu söylemediler.'),
    'l32':  ('hasan', 'firm', 'Sen pastayı koru. Gerisi bizde.'),
    'l33':  ('efe', 'shout', 'Usta!'),
    'l34':  ('hasan', 'sad', 'Oğlum da senin yaşındaydı... Bu sefer kapıya ben götüreceğim. Söz verdim.'),
    'l35a': ('hasan', 'weak', 'Ne bakıyorsun... pasta ezildi mi?'),
    'l35b': ('efe', 'laughcry', 'Ezildi usta.'),
    'l35c': ('hasan', 'weak', 'Ela affeder.'),
    'l36':  ('telsiz2', 'radio', 'Sinyali alan herkes... dalgalar durmuyor. Tekrar ediyorum, durmuyor... Hayatta kalan her grup kaç dalga dayandığını bildirsin. Yalnız değilsiniz.'),
    'l37':  ('ela', 'tearful', 'Abi? Abi beni duyuyor musun?... Sığınaktayız... iyiyim. Mumları yakmadım daha.'),
    'l38':  ('efe', 'tearful', 'Seni duyuyorum fıstık... Yakma daha. Geliyorum.'),
    'l39a': ('ela', 'hopeful', 'Serçe parmak sözü mü?'),
    'l39b': ('efe', 'warm', 'Serçe parmak sözü.'),
    'l40a': ('riza', 'dry', 'Kaçıncı dalga oluyor bu?'),
    'l40b': ('efe', 'confident', 'Önemi yok... Teslimat sürüyor.'),
    'l04s': ('efe', 'warm', 'Söz.'),
    'l37s': ('ela', 'tearful', 'Abi? Beni duyuyor musun?'),
}
# telefonda / telsizde duyulanlar
PHONE = {'l01', 'l03', 'l05a'}
RADIO = {'l14', 'l36', 'l37', 'l39a', 'l37s'}
MASK = {'l27'}

def lp_noise(n, cut, rs):  # yumuşak rastgele eğri
    k = max(1, int(FS / 200 / max(cut, .1)))
    x = rs.standard_normal(n // k + 3)
    return np.interp(np.arange(n), np.arange(len(x)) * k, x)

def expressiveness(f0):
    v = f0[f0 > 0]
    if len(v) < 10: return 0
    st = 12 * np.log2(v / np.median(v))
    return np.std(st)

def synth_piece(text, c, m, seed):
    """En canlı tonlamalı denemeyi seç."""
    t = tts(c['v'])
    best, bs = None, -1
    speed = c['sp'] * m.get('sp', 1)
    for k in range(5):
        a = t.generate(text, sid=0, speed=speed * (1 + (k - 2) * .02))
        x = np.array(a.samples, dtype=np.float64)
        f0, _ = pw.dio(x, FS, frame_period=5)
        s = expressiveness(f0)
        if s > bs: best, bs = x, s
    return best

def act(x, c, m, rs, is_q, is_last):
    """WORLD ile oyunculuk."""
    fp = 5.0
    f0, tt = pw.harvest(x, FS, frame_period=fp, f0_floor=60, f0_ceil=500)
    sp = pw.cheaptrick(x, f0, tt, FS)
    ap = pw.d4c(x, f0, tt, FS)
    n = len(f0); voiced = f0 > 0
    if voiced.sum() > 3:
        lf = np.log(np.where(voiced, f0, 1))
        mu = np.median(lf[voiced])
        ex = c['ex'] * m.get('ex', 1)
        lf2 = mu + ex * (lf - mu)
        shift = np.log(c['f0'] * m.get('f0', 1))
        # cümle konturu: hafif düşüş (declination) + soru yükselişi / vurgu
        pos = np.linspace(0, 1, n)
        cont = -0.06 * pos
        end = 'rise' if is_q else m.get('end')
        if end == 'rise' and is_last: cont += 0.22 * np.clip((pos - .72) / .28, 0, 1) ** 1.5
        if end == 'fall' and is_last: cont -= 0.12 * np.clip((pos - .7) / .3, 0, 1)
        # titreme (jitter) + ağlamaklı vibrato
        ji = c['ji']
        jit = ji * lp_noise(n, 30, rs) if ji else 0
        trem = 0
        if 'trem' in m:
            fr, dp = m['trem']; trem = dp * np.sin(2 * np.pi * fr * tt + rs.uniform(0, 6)) * (0.6 + 0.4 * np.abs(lp_noise(n, 2, rs)))
        drift = 0.025 * lp_noise(n, 1.5, rs)  # insan gibi küçük sapmalar
        f0n = np.exp(lf2 + shift + cont + jit + trem + drift)
        f0 = np.where(voiced, f0n, 0)
    # formant (ses yolu uzunluğu) kaydırma
    fm = c['fm']
    if abs(fm - 1) > .005:
        nb = sp.shape[1]; idx = np.arange(nb) / fm
        sp = np.array([np.interp(idx, np.arange(nb), row) for row in sp])
    # spektral eğim (bağırma: parlak, yumuşak: koyu)
    tilt = m.get('tilt', 0)
    if tilt:
        fr = np.linspace(0, FS / 2, sp.shape[1])
        g = 10 ** (tilt / 20 * np.clip((fr - 500) / 3000, -.2, 1))
        sp = sp * (g ** 2)[None, :]
    # nefeslilik / fısıltı
    br = min(.9, c['br'] + m.get('br', 0))
    if m.get('whisper'):
        f0 = np.zeros_like(f0); ap = np.ones_like(ap) * .999
    elif br > 0:
        fr = np.linspace(0, 1, ap.shape[1])
        ap = np.clip(ap + br * (1 - ap) * (0.3 + 0.7 * fr)[None, :], 0, .999)
    y = pw.synthesize(f0, sp, ap, FS, fp)
    if not m.get('whisper'):
        # ötümsüz bölgelerde (k, t, s, ç, ş...) orijinal sesi koru: WORLD patlamalı ünsüzleri yumuşatır
        L = min(len(y), len(x)); y = y[:L]; xo = x[:L]
        vm = np.interp(np.arange(L), tt * FS, voiced.astype(float))
        k = int(.012 * FS); vm = np.convolve(vm, np.ones(k) / k, mode='same')
        vm = np.clip((vm - .15) / .7, 0, 1)
        y = vm * y + (1 - vm) * xo * .9
    return y * m.get('en', 1)

def breath(dur, rs, strength=.5, inhale=True):
    n = int(dur * FS); w = rs.standard_normal(n)
    sos = butter(2, [700, 4200], btype='band', fs=FS, output='sos'); w = sosfilt(sos, w)
    env = np.sin(np.linspace(0, np.pi, n)) ** (1.5 if inhale else 2.5)
    return w * env * .03 * strength

def bandpass(y, lo, hi, fs):
    return sosfilt(butter(4, [lo, hi], btype='band', fs=fs, output='sos'), y)

env_all = {}
envf = os.path.join(OUT, 'env.json')
if ONLY and os.path.exists(envf): env_all = json.load(open(envf))
for lid, (who, mood, text) in LINES.items():
    if ONLY and lid not in ONLY: continue
    c, m = CAST[who], MOOD[mood]
    rs = np.random.default_rng(abs(hash(lid)) % 2**31 if False else sum(map(ord, lid)) * 7 + 3)
    parts = [p.strip() for p in re.split(r'\.\.\.|…', text) if p.strip(' .')]
    out = []
    if m.get('pre') == 'sigh': out.append(breath(.75, rs, 1.6, inhale=False))
    for i, p in enumerate(parts):
        txt = p if p[-1] in '.?!,' else p + ('.' if i < len(parts) - 1 else '.')
        x = synth_piece(txt, c, m, i)
        y = act(x, c, m, rs, txt.endswith('?'), True)
        # baştaki/sondaki sessizliği kırp
        a = np.abs(y); th = a.max() * .01; nz = np.where(a > th)[0]
        if len(nz): y = y[max(0, nz[0] - int(.07 * FS)): nz[-1] + int(.12 * FS)]
        out.append(y)
        if i < len(parts) - 1:
            gap = rs.uniform(.28, .5) * (1.3 if mood in ('sad', 'weak', 'tearful', 'sleepy') else 1)
            out.append(np.zeros(int(.05 * FS))); out.append(breath(gap, rs, .8 if not m.get('whisper') else .4))
    y = np.concatenate(out)
    y = np.concatenate([np.zeros(int(.04 * FS)), y, np.zeros(int(.12 * FS))])
    # 48 kHz
    y = resample_poly(y, 320, 147)
    fs = 48000
    if lid in PHONE:
        y = bandpass(y, 320, 3400, fs); y = np.tanh(y * 2.2) / 2.2
    if lid in RADIO:
        y = bandpass(y, 380, 3000, fs); y = np.tanh(y * 3.5) / 3.0
        y = y + np.random.default_rng(5).standard_normal(len(y)) * .004
    if lid in MASK:
        y = sosfilt(butter(2, 1800, btype='low', fs=fs, output='sos'), y) * 1.4
        y = y + .25 * np.concatenate([np.zeros(int(.012 * fs)), y[:-int(.012 * fs)]])
    # seviye: RMS hedefi (bağırma daha yüksek)
    rms = np.sqrt(np.mean(y[np.abs(y) > 1e-4] ** 2) + 1e-12)
    tgt = .1 * m.get('en', 1)
    y = y / rms * tgt
    pk = np.abs(y).max()
    if pk > .95: y = np.tanh(y / pk * 1.2) * .95
    sf.write(os.path.join(OUT, f'{lid}.wav'), y.astype(np.float32), fs)
    # dudak senkronu zarfı (30 fps, 0..1)
    hop = fs // 30
    e = np.array([np.sqrt(np.mean(y[i:i + hop] ** 2)) for i in range(0, len(y), hop)])
    e = np.clip(e / (np.percentile(e, 95) + 1e-9), 0, 1)
    env_all[lid] = {'d': round(len(y) / fs, 3), 'e': [round(float(v), 2) for v in e]}
    print(lid, who, mood, round(len(y) / fs, 2), flush=True)
json.dump(env_all, open(envf, 'w'))
