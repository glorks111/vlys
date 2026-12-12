"""Komut satırı.

  python -m oran guncelle                 # geçmiş arşivi indir/güncelle (football-data, 27 ülke)
  python -m oran tahmin                   # Nesine bülteni + Avrupa oranları -> cikti/index.html + Excel
  python -m oran manuel --ms 1.85 3.40 4.20 --au 1.90 1.80   # elle oran gir (eski excel gibi)
  python -m oran geritest --ornek 1500    # motorun geçmişteki gerçek isabeti
"""
from __future__ import annotations

import argparse
import os
import pickle
import sys
import time
from datetime import datetime

import pandas as pd

from . import avrupa, gecmis, geritest, nesine, rapor, tahmin
from .motor import Motor

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GT_DOSYA = os.path.join(gecmis.KOK, "geritest.pkl")


def log(*a):
    print(*a, flush=True)


def _geritest(g, ornek, zorla=False):
    if not zorla and os.path.exists(GT_DOSYA) and time.time() - os.path.getmtime(GT_DOSYA) < 7 * 86400:
        with open(GT_DOSYA, "rb") as f:
            return pickle.load(f)
    log(f"Geri test çalışıyor ({ornek} maç)...")
    r = geritest.calistir(g, ornek=ornek, log=log)
    with open(GT_DOSYA, "wb") as f:
        pickle.dump(r, f)
    return r


def komut_tahmin(a):
    if a.guncelle or not os.path.exists(gecmis.ARSIV):
        log("Geçmiş arşiv güncelleniyor...")
        g = gecmis.guncelle(log=log)
    else:
        g = gecmis.yukle(log=log)
    log(f"Geçmiş: {len(g):,} sonuçlanmış maç, {g['ulke'].nunique()} ülke")
    motor = Motor(g)
    log("Nesine bülteni çekiliyor...")
    maclar = nesine.cek()
    log(f"  {len(maclar)} futbol maçı")
    log("Avrupa oranları çekiliyor...")
    av = avrupa.cek()
    log(f"  {len(av)} Avrupa maçı, {avrupa.eslestir(maclar, av)} tanesi Nesine ile eşleşti")
    if a.limit:
        maclar = maclar[: a.limit]
    sonuc = tahmin.hepsi(motor, maclar, esik=a.esik, log=log)
    gt = None if a.geritest == 0 else _geritest(g, a.geritest)
    os.makedirs(a.cikti, exist_ok=True)
    xl = f"tahminler-{datetime.now():%Y%m%d}.xlsx"
    rapor.excel(sonuc, gt, os.path.join(a.cikti, xl))
    rapor.html_rapor(sonuc, gt, os.path.join(a.cikti, "index.html"), xl)
    sinyalli = sum(1 for s in sonuc if s["tahminler"])
    log(f"Bitti: {len(sonuc)} maç analiz edildi, {sinyalli} maçta %{a.esik * 100:.0f}+ sinyal var.")
    log(f"  {os.path.join(a.cikti, 'index.html')}\n  {os.path.join(a.cikti, xl)}")


def komut_manuel(a):
    g = gecmis.yukle(log=log)
    if a.ulke:
        g = g[g["ulke"] == a.ulke]
    motor = Motor(g)
    o1, ox, o2 = a.ms
    alt, ust = (a.au if a.au else (None, None))
    x = motor.ozellik(o1, ox, o2, ust, alt)
    r = motor.analiz(x, esik=a.esik)
    pd.set_option("display.width", 200)
    pd.set_option("display.max_rows", 200)
    log(f"Adil olasılıklar: " + ", ".join(f"{k} %{v * 100:.1f}" for k, v in r.ozellik.items() if v == v))
    log("Denenen oran kombinasyonları:")
    for ad, t, n in r.kombinasyonlar:
        log(f"  {ad:<22} ±%{t * 100:.0f}  -> {n:>6} geçmiş maç")
    oz = r.ozet
    goster = oz[oz["esik_ustu"]] if not a.hepsi else oz
    if goster.empty:
        log(f"\n%{a.esik * 100:.0f}+ sinyal yok. Tüm sonuçlar için --hepsi ekleyin.")
        return
    tablo = goster[["tahmin", "kombinasyon_yuzde", "eslesen_mac", "tutan", "guven_alt_sinir",
                    "yz_olasilik", "uzlasi", "en_iyi_kombinasyon", "tolerans"]].copy()
    for k in ("kombinasyon_yuzde", "guven_alt_sinir", "yz_olasilik"):
        tablo[k] = (tablo[k] * 100).round(1)
    log("\n" + tablo.to_string(index=False))


def komut_geritest(a):
    g = gecmis.yukle(log=log)
    r = _geritest(g, a.ornek, zorla=True)
    pd.set_option("display.width", 200)
    for k, v in r["ozet"].items():
        log(f"  {k}: {v}")
    log(r["pazar"].to_string(index=False))
    log(r["kalibrasyon"].to_string(index=False))


def main(argv=None):
    p = argparse.ArgumentParser(prog="oran", description="Oran eşleştirme ile iddaa analizi")
    alt = p.add_subparsers(dest="komut", required=True)
    alt.add_parser("guncelle").set_defaults(f=lambda a: gecmis.guncelle(log=log))
    t = alt.add_parser("tahmin")
    t.add_argument("--esik", type=float, default=0.90)
    t.add_argument("--cikti", default=os.path.join(KOK, "cikti"))
    t.add_argument("--guncelle", action="store_true", help="önce geçmiş arşivi güncelle")
    t.add_argument("--geritest", type=int, default=1200, help="geri test maç sayısı (0 = kapalı)")
    t.add_argument("--limit", type=int, default=0)
    t.set_defaults(f=komut_tahmin)
    m = alt.add_parser("manuel")
    m.add_argument("--ms", type=float, nargs=3, required=True, metavar=("MS1", "MSX", "MS2"))
    m.add_argument("--au", type=float, nargs=2, metavar=("ALT25", "UST25"))
    m.add_argument("--esik", type=float, default=0.90)
    m.add_argument("--ulke", help="sadece bu ülkenin geçmişi (TR, ENG, DE, ES, IT, FR...)")
    m.add_argument("--hepsi", action="store_true", help="eşik altındakileri de göster")
    m.set_defaults(f=komut_manuel)
    gt = alt.add_parser("geritest")
    gt.add_argument("--ornek", type=int, default=1500)
    gt.set_defaults(f=komut_geritest)
    a = p.parse_args(argv)
    a.f(a)


if __name__ == "__main__":
    sys.exit(main())
