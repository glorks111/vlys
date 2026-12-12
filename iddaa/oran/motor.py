"""Oran kombinasyonu eşleştirme motoru + YZ benzerlik modeli.

Eski iddaa excellerindeki yöntemin otomatik hâli:
  1) Analiz edilen maçın oranları seçilir (MS1, MSX, MS2, 2,5 Üst ve kombinasyonları).
  2) Bu oranlara eşit/çok yakın oranlı, sonuçlanmış geçmiş maçlar bulunur.
  3) Bu maçlarda her iddaa sonucunun (MS, İY/MS, A/Ü, KG, handikap...) ne sıklıkla geldiği sayılır.
  4) Bütün kombinasyonlar (15 farklı oran seçimi x 3 tolerans) tek tek denenir; %90+ çıkanlar sinyal olur.

Farklı bahis şirketlerinin kar payı farklı olduğu için oranlar karşılaştırılmadan önce
"adil orana" (kar payı çıkarılmış olasılık) çevrilir. Böylece Nesine oranı ile Pinnacle/Bet365
geçmiş oranları aynı ölçekte eşleşir.

YZ katmanı: ağırlıklı k-en-yakın-komşu (kNN) — oran uzayında en benzer 400 geçmiş maçın
sonuçlarından, yakınlığa göre ağırlıklandırılmış olasılık üretir.
"""
from __future__ import annotations

import itertools
import math
from dataclasses import dataclass, field

import numpy as np
import pandas as pd

from . import sonuclar as S

OZELLIKLER = ["MS1", "MSX", "MS2", "Ü2.5"]
TOLERANSLAR = [0.02, 0.04, 0.07]   # adil olasılıkta göreli fark (≈ oranda ±%2/±%4/±%7)
MIN_N = 30
KNN_K = 400


def adil(o1, ox, o2):
    """1X2 oranlarından kar payı çıkarılmış olasılıklar."""
    i = np.array([1 / o1, 1 / ox, 1 / o2], dtype=float)
    return i / i.sum(axis=0)


def adil_au(ust, alt):
    if ust is None or alt is None or not (ust > 1 and alt > 1):
        return np.nan
    iu, ia = 1 / ust, 1 / alt
    return iu / (iu + ia)


def wilson_alt(p, n, z=1.645):
    """%90 güvenle gerçek oranın alt sınırı (küçük örneklemi cezalandırır)."""
    if n <= 0:
        return 0.0
    m = p + z * z / (2 * n)
    s = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))
    return (m - s) / (1 + z * z / n)


@dataclass
class Sinyal:
    kod: str
    ad: str
    oran_kombinasyonu: str
    tolerans: float
    n: int
    tutan: int
    yuzde: float
    guven: float


@dataclass
class Analiz:
    ozellik: dict
    sinyaller: list = field(default_factory=list)        # tüm %eşik+ sinyaller (kombinasyon bazında)
    kombinasyonlar: list = field(default_factory=list)   # (ad, tol, n)
    ozet: pd.DataFrame | None = None                    # sonuç bazında birleşik tablo


