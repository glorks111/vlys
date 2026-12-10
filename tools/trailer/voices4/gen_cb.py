# SON TESLİMAT v3 seslendirmesi — Chatterbox Multilingual (MIT) ile Türkçe, duygulu.
# Referans sesler: Google FLEURS tr_tr (CC-BY 4.0) konuşmacılarından; Ela için perde/formant kaydırılmış.
# Her parça için birkaç deneme üretilir, Whisper ile metne en yakın olanı seçilir.
# Kullanım: python gen_cb.py <refs_dir> <whisper_dir> [id1,id2]
import sys, os, re, json, numpy as np, soundfile as sf, torch, torchaudio as ta, unicodedata
from scipy.signal import butter, sosfilt, resample_poly
from chatterbox.mtl_tts import ChatterboxMultilingualTTS
import sherpa_onnx
HERE = os.path.dirname(os.path.abspath(__file__))
REFS, WD = sys.argv[1], sys.argv[2]
ONLY = set(sys.argv[3].split(',')) if len(sys.argv) > 3 else None
src = open(os.path.join(HERE, '..', 'voices3', 'gen.py'), encoding='utf-8').read()
ns = {}; exec(src[src.index('LINES = {'):src.index('def lp_noise')], ns)
LINES, PHONE, RADIO, MASK = ns['LINES'], ns['PHONE'], ns['RADIO'], ns['MASK']
# duygu -> (exaggeration, cfg_weight, temperature, seviye)
MOOD = {'sleepy': (.45, .5, .7, .9), 'playful': (.75, .35, .8, 1), 'warm': (.55, .45, .75, 1), 'sigh': (.55, .45, .75, .95),
        'whisper': (.35, .5, .7, .6), 'panic': (1.1, .25, .85, 1.3), 'gruff': (.6, .4, .75, 1.05), 'scared': (.9, .3, .8, .9),
        'heavy': (.55, .45, .75, 1), 'nervous': (.85, .3, .85, 1), 'calm': (.4, .5, .7, .95), 'radio': (.5, .5, .7, 1),
        'dry': (.45, .5, .7, 1), 'laugh': (1.2, .25, .9, 1.1), 'sad': (.7, .4, .75, .9), 'firm': (.6, .45, .75, 1.1),
        'wonder': (.6, .4, .75, .85), 'excited': (1.0, .3, .85, 1.2), 'cool': (.4, .5, .7, 1), 'shout': (1.2, .25, .85, 1.4),
        'cocky': (.75, .35, .8, 1.1), 'stunned': (.8, .35, .8, .95), 'hopeful': (.6, .4, .75, 1), 'terror': (1.0, .3, .85, 1.1),
        'weak': (.6, .45, .7, .75), 'laughcry': (.9, .3, .85, .95), 'tearful': (.8, .35, .8, .95), 'confident': (.55, .45, .75, 1.05)}
model = ChatterboxMultilingualTTS.from_pretrained(device='cpu'); SR = model.sr
asr = sherpa_onnx.OfflineRecognizer.from_whisper(encoder=f'{WD}/small-encoder.int8.onnx', decoder=f'{WD}/small-decoder.int8.onnx',
                                                 tokens=f'{WD}/small-tokens.txt', language='tr', task='transcribe', num_threads=4)
NUM = {'20': 'yirmi', '8': 'sekiz', '6': 'altı', '3': 'üç', '40': 'kırk', '1': 'bir', '5': 'beş'}
def norm(s):
    s = re.sub(r'\d+', lambda m: ' ' + NUM.get(m.group(0), m.group(0)) + ' ', s)
    s = s.replace('İ', 'i').replace('I', 'ı').lower()
    return re.sub(r'[^a-zçğıöşü ]', '', s).split()
def cer(a, b):
    a, b = ' '.join(norm(a)), ' '.join(norm(b))
    d = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        p, d[0] = d[0], i
        for j, cb in enumerate(b, 1): p, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, p + (ca != cb))
    return d[len(b)] / max(1, len(b))
def hear(y):
    s = asr.create_stream(); s.accept_waveform(16000, resample_poly(y, 2, 3).astype(np.float32)); asr.decode_stream(s); return s.result.text
