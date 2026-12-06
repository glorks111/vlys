#!/usr/bin/env python3
"""Vlys ses üreticisi: tüm efektleri ve müzikleri dosya indirmeden, sentezle üretir.

Kullanım:  python3 tools/gen_audio.py      (numpy + scipy, müzik için ffmpeg/libvorbis)
Çıktı:     assets/audio/sfx/*.wav   assets/audio/music/*.ogg
Aynı tohumla her çalıştırmada aynı dosyalar üretilir.
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import butter, lfilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
SR = 22050          # efektler
MSR = 32000         # müzik
rng = np.random.default_rng(1234)


# ---------------- yardımcılar ----------------

def t_axis(dur, sr=SR):
    return np.arange(int(dur * sr)) / sr


def noise(dur, sr=SR):
    return rng.uniform(-1.0, 1.0, int(dur * sr))


def lp(x, cutoff, sr=SR, order=2):
    b, a = butter(order, min(cutoff / (sr * 0.5), 0.99), "low")
    return lfilter(b, a, x)


def hp(x, cutoff, sr=SR, order=2):
    b, a = butter(order, min(cutoff / (sr * 0.5), 0.99), "high")
    return lfilter(b, a, x)


def bp(x, lo, hi, sr=SR, order=2):
    b, a = butter(order, [lo / (sr * 0.5), min(hi / (sr * 0.5), 0.99)], "band")
    return lfilter(b, a, x)


def sweep_lp(x, f0, f1, sr=SR, blocks=48):
    """Kesim frekansı zamanla f0 -> f1 kayan alçak geçiren (blok blok)."""
    out = np.zeros_like(x)
    n = len(x)
    zi = None
    for i in range(blocks):
        a0 = i * n // blocks
        a1 = (i + 1) * n // blocks
        f = f0 * (f1 / f0) ** (i / max(blocks - 1, 1))
        b, a = butter(2, min(f / (sr * 0.5), 0.99), "low")
        if zi is None:
            zi = np.zeros(max(len(a), len(b)) - 1)
        out[a0:a1], zi = lfilter(b, a, x[a0:a1], zi=zi)
    return out


def env_exp(dur, decay, attack=0.002, sr=SR):
    t = t_axis(dur, sr)
    e = np.exp(-t / decay)
    if attack > 0:
        e *= np.clip(t / attack, 0, 1)
    return e


def osc(freq, dur, kind="sine", sr=SR, phase=0.0):
    """freq: sabit sayı veya örnek başına frekans dizisi."""
    n = int(dur * sr)
    f = np.full(n, freq, dtype=float) if np.isscalar(freq) else np.asarray(freq)[:n]
    ph = phase + np.cumsum(f) / sr
    if kind == "sine":
        return np.sin(2 * np.pi * ph)
    if kind == "saw":
        return 2.0 * (ph % 1.0) - 1.0
    if kind == "square":
        return np.sign(np.sin(2 * np.pi * ph))
    if kind == "tri":
        return 2.0 * np.abs(2.0 * (ph % 1.0) - 1.0) - 1.0
    raise ValueError(kind)


def glide(f0, f1, dur, sr=SR, curve=1.0):
    t = np.linspace(0, 1, int(dur * sr)) ** curve
    return f0 * (f1 / f0) ** t


def drive(x, amount):
    return np.tanh(x * amount) / np.tanh(amount)


def fit(x, n):
    if len(x) >= n:
        return x[:n]
    return np.pad(x, (0, n - len(x)))


def mix(*parts):
    n = max(len(p) for p in parts)
    return sum(fit(p, n) for p in parts)


def normalize(x, peak_db=-1.0):
    m = np.max(np.abs(x)) or 1.0
    return x / m * (10 ** (peak_db / 20))


def fade(x, fin=0.002, fout=0.01, sr=SR):
    x = x.copy()
    a = int(fin * sr)
    b = int(fout * sr)
    if a > 0:
        x[:a] *= np.linspace(0, 1, a)
    if b > 0:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def save_wav(name, x, sr=SR, peak_db=-1.0):
    x = fade(normalize(x, peak_db), sr=sr)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    path = os.path.join(SFX_DIR, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(data.tobytes())
    return path


# ---------------- efektler ----------------

def thump(freq0, freq1, dur, decay):
    return osc(glide(freq0, freq1, dur), dur) * env_exp(dur, decay, 0.001)


def gun(dur, decay, hp_cut, lp_cut, body_f, body_amt, dr=3.0, tail=0.0):
    n = noise(dur)
    crack = hp(lp(n, lp_cut), hp_cut) * env_exp(dur, decay, 0.0005)
    body = thump(body_f * 2.2, body_f, dur, decay * 1.4) * body_amt
    x = drive(crack + body, dr)
    if tail > 0:
        x = mix(x, lp(noise(dur + tail), 1200) * env_exp(dur + tail, tail * 0.4, 0.01) * 0.25)
    return x


def sfx():
    os.makedirs(SFX_DIR, exist_ok=True)
    S = {}
    S["shot_pistol"] = gun(0.16, 0.035, 900, 7000, 140, 0.9)
    S["shot_smg"] = gun(0.09, 0.018, 1400, 8000, 180, 0.6, 2.5)
    S["shot_shotgun"] = gun(0.38, 0.07, 300, 4500, 85, 1.3, 4.0, tail=0.25)
    S["shot_sniper"] = gun(0.25, 0.03, 1800, 9500, 110, 1.0, 4.0, tail=0.55)
    S["shot_revolver"] = gun(0.3, 0.05, 700, 6000, 105, 1.2, 3.5, tail=0.3)
    S["shot_nail"] = mix(osc(1900, 0.04, "square") * env_exp(0.04, 0.008) * 0.5, hp(noise(0.06), 3000) * env_exp(0.06, 0.01))
    # roket: fırlatma gümbürtüsü + yükselen fısıltı
    d = 0.5
    S["shot_rocket"] = mix(thump(160, 50, 0.3, 0.08) * 1.2, sweep_lp(noise(d), 600, 4000) * env_exp(d, 0.18, 0.02) * 0.7)
    # yay: Karplus-Strong tel + vınlama
    S["shot_bow"] = mix(_pluck(196, 0.35) * 0.9, bp(noise(0.12), 800, 3000) * env_exp(0.12, 0.03) * 0.35)
    S["shot_dart"] = mix(bp(noise(0.1), 1500, 5000) * env_exp(0.1, 0.02), osc(glide(2400, 1200, 0.05), 0.05) * env_exp(0.05, 0.01) * 0.3)
    S["flame"] = lp(noise(0.28), 900) * env_exp(0.28, 0.12, 0.02) * (1 + 0.4 * np.sin(2 * np.pi * 23 * t_axis(0.28)))
    S["throw"] = bp(noise(0.2), 400, 2400) * np.sin(np.pi * np.linspace(0, 1, int(0.2 * SR))) ** 2
    S["glass"] = mix(*[osc(f, 0.5) * env_exp(0.5, dcy) * a for f, dcy, a in [(2630, 0.12, 0.5), (3710, 0.08, 0.4), (5120, 0.05, 0.3)]], hp(noise(0.08), 4000) * env_exp(0.08, 0.015) * 0.6)
    # yakın dövüş
    d = 0.2
    sw = np.sin(np.pi * np.linspace(0, 1, int(d * SR))) ** 1.5
    S["swing"] = sweep_lp(hp(noise(d), 300), 700, 3500) * sw
    S["swing_heavy"] = sweep_lp(hp(noise(0.3), 150), 400, 1800) * np.sin(np.pi * np.linspace(0, 1, int(0.3 * SR))) ** 1.5
    S["hit_flesh"] = drive(mix(lp(noise(0.12), 700) * env_exp(0.12, 0.03), thump(150, 60, 0.12, 0.04) * 0.9), 2.0)
    S["hit_metal"] = mix(*[osc(f, 0.35) * env_exp(0.35, dcy) * a for f, dcy, a in [(523, 0.12, 0.6), (1337, 0.07, 0.5), (2213, 0.05, 0.4), (3170, 0.03, 0.3)]], hp(noise(0.05), 2000) * env_exp(0.05, 0.008))
    S["crit"] = mix(osc(2600, 0.22) * env_exp(0.22, 0.06) * 0.6, osc(3900, 0.22) * env_exp(0.22, 0.04) * 0.4, hp(noise(0.03), 5000) * env_exp(0.03, 0.005))
    S["chainsaw"] = drive(osc(glide(70, 85, 0.25), 0.25, "saw") * 0.6 + lp(noise(0.25), 2000) * 0.3, 3) * env_exp(0.25, 0.15, 0.01)
    # zombiler
    for i, (f0, f1, dur) in enumerate([(130, 70, 0.55), (110, 60, 0.6), (150, 85, 0.45)]):
        g = osc(glide(f0, f1, dur) * (1 + 0.04 * np.sin(2 * np.pi * 7 * t_axis(dur))), dur, "saw")
        g = bp(g, 200 + i * 60, 1100 + i * 150) * np.sin(np.pi * np.linspace(0, 1, int(dur * SR))) ** 0.8
        splat = lp(noise(0.14), 900) * env_exp(0.14, 0.03)
        S["zombie_die_%d" % (i + 1)] = mix(drive(g, 2.0) * 0.8, splat * 0.7)
    S["splat"] = drive(mix(lp(noise(0.18), 800) * env_exp(0.18, 0.05), thump(110, 50, 0.15, 0.05) * 0.6), 1.5)
    d = 0.7
    S["scream"] = bp(osc(glide(820, 1100, d) * (1 + 0.06 * np.sin(2 * np.pi * 11 * t_axis(d))), d, "saw") + noise(d) * 0.4, 900, 3200) * np.sin(np.pi * np.linspace(0, 1, int(d * SR))) ** 0.6
    S["bark"] = mix(bp(osc(glide(480, 260, 0.13), 0.13, "saw"), 300, 2200) * env_exp(0.13, 0.05, 0.003), lp(noise(0.1), 1500) * env_exp(0.1, 0.02) * 0.5)
    d = 1.5
    roar = osc(glide(75, 52, d) * (1 + 0.05 * np.sin(2 * np.pi * 6 * t_axis(d))), d, "saw") + 0.5 * osc(glide(112, 78, d), d, "saw")
    S["boss_roar"] = drive(lp(roar + noise(d) * 0.35, 1400), 3.0) * np.sin(np.pi * np.linspace(0, 1, int(d * SR)) ** 0.5) ** 0.7
    # patlamalar ve dünya
    d = 1.2
    S["explosion"] = drive(mix(sweep_lp(noise(d), 4000, 150) * env_exp(d, 0.35, 0.002), thump(90, 35, 0.8, 0.25) * 1.4), 2.5)
    S["car_crash"] = mix(S["hit_metal"] * 0.7, sweep_lp(noise(0.8), 3000, 300) * env_exp(0.8, 0.2), S["glass"] * 0.5, thump(100, 45, 0.4, 0.12))
    # oyuncu
    S["player_hurt"] = drive(mix(osc(glide(320, 150, 0.16), 0.16, "square") * env_exp(0.16, 0.06) * 0.5, lp(noise(0.1), 1200) * env_exp(0.1, 0.03) * 0.6, thump(140, 70, 0.12, 0.05)), 2.0)
    S["dash"] = sweep_lp(bp(noise(0.18), 300, 6000), 800, 5000) * np.sin(np.pi * np.linspace(0, 1, int(0.18 * SR))) ** 1.2
    d = 0.8
    rise = osc(glide(180, 900, d, curve=1.6), d, "saw")
    S["ulti"] = mix(lp(rise, 2500) * np.linspace(0.2, 1, int(d * SR)) * 0.6, hp(noise(d), 4000) * np.linspace(0, 0.4, int(d * SR)),
                    np.concatenate([np.zeros(int(0.62 * SR)), drive(sweep_lp(noise(0.7), 3000, 200) * env_exp(0.7, 0.2) + thump(80, 35, 0.7, 0.2), 2)]))
    S["shield"] = mix(S["hit_metal"] * 0.6, osc(glide(900, 500, 0.2), 0.2, "tri") * env_exp(0.2, 0.06) * 0.4)
    S["heal"] = sum(osc(f, 0.5, "sine") * env_exp(0.5, 0.15, 0.01) * np.clip((t_axis(0.5) - k * 0.07) * 50, 0, 1) for k, f in enumerate([660, 880, 1320]))
    # ilerleme / arayüz
    S["pickup"] = osc(glide(1100, 1500, 0.07), 0.07, "sine") * env_exp(0.07, 0.025, 0.001) + osc(glide(2200, 3000, 0.07), 0.07) * env_exp(0.07, 0.015) * 0.25
    S["buy"] = np.concatenate([osc(1568, 0.07, "square") * env_exp(0.07, 0.03) * 0.4, osc(2093, 0.22, "square") * env_exp(0.22, 0.08) * 0.4])
    S["deny"] = osc(110, 0.18, "square") * env_exp(0.18, 0.1, 0.005) * 0.5
    S["level_up"] = _arp([523, 659, 784, 1047], 0.07, 0.45, "tri")
    S["wave_start"] = mix(lp(osc(glide(98, 110, 1.1), 1.1, "saw") + osc(glide(147, 165, 1.1), 1.1, "saw") * 0.7, 900) * np.sin(np.pi * np.linspace(0, 1, int(1.1 * SR))) ** 0.6 * 0.6,
                          thump(120, 40, 0.5, 0.15))
    S["wave_end"] = _chord([523, 659, 784, 1047], 1.2, "sine", 0.4)
    S["boss_warning"] = np.concatenate([lp(osc(f, 0.32, "saw"), 1500) * env_exp(0.32, 0.25, 0.01) * 0.6 for f in [220, 165, 220, 165]])
    S["game_over"] = _arp([392, 311, 262, 196], 0.28, 1.1, "tri")
    S["victory"] = _arp([523, 659, 784, 1047, 1319], 0.11, 1.0, "square", 0.25)
    S["combo"] = _arp([880, 1175, 1568], 0.05, 0.3, "square", 0.3)
    for name, x in S.items():
        save_wav(name, x)
    return S


def _pluck(freq, dur, sr=SR, damp=0.996):
    n = int(dur * sr)
    p = int(sr / freq)
    buf = rng.uniform(-1, 1, p)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = damp * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return out


def _arp(freqs, step, tail, kind="sine", amp=0.5, sr=SR):
    n = int((step * len(freqs) + tail) * sr)
    out = np.zeros(n)
    for k, f in enumerate(freqs):
        s = int(k * step * sr)
        d = step * (len(freqs) - k) + tail
        note = osc(f, d, kind, sr) * env_exp(d, tail * 0.35, 0.004, sr) * amp
        out[s:s + len(note)] += note[:n - s]
    return out


def _chord(freqs, dur, kind, decay, sr=SR):
    return sum(osc(f, dur, kind, sr) * env_exp(dur, decay, 0.01, sr) for f in freqs) / len(freqs)


# ---------------- müzik ----------------

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def hz(name, octave):
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octave + 1) - 69) / 12)


class Track:
    def __init__(self, bpm, bars):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.n = int(round(bars * 4 * self.beat * MSR))
        self.buf = np.zeros(self.n + MSR * 2)   # kuyruklar için pay; sonra başa sarılır (kesintisiz döngü)

    def add(self, at_beats, x, gain=1.0):
        s = int(at_beats * self.beat * MSR)
        self.buf[s:s + len(x)] += x * gain

    def render(self):
        out = self.buf[:self.n].copy()
        tail = self.buf[self.n:]
        out[:len(tail)] += tail[:self.n]          # döngü başına taşan kuyruk
        return out


def kick(sr=MSR):
    d = 0.35
    click = fit(lp(noise(0.012, sr), 3000, sr) * env_exp(0.012, 0.003, 0.0005, sr) * 0.4, int(d * sr))
    return drive(osc(glide(150, 42, d, sr, 0.5), d, "sine", sr) * env_exp(d, 0.12, 0.001, sr) + click, 1.8)


def snare(sr=MSR):
    d = 0.22
    return mix(bp(noise(d, sr), 900, 7000, sr) * env_exp(d, 0.06, 0.001, sr) * 0.8, osc(glide(220, 160, d, sr), d, "sine", sr) * env_exp(d, 0.04, 0.001, sr) * 0.5)


def hat(open_=False, sr=MSR):
    d = 0.25 if open_ else 0.05
    return hp(noise(d, sr), 7000, sr) * env_exp(d, 0.08 if open_ else 0.012, 0.0005, sr)


def bass_note(f, dur, sr=MSR, dist=2.0, cutoff=700):
    x = osc(f, dur, "saw", sr) * 0.7 + osc(f * 0.5, dur, "square", sr) * 0.3
    return drive(lp(x, cutoff, sr), dist) * env_exp(dur, dur * 0.6, 0.005, sr)


def pad(freqs, dur, sr=MSR, cutoff=1200):
    x = sum(osc(f * dt, dur, "saw", sr, phase=rng.random()) for f in freqs for dt in (0.996, 1.0, 1.004))
    x = lp(x, cutoff, sr) / (len(freqs) * 3)
    a = np.clip(t_axis(dur, sr) / 0.6, 0, 1) * np.clip((dur - t_axis(dur, sr)) / 0.8, 0, 1)
    return x * a


def pluck_m(f, dur, sr=MSR):
    return lp(osc(f, dur, "square", sr) * 0.5 + osc(f * 2, dur, "tri", sr) * 0.3, 2600, sr) * env_exp(dur, 0.16, 0.003, sr)


def music_menu():
    tr = Track(72, 16)
    prog = [("A", ["A", "C", "E"]), ("F", ["F", "A", "C"]), ("D", ["D", "F", "A"]), ("E", ["E", "G#", "B"])]
    for bar in range(16):
        root, chord = prog[(bar // 2) % 4]
        if bar % 2 == 0:
            tr.add(bar * 4, pad([hz(c, 3) for c in chord] + [hz(root, 2)], tr.beat * 8 + 0.6), 0.55)
            tr.add(bar * 4, bass_note(hz(root, 1), tr.beat * 7.5, dist=1.2, cutoff=300), 0.4)
        # seyrek, yankılı çan notaları
        for b, deg in [(0, 0), (1.5, 2), (3, 1)]:
            if (bar + b) % 3 < 2:
                n = chord[deg]
                tr.add(bar * 4 + b, pluck_m(hz(n, 5), 1.2) * 0.6, 0.18)
                tr.add(bar * 4 + b + 0.75, pluck_m(hz(n, 5), 1.0) * 0.3, 0.1)   # eko
    # rüzgâr
    wind = sweep_lp(noise(tr.n / MSR, MSR), 300, 900, MSR, blocks=64) * (0.6 + 0.4 * np.sin(2 * np.pi * t_axis(tr.n / MSR, MSR) / (tr.n / MSR)))
    tr.add(0, wind, 0.06)
    return tr.render()


def music_game():
    tr = Track(126, 16)
    prog = ["D", "D", "Bb", "Bb", "C", "C", "A", "A"]
    minor = {"D": ["D", "F", "A"], "Bb": ["Bb", "D", "F"], "C": ["C", "E", "G"], "A": ["A", "C#", "E"]}
    K, Sn, H, HO = kick(), snare(), hat(), hat(True)
    for bar in range(16):
        root = prog[bar % 8]
        b0 = bar * 4
        intro = bar < 2
        for beat in range(4):
            tr.add(b0 + beat, K, 0.9)
            if beat in (1, 3) and not intro:
                tr.add(b0 + beat, Sn, 0.55)
            tr.add(b0 + beat + 0.5, HO if beat == 3 else H, 0.22 if not intro else 0.12)
            tr.add(b0 + beat, H, 0.12)
        # sekizlik bas
        for e in range(8):
            f = hz(root, 1) * (2 if e in (3, 6) else 1)
            tr.add(b0 + e * 0.5, bass_note(f, tr.beat * 0.48, cutoff=600 + 300 * (bar % 4) / 3), 0.38)
        # arpej (ikinci yarıda yoğunlaşır)
        if bar >= 4:
            ch = minor[root]
            pat = [0, 1, 2, 1, 0, 2, 1, 2] if bar < 12 else [0, 2, 1, 2, 0, 1, 2, 1, 0, 2, 1, 2, 0, 1, 2, 2]
            step = 4.0 / len(pat)
            for k, d in enumerate(pat):
                tr.add(b0 + k * step, pluck_m(hz(ch[d], 4 + (k % 4 == 3)), 0.25), 0.13)
        if bar % 2 == 0:
            tr.add(b0, pad([hz(c, 3) for c in minor[root]], tr.beat * 8), 0.22)
        if bar % 8 == 7:   # geçiş: trampet dolgusu
            for k in range(4):
                tr.add(b0 + 3 + k * 0.25, Sn, 0.25 + 0.1 * k)
    return tr.render()


def music_boss():
    tr = Track(150, 16)
    prog = ["E", "E", "F", "E", "E", "G", "F", "E"]
    K, Sn, H = kick(), snare(), hat()
    for bar in range(16):
        root = prog[bar % 8]
        b0 = bar * 4
        for e in range(8):   # çift vuruşlu davul
            if e in (0, 3, 4, 6):
                tr.add(b0 + e * 0.5, K, 0.95)
            if e in (2, 6):
                tr.add(b0 + e * 0.5, Sn, 0.6)
            tr.add(b0 + e * 0.5 + 0.25, H, 0.15)
        for s in range(16):  # distorsiyonlu on altılık bas
            f = hz(root, 1) * (1.5 if s in (7, 15) else 1)
            tr.add(b0 + s * 0.25, bass_note(f, tr.beat * 0.24, dist=4.0, cutoff=900), 0.3)
        if bar % 2 == 0:   # gerilim stabları (frigyen)
            for k, b in enumerate([0, 1.5, 3]):
                ch = [hz(root, 3), hz(root, 3) * 2 ** (1 / 12), hz(root, 3) * 1.5]
                tr.add(b0 + b, pad(ch, 0.35, cutoff=2400), 0.35)
        if bar >= 8:
            for k in range(8):
                n = [0, 1, 0, 3, 0, 1, 5, 3][k]
                tr.add(b0 + k * 0.5, pluck_m(hz(root, 4) * 2 ** (n / 12), 0.2), 0.12)
    return tr.render()


def save_music(name, x):
    x = normalize(drive(x / (np.max(np.abs(x)) or 1) * 1.3, 1.4), -1.5)
    os.makedirs(MUSIC_DIR, exist_ok=True)
    tmp = os.path.join(MUSIC_DIR, name + "_tmp.wav")
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(MSR)
        w.writeframes(data.tobytes())
    out = os.path.join(MUSIC_DIR, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    os.remove(tmp)


if __name__ == "__main__":
    s = sfx()
    print("efekt:", len(s))
    save_music("menu", music_menu())
    save_music("game", music_game())
    save_music("boss", music_boss())
    print("müzik: 3")
