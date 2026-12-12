"""Güncel maçlar için tahmin üretimi (Nesine bülteni + Avrupa oranları + motor)."""
from __future__ import annotations

import math

import numpy as np
import pandas as pd

from . import nesine as N
from . import sonuclar as S
from .motor import Motor


def _f(v):
    if v is None:
        return None
    try:
        v = float(v)
    except (TypeError, ValueError):
        return None
    return None if math.isnan(v) else v


def mac_analiz(motor: Motor, mac: dict, esik: float, maske=None, en_fazla: int = 12) -> dict:
    t = N.temel_oranlar(mac)
    av = mac.get("avrupa") or {}
    if _f(av.get("a1")) and _f(av.get("ax")) and _f(av.get("a2")):
        o1, ox, o2, kaynak = av["a1"], av["ax"], av["a2"], "Avrupa ort."
    else:
        o1, ox, o2, kaynak = t["o1"], t["ox"], t["o2"], "Nesine"
    ust, alt = _f(av.get("a_ust")), _f(av.get("a_alt"))
    if not (ust and alt):
        ust, alt = _f(t["o_ust"]), _f(t["o_alt"])
    if not (o1 and ox and o2) or min(o1, ox, o2) <= 1.0:
        return {}
    x = motor.ozellik(o1, ox, o2, ust, alt)
    a = motor.analiz(x, esik=esik, maske=maske)
    tahminler, oynanabilir = [], []
    if a.ozet is not None and not a.ozet.empty:
        for _, r in a.ozet.iterrows():
            nes = S.NESINE.get(r["kod"])
            no = N.oran(mac, *nes) if nes else None
            p = r["yz_olasilik"] if not np.isnan(r["yz_olasilik"]) else r["kombinasyon_yuzde"]
            satir = {
                "tahmin": r["tahmin"], "kombinasyon": r["en_iyi_kombinasyon"],
                "tolerans": r["tolerans"], "n": int(r["eslesen_mac"]), "tutan": int(r["tutan"]),
                "yuzde": round(float(r["kombinasyon_yuzde"]) * 100, 1),
                "guven": round(float(r["guven_alt_sinir"]) * 100, 1),
                "yz": None if np.isnan(r["yz_olasilik"]) else round(float(r["yz_olasilik"]) * 100, 1),
                "uzlasi": r["uzlasi"], "nesine_oran": no,
                "deger": round(float(p) * no, 3) if no else None,
                "skor": round(float(r["skor"]), 4),
            }
            if r["esik_ustu"] and len(tahminler) < en_fazla:
                tahminler.append(satir)
            if no:
                oynanabilir.append(satir)
    # Nesine'de oynanabilen sonuçlar: olasılığa göre sırala (hepsi kayıtlı, rapor ilk 8'i gösterir)
    oynanabilir.sort(key=lambda s: -(s["yz"] if s["yz"] is not None else s["yuzde"]))
    # aynı maç için tüm 70 sonucun YZ olasılığı (Excel detay sayfası için)
    yz_tum = {S.ADLAR[k]: (None if np.isnan(v) else round(float(v) * 100, 1))
              for k, v in zip(S.KODLAR, a.knn)}
    return {
        "kod": mac["kod"], "tarih": mac["tarih"], "saat": mac["saat"], "lig": mac["lig"],
        "ulke": mac["ulke"], "ev": mac["ev"], "dep": mac["dep"], "mbs": mac.get("mbs"),
        "nesine": {k: t[k] for k in ("o1", "ox", "o2", "o_alt", "o_ust")},
        "avrupa": {k: _f(av.get(k)) for k in ("a1", "ax", "a2", "a_alt", "a_ust", "pin_1", "pin_x",
                                              "pin_2", "b365_1", "b365_x", "b365_2")} if av else None,
        "kaynak": kaynak, "adil": {k: round(v * 100, 1) for k, v in a.ozellik.items() if not math.isnan(v)},
        "kombinasyon_sayisi": len(a.kombinasyonlar),
        "tahminler": tahminler, "oynanabilir": oynanabilir[:15], "yz_tum": yz_tum,
        "sinyaller": [s.__dict__ for s in a.sinyaller],
    }


def hepsi(motor: Motor, maclar: list[dict], esik: float = 0.90, log=print) -> list[dict]:
    sonuc = []
    for i, m in enumerate(maclar):
        r = mac_analiz(motor, m, esik)
        if r:
            sonuc.append(r)
        if (i + 1) % 100 == 0:
            log(f"  {i + 1}/{len(maclar)} maç analiz edildi")
    return sonuc