def trim(y):
    a = np.abs(y); th = a.max() * .02; nz = np.where(a > th)[0]
    return y[max(0, nz[0] - int(.05 * SR)): nz[-1] + int(.15 * SR)] if len(nz) else y
def bandpass(y, lo, hi, fs): return sosfilt(butter(4, [lo, hi], btype='band', fs=fs, output='sos'), y)
envf = os.path.join(HERE, 'env.json'); env_all = json.load(open(envf)) if os.path.exists(envf) else {}
log = open(os.path.join(HERE, 'qa.txt'), 'a', encoding='utf-8')
for lid, (who, mood, text) in LINES.items():
    if ONLY and lid not in ONLY: continue
    ex, cfg, temp, lvl = MOOD[mood]
    ref = os.path.join(REFS, who + '.wav')
    model.prepare_conditionals(ref, exaggeration=ex)
    # cümle/duraklama parçaları
    pieces = [p.strip() for p in re.split(r'(?<=[.?!…])\s+|\.\.\.', text) if p.strip(' .…')]
    merged = []
    for p in pieces:
        if merged and len(norm(merged[-1])) == 1 and len(merged[-1]) <= 4: merged[-1] = merged[-1].rstrip('.') + '... ' + p
        else: merged.append(p)
    pieces = merged
    out = []
    for i, p in enumerate(pieces):
        t = p if p[-1] in '.?!' else p + '.'
        best = None
        for k in range(4 if len(t) > 3 else 2):
            torch.manual_seed(1000 * k + sum(map(ord, lid)) + i)
            try: y = model.generate(t, language_id='tr', exaggeration=ex, cfg_weight=cfg, temperature=temp).squeeze(0).numpy()
            except Exception as err: print('hata', lid, t, err, flush=True); continue
            y = trim(y); h = hear(y) if len(norm(t)) > 1 else t
            sc = cer(t, h) + max(0, len(y) / SR - (len(t) * .11 + 1.0)) * .1
            if best is None or sc < best[0]: best = (sc, y, h)
            if sc < .05: break
        if best is None: print('parça atlandı', lid, t, flush=True); continue
        print(f'{lid} [{i}] {best[0]:.2f} | {t} -> {best[2]}', file=log, flush=True)
        out.append(best[1])
        if i < len(pieces) - 1:
            gap = .32 if '...' in text or '…' in text else .18
            if mood in ('sad', 'weak', 'tearful', 'sleepy'): gap *= 1.4
            out.append(np.zeros(int(gap * SR)))
    y = np.concatenate([np.zeros(int(.04 * SR))] + out + [np.zeros(int(.1 * SR))])
    y = resample_poly(y, 2, 1); fs = 48000
    if lid in PHONE: y = bandpass(y, 320, 3400, fs); y = np.tanh(y * 2.2) / 2.2
    if lid in RADIO:
        y = bandpass(y, 380, 3000, fs); y = np.tanh(y * 3.5) / 3.0
        y = y + np.random.default_rng(5).standard_normal(len(y)) * .004
    if lid in MASK:
        y = sosfilt(butter(2, 1800, btype='low', fs=fs, output='sos'), y) * 1.4
        y = y + .25 * np.concatenate([np.zeros(int(.012 * fs)), y[:-int(.012 * fs)]])
    rms = np.sqrt(np.mean(y[np.abs(y) > 1e-4] ** 2) + 1e-12); y = y / rms * .1 * lvl
    pk = np.abs(y).max()
    if pk > .95: y = np.tanh(y / pk * 1.2) * .95
    sf.write(os.path.join(HERE, f'{lid}.wav'), y.astype(np.float32), fs)
    hop = fs // 30
    e = np.array([np.sqrt(np.mean(y[i:i + hop] ** 2)) for i in range(0, len(y), hop)])
    e = np.clip(e / (np.percentile(e, 95) + 1e-9), 0, 1)
    env_all[lid] = {'d': round(len(y) / fs, 3), 'e': [round(float(v), 2) for v in e]}
    json.dump(env_all, open(envf, 'w'))
    print(lid, who, mood, round(len(y) / fs, 2), flush=True)