class Motor:
    def __init__(self, gecmis: pd.DataFrame):
        g = gecmis.reset_index(drop=True)
        self.g = g
        q = adil(g["o1"].to_numpy(), g["ox"].to_numpy(), g["o2"].to_numpy())
        qu = np.array([adil_au(u, a) for u, a in zip(g["o_ust"].to_numpy(), g["o_alt"].to_numpy())])
        self.X = np.vstack([q[0], q[1], q[2], qu]).T.astype(np.float64)   # (N,4)
        self.Y, self.M = S.matris(g["msg_ev"], g["msg_dep"], g["iyg_ev"], g["iyg_dep"])
        self.YM = self.Y * self.M

    # ------------------------------------------------------------------
    def ozellik(self, o1, ox, o2, ust=None, alt=None) -> np.ndarray:
        q = adil(o1, ox, o2)
        return np.array([q[0], q[1], q[2], adil_au(ust, alt)])

    def analiz(self, x: np.ndarray, esik: float = 0.90, min_n: int = MIN_N,
               maske: np.ndarray | None = None) -> Analiz:
        """x: [q1,qx,q2,qüst] (qüst NaN olabilir). maske: kullanılacak geçmiş satırlar."""
        X, YM, M = self.X, self.YM, self.M
        if maske is not None:
            X, YM, M = X[maske], YM[maske], M[maske]
        mevcut = [i for i in range(4) if not np.isnan(x[i])]
        # her özellik ve tolerans için yakınlık maskeleri (bir kez hesaplanır)
        fark = {i: np.abs(X[:, i] / x[i] - 1.0) for i in mevcut}
        yakin = {(i, t): fark[i] <= t for i in mevcut for t in TOLERANSLAR}
        sonuc = Analiz(ozellik={OZELLIKLER[i]: float(x[i]) for i in range(4)})

        en_iyi = {}     # kod -> (guven, Sinyal)
        oy = np.zeros(len(S.KODLAR))      # kaç kombinasyonda eşiği geçti
        denenen = np.zeros(len(S.KODLAR))
        for r in range(1, len(mevcut) + 1):
            for alt_kume in itertools.combinations(mevcut, r):
                ad = "+".join(OZELLIKLER[i] for i in alt_kume)
                for t in TOLERANSLAR:
                    m = yakin[(alt_kume[0], t)]
                    for i in alt_kume[1:]:
                        m = m & yakin[(i, t)]
                    n_satir = int(m.sum())
                    if n_satir < min_n:
                        continue
                    n = M[m].sum(axis=0)
                    tut = YM[m].sum(axis=0)
                    with np.errstate(invalid="ignore", divide="ignore"):
                        p = np.where(n > 0, tut / np.maximum(n, 1), 0)
                    sonuc.kombinasyonlar.append((ad, t, n_satir))
                    gecerli = n >= min_n
                    denenen += gecerli
                    for j in np.nonzero(gecerli)[0]:
                        kod = S.KODLAR[j]
                        g = wilson_alt(float(p[j]), int(n[j]))
                        sny = Sinyal(kod, S.ADLAR[kod], ad, t, int(n[j]), int(tut[j]), float(p[j]), g)
                        if p[j] >= esik:
                            sonuc.sinyaller.append(sny)
                            oy[j] += 1
                        if kod not in en_iyi or g > en_iyi[kod][0]:
                            en_iyi[kod] = (g, sny)
                    break   # en dar yeterli tolerans bulundu; kombinasyonu geç

        knn = self.knn(x, X, YM, M)
        satirlar = []
        for j, kod in enumerate(S.KODLAR):
            if kod not in en_iyi:
                continue
            g, s = en_iyi[kod]
            satirlar.append({
                "kod": kod, "tahmin": s.ad, "en_iyi_kombinasyon": s.oran_kombinasyonu,
                "tolerans": s.tolerans, "eslesen_mac": s.n, "tutan": s.tutan,
                "kombinasyon_yuzde": s.yuzde, "guven_alt_sinir": g,
                "uzlasi": f"{int(oy[j])}/{int(denenen[j])}",
                "uzlasi_orani": oy[j] / max(denenen[j], 1),
                "yz_olasilik": knn[j], "esik_ustu": s.yuzde >= esik,
            })
        oz = pd.DataFrame(satirlar)
        if not oz.empty:
            oz["skor"] = 0.5 * oz["guven_alt_sinir"] + 0.3 * oz["yz_olasilik"] + 0.2 * oz["uzlasi_orani"]
            oz = oz.sort_values("skor", ascending=False).reset_index(drop=True)
        sonuc.ozet = oz
        sonuc.knn = knn
        return sonuc

    def knn(self, x, X=None, YM=None, M=None, k: int = KNN_K) -> np.ndarray:
        X = self.X if X is None else X
        YM = self.YM if YM is None else YM
        M = self.M if M is None else M
        kol = [0, 2] + ([3] if not np.isnan(x[3]) else [])
        Z = X[:, kol]
        uygun = ~np.isnan(Z).any(axis=1)
        idx = np.nonzero(uygun)[0]
        if len(idx) == 0:
            return np.full(len(S.KODLAR), np.nan)
        d = np.sqrt(((Z[idx] - x[kol]) ** 2).sum(axis=1))
        k = min(k, len(idx))
        sec = np.argpartition(d, k - 1)[:k]
        dd = d[sec]
        h = max(float(np.median(dd)), 1e-4)
        w = np.exp(-(dd / h) ** 2)
        satir = idx[sec]
        pay = (YM[satir] * w[:, None]).sum(axis=0)
        payda = (M[satir] * w[:, None]).sum(axis=0)
        with np.errstate(invalid="ignore", divide="ignore"):
            return np.where(payda > 0, pay / payda, np.nan)
