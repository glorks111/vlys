"""Geri test: motor gerçekten tutuyor mu?

Son sezonların maçları "bugünkü maç" gibi motora verilir; motor sadece o tarihten önceki
maçları görür. Motorun %90+ dediği tahminlerin gerçekte yüzde kaçının tuttuğu ölçülür.
Oranı bilinen marketlerde (MS, 2,5 A/Ü) kazanç/kayıp (ROI) da hesaplanır.
"""
from __future__ import annotations

import numpy as np
import pandas as pd

from . import sonuclar as S
from .gecmis import guncel_sezon
from .motor import Motor

ORAN_KOLON = {"MS1": "o1", "MSX": "ox", "MS2": "o2", "UST2.5": "o_ust", "ALT2.5": "o_alt"}


def calistir(gecmis: pd.DataFrame, ornek: int = 1200, esik: float = 0.90, tohum: int = 7,
             log=print) -> dict:
    son = guncel_sezon()
    test_havuz = gecmis[(gecmis["sezon"] >= son - 1) & gecmis["o_ust"].notna() & gecmis["iyg_ev"].notna()]
    if test_havuz.empty:
        return {}
    baslangic = test_havuz["tarih"].min()
    egitim = gecmis[gecmis["tarih"] < baslangic]
    motor = Motor(egitim)
    test = test_havuz.sample(min(ornek, len(test_havuz)), random_state=tohum)
    Y, M = S.matris(test["msg_ev"], test["msg_dep"], test["iyg_ev"], test["iyg_dep"])
    kayit, secim = [], []
    for i, (_, r) in enumerate(test.iterrows()):
        x = motor.ozellik(r["o1"], r["ox"], r["o2"], r["o_ust"], r["o_alt"])
        a = motor.analiz(x, esik=esik)
        if a.ozet is None or a.ozet.empty:
            continue
        for sira, s in a.ozet[a.ozet["esik_ustu"]].reset_index(drop=True).iterrows():
            j = S.KODLAR.index(s["kod"])
            if not M[i, j]:
                continue
            kol = ORAN_KOLON.get(s["kod"])
            kayit.append({
                "mac": f"{r['ev']} - {r['dep']}", "tarih": r["tarih"], "sira": sira, "kod": s["kod"],
                "tahmin": s["tahmin"], "kombinasyon_yuzde": s["kombinasyon_yuzde"],
                "yz": s["yz_olasilik"], "guven": s["guven_alt_sinir"],
                "tuttu": bool(Y[i, j]), "oran": r[kol] if kol else np.nan,
            })
        # Oranı belli 5 sonuç içinde YZ'nin en olası bulduğu: gerçek oranla oynansaydı?
        en = max(ORAN_KOLON, key=lambda k: -1 if np.isnan(a.knn[S.KODLAR.index(k)]) else a.knn[S.KODLAR.index(k)])
        j = S.KODLAR.index(en)
        secim.append({"kod": en, "yz": a.knn[j], "tuttu": bool(Y[i, j]), "oran": r[ORAN_KOLON[en]]})
        if (i + 1) % 200 == 0:
            log(f"  geri test {i + 1}/{len(test)}")
    df = pd.DataFrame(kayit)
    if df.empty:
        return {}
    ilk = df[df["sira"] == 0]
    oranli = df[df["oran"].notna()]
    ozet = {
        "egitim_mac": len(egitim), "test_mac": len(test), "test_baslangic": str(baslangic.date()),
        "sinyal_sayisi": len(df),
        "tum_sinyal_isabet": df["tuttu"].mean(),
        "ortalama_soylenen": df["kombinasyon_yuzde"].mean(),
        "mac_basi_1_tahmin_isabet": ilk["tuttu"].mean(), "mac_basi_1_tahmin_sayisi": len(ilk),
        "oranli_sinyal": len(oranli),
        "oranli_isabet": oranli["tuttu"].mean() if len(oranli) else np.nan,
        "oranli_roi": ((oranli["tuttu"] * oranli["oran"]).sum() / len(oranli) - 1) if len(oranli) else np.nan,
    }
    pazar = df.groupby("tahmin").agg(sinyal=("tuttu", "size"), isabet=("tuttu", "mean"),
                                     soylenen=("kombinasyon_yuzde", "mean"),
                                     yz=("yz", "mean")).sort_values("sinyal", ascending=False)
    df["yz_dilim"] = pd.cut(df["yz"], [0, .5, .6, .7, .8, .85, .9, .95, 1.0])
    kalibrasyon = df.groupby("yz_dilim", observed=True).agg(sinyal=("tuttu", "size"),
                                                            gercek=("tuttu", "mean"))
    sc = pd.DataFrame(secim).dropna(subset=["oran"])
    if len(sc):
        ozet["secim_mac"] = len(sc)
        ozet["secim_isabet"] = sc["tuttu"].mean()
        ozet["secim_ortalama_yz"] = sc["yz"].mean()
        ozet["secim_roi"] = (sc["tuttu"] * sc["oran"]).sum() / len(sc) - 1
    return {"ozet": ozet, "pazar": pazar.reset_index(), "kalibrasyon": kalibrasyon.reset_index(),
            "detay": df}
