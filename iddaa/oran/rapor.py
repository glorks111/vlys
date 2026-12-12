"""Excel (eski iddaa exceli tarzı) ve telefondan açılan HTML rapor."""
from __future__ import annotations

import html
import json
import os
from datetime import datetime

import pandas as pd


def _yz(v):
    return "" if v is None else v


def excel(sonuclar: list[dict], geritest: dict | None, dosya: str) -> str:
    os.makedirs(os.path.dirname(dosya) or ".", exist_ok=True)
    ozet, oyn, maclar, komb, yz = [], [], [], [], []
    for m in sonuclar:
        ad = f"{m['ev']} - {m['dep']}"
        n = m["nesine"]
        a = m.get("avrupa") or {}
        maclar.append({
            "Kod": m["kod"], "Tarih": m["tarih"], "Saat": m["saat"], "Lig": m["lig"], "Maç": ad,
            "MBS": m["mbs"], "Nesine 1": n["o1"], "Nesine X": n["ox"], "Nesine 2": n["o2"],
            "Nesine 2,5 Alt": n["o_alt"], "Nesine 2,5 Üst": n["o_ust"],
            "Avrupa 1": a.get("a1"), "Avrupa X": a.get("ax"), "Avrupa 2": a.get("a2"),
            "Avrupa 2,5 Üst": a.get("a_ust"), "Pinnacle 1": a.get("pin_1"), "Bet365 1": a.get("b365_1"),
            "Eşleşme kaynağı": m["kaynak"],
            "Adil % MS1": m["adil"].get("MS1"), "Adil % X": m["adil"].get("MSX"),
            "Adil % MS2": m["adil"].get("MS2"), "Adil % 2,5Ü": m["adil"].get("Ü2.5"),
            "%90+ tahmin": " | ".join(f"{t['tahmin']} %{t['yuzde']}" for t in m["tahminler"][:4]),
            "En olası oynanabilir": " | ".join(
                f"{t['tahmin']} ({t['nesine_oran']}) %{t['yz']}" for t in m["oynanabilir"][:3]),
        })
        for t in m["tahminler"]:
            ozet.append({"Kod": m["kod"], "Tarih": m["tarih"], "Saat": m["saat"], "Lig": m["lig"],
                         "Maç": ad, "Tahmin": t["tahmin"], "Kombinasyon %": t["yuzde"],
                         "Eşleşen geçmiş maç": t["n"], "Tutan": t["tutan"],
                         "Güven alt sınır %": t["guven"], "YZ %": _yz(t["yz"]),
                         "Uzlaşı (kombinasyon)": t["uzlasi"], "En iyi oran kombinasyonu": t["kombinasyon"],
                         "Tolerans ±%": round(t["tolerans"] * 100, 1), "Nesine oranı": t["nesine_oran"],
                         "Değer (olasılık×oran)": t["deger"]})
        for t in m["oynanabilir"][:8]:
            oyn.append({"Kod": m["kod"], "Tarih": m["tarih"], "Maç": ad, "Tahmin": t["tahmin"],
                        "Nesine oranı": t["nesine_oran"], "YZ %": _yz(t["yz"]),
                        "Kombinasyon %": t["yuzde"], "Eşleşen": t["n"], "Değer": t["deger"]})
        for s in m["sinyaller"]:
            komb.append({"Kod": m["kod"], "Maç": ad, "Seçilen oranlar": s["oran_kombinasyonu"],
                         "Tolerans ±%": round(s["tolerans"] * 100, 1), "Sonuç": s["ad"],
                         "Eşleşen": s["n"], "Tutan": s["tutan"], "%": round(s["yuzde"] * 100, 1)})
        satir = {"Kod": m["kod"], "Maç": ad}
        satir.update(m["yz_tum"])
        yz.append(satir)

    with pd.ExcelWriter(dosya, engine="xlsxwriter") as w:
        def yaz(df, ad):
            df.to_excel(w, sheet_name=ad, index=False)
            ws = w.sheets[ad]
            ws.freeze_panes(1, 0)
            ws.autofilter(0, 0, max(len(df), 1), max(len(df.columns) - 1, 0))
            for i, k in enumerate(df.columns):
                genis = min(max(len(str(k)), *(len(str(v)) for v in df[k].head(200))) + 2, 60) if len(df) else 14
                ws.set_column(i, i, genis)

        o = pd.DataFrame(ozet)
        if len(o):
            o = o.sort_values(["Güven alt sınır %", "Kombinasyon %"], ascending=False)
        yaz(o, "%90+ Tahminler")
        p = pd.DataFrame(oyn)
        if len(p):
            p = p.sort_values("YZ %", ascending=False)
        yaz(p, "Oynanabilir")
        yaz(pd.DataFrame(maclar), "Maçlar ve Oranlar")
        yaz(pd.DataFrame(komb), "Kombinasyon Detayı")
        yaz(pd.DataFrame(yz), "YZ Tüm Olasılıklar")
        if geritest:
            yaz(pd.DataFrame([geritest["ozet"]]).T.reset_index().set_axis(["Ölçüt", "Değer"], axis=1), "Geri Test")
            yaz(geritest["pazar"], "Geri Test - Market")
    return dosya


def _jsonla(o):
    if isinstance(o, float) and o != o:
        return None
    return str(o)


def html_rapor(sonuclar: list[dict], geritest: dict | None, dosya: str, excel_adi: str | None) -> str:
    alanlar = ("tahmin", "n", "tutan", "yuzde", "guven", "yz", "uzlasi", "nesine_oran", "deger")
    veri = []
    for m in sonuclar:
        d = {k: v for k, v in m.items() if k not in ("sinyaller", "yz_tum", "tahminler", "oynanabilir")}
        d["tahminler"] = [{k: t[k] for k in alanlar} for t in m["tahminler"][:8]]
        d["oynanabilir"] = [{k: t[k] for k in alanlar} for t in m["oynanabilir"][:8]]
        veri.append(d)
    gt = None
    if geritest:
        o = geritest["ozet"]
        gt = {k: (round(float(v), 4) if isinstance(v, float) or hasattr(v, "item") else v) for k, v in o.items()}
        gt["pazar"] = [{"tahmin": r["tahmin"], "sinyal": int(r["sinyal"]),
                        "isabet": round(float(r["isabet"]) * 100, 1),
                        "soylenen": round(float(r["soylenen"]) * 100, 1)}
                       for _, r in geritest["pazar"].head(12).iterrows()]
    zaman = datetime.now().strftime("%d.%m.%Y %H:%M")
    sayfa = SABLON.replace("__VERI__", json.dumps(veri, ensure_ascii=False, default=_jsonla)) \
        .replace("__GT__", json.dumps(gt, ensure_ascii=False, default=_jsonla)) \
        .replace("__ZAMAN__", html.escape(zaman)) \
        .replace("__EXCEL__", html.escape(excel_adi or ""))
    os.makedirs(os.path.dirname(dosya) or ".", exist_ok=True)
    with open(dosya, "w", encoding="utf-8") as f:
        f.write(sayfa)
    return dosya


SABLON = r"""<!DOCTYPE html>
<html lang="tr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Oran Eşleştirme Analizi</title>
<style>
:root{--bg:#0f1216;--kart:#181c22;--cizgi:#2a3039;--yazi:#e7eaee;--soluk:#8b95a3;--yesil:#3ecf8e;--sari:#f2c14e;--kirmizi:#ef6461;--mavi:#5aa9e6}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--yazi);font:14px/1.45 system-ui,-apple-system,Segoe UI,Roboto,sans-serif}
header{padding:16px;border-bottom:1px solid var(--cizgi);position:sticky;top:0;background:var(--bg);z-index:2}
h1{font-size:18px;margin:0 0 4px}.alt{color:var(--soluk);font-size:12px}
.arac{display:flex;gap:8px;flex-wrap:wrap;margin-top:10px}
input,select{background:var(--kart);color:var(--yazi);border:1px solid var(--cizgi);border-radius:8px;padding:8px;font-size:14px}
input[type=search]{flex:1;min-width:160px}label{display:flex;align-items:center;gap:6px;color:var(--soluk);font-size:13px}
main{padding:12px;max-width:980px;margin:auto}
.kutu{background:var(--kart);border:1px solid var(--cizgi);border-radius:12px;padding:12px;margin-bottom:12px}
.kutu h2{font-size:15px;margin:0 0 8px}
.mac .bas{display:flex;justify-content:space-between;gap:8px;align-items:baseline}
.takim{font-weight:600;font-size:15px}.lig{color:var(--soluk);font-size:12px}
.oranlar{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0;font-size:12px}
.oranlar span{background:#11151a;border:1px solid var(--cizgi);border-radius:6px;padding:2px 7px}
table{width:100%;border-collapse:collapse;font-size:13px}th,td{padding:5px 4px;text-align:left;border-top:1px solid var(--cizgi)}
th{color:var(--soluk);font-weight:500;font-size:11px}td.s{text-align:right;white-space:nowrap}
.rozet{display:inline-block;border-radius:5px;padding:0 6px;font-size:12px;font-weight:600}
.r90{background:#173d2c;color:var(--yesil)}.r80{background:#3d3517;color:var(--sari)}.r0{background:#2a2f37;color:var(--soluk)}
.deger{color:var(--yesil);font-weight:600}.kotu{color:var(--soluk)}
.not{color:var(--soluk);font-size:12px}details summary{cursor:pointer;color:var(--mavi);font-size:13px;margin-top:6px}
a{color:var(--mavi)}
</style></head><body>
<header><h1>Oran Eşleştirme Analizi — Nesine bülteni</h1>
<div class="alt">Güncelleme: __ZAMAN__ · Geçmiş arşiv: football-data.co.uk (Bet365, Pinnacle, William Hill, Betfair... ortalama oranlar) <span id="xl"></span></div>
<div class="arac"><input type="search" id="ara" placeholder="Takım, lig veya maç kodu ara...">
<select id="gun"></select>
<select id="sira"><option value="saat">Saate göre</option><option value="guc">En güçlü sinyal</option><option value="oyn">En olası oynanabilir</option></select>
<label><input type="checkbox" id="sadece90"> Sadece %90+ olanlar</label>
<label><input type="checkbox" id="avr"> Avrupa oranı eşleşenler</label></div></header>
<main><div id="gt"></div><div id="liste"></div></main>
<script>
const V=__VERI__, GT=__GT__, XL="__EXCEL__";
if(XL)document.getElementById('xl').innerHTML=' · <a href="'+XL+'">Excel indir</a>'+(/; wv\)/.test(navigator.userAgent)?'':' · <a href="oran-analizi.apk">Android uygulaması (APK)</a>');
const e=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const yz=v=>v==null?'–':'%'+v;
function rozet(p){const c=p>=90?'r90':p>=80?'r80':'r0';return `<span class="rozet ${c}">%${p}</span>`}
function gtKutu(){if(!GT)return'';const p=x=>x==null?'–':(x*100).toFixed(1)+'%';
 let s=`<div class="kutu"><h2>Dürüst geri test (geçmişte bu motor nasıl tuttu?)</h2>
 <div class="not">Son ${GT.test_mac} maç, motor sadece o maçlardan <b>önceki</b> ${GT.egitim_mac.toLocaleString('tr')} maçı görerek tahmin etti (test başlangıcı ${e(GT.test_baslangic)}).</div>
 <table><tr><th>Ölçüt</th><th class="s">Sonuç</th></tr>
 <tr><td>%90+ denen tahminlerin gerçek isabeti (${GT.sinyal_sayisi} tahmin)</td><td class="s"><b>${p(GT.tum_sinyal_isabet)}</b> (söylenen ort. ${p(GT.ortalama_soylenen)})</td></tr>
 <tr><td>Maç başı en güçlü 1 tahmin isabeti</td><td class="s"><b>${p(GT.mac_basi_1_tahmin_isabet)}</b></td></tr>
 <tr><td>MS / 2,5 A/Ü içinde YZ'nin en olası seçimi — isabet</td><td class="s">${p(GT.secim_isabet)} (YZ ort. ${p(GT.secim_ortalama_yz)})</td></tr>
 <tr><td>Aynı seçimi Avrupa ortalama oranıyla oynasaydın kâr/zarar</td><td class="s">${p(GT.secim_roi)}</td></tr></table>
 <details><summary>Market bazında geri test</summary><table><tr><th>Tahmin</th><th class="s">Sinyal</th><th class="s">Söylenen</th><th class="s">Gerçek</th></tr>
 ${GT.pazar.map(r=>`<tr><td>${e(r.tahmin)}</td><td class="s">${r.sinyal}</td><td class="s">%${r.soylenen}</td><td class="s">%${r.isabet}</td></tr>`).join('')}</table></details>
 <p class="not">Önemli: %90+ çıkan sonuçlar çoğunlukla "0.5 Üst", "4.5 Alt", "+2 handikap" gibi zaten çok olası (oranı çok düşük ya da Nesine'de hiç olmayan) sonuçlardır. "Değer" = olasılık × Nesine oranı; 1'in altındaysa uzun vadede kaybettirir. Hiçbir oran eşleştirme yöntemi kazancı garanti etmez.</p></div>`;return s}
const gunler=[...new Set(V.map(m=>m.tarih))];
document.getElementById('gun').innerHTML='<option value="">Tüm günler</option>'+gunler.map(g=>`<option>${e(g)}</option>`).join('');
function kart(m){const n=m.nesine,a=m.avrupa;
 const o=[`MS ${n.o1}/${n.ox}/${n.o2}`];if(n.o_ust)o.push(`2,5 A/Ü ${n.o_alt}/${n.o_ust}`);
 if(a&&a.a1)o.push(`Avrupa ort. ${a.a1}/${a.ax}/${a.a2}`);if(a&&a.pin_1)o.push(`Pinnacle ${a.pin_1}/${a.pin_x}/${a.pin_2}`);
 if(a&&a.a_ust)o.push(`Avr. 2,5Ü ${a.a_ust}`);
 const t90=m.tahminler.map(t=>`<tr><td>${e(t.tahmin)}</td><td class="s">${rozet(t.yuzde)} <span class="not">${t.tutan}/${t.n}</span></td><td class="s">${yz(t.yz)}</td><td class="s">${e(t.uzlasi)}</td><td class="s">${t.nesine_oran??'<span class="kotu">yok</span>'}</td></tr>`).join('');
 const oy=m.oynanabilir.slice(0,8).map(t=>`<tr><td>${e(t.tahmin)}</td><td class="s">${t.nesine_oran}</td><td class="s">${yz(t.yz)}</td><td class="s">%${t.yuzde} <span class="not">(${t.n})</span></td><td class="s ${t.deger>=1?'deger':'kotu'}">${t.deger??''}</td></tr>`).join('');
 return `<div class="kutu mac"><div class="bas"><div><div class="takim">${e(m.ev)} – ${e(m.dep)}</div>
 <div class="lig">${e(m.tarih)} ${e(m.saat)} · ${e(m.lig)} · Kod ${e(m.kod)}${m.mbs?' · MBS '+m.mbs:''}</div></div></div>
 <div class="oranlar">${o.map(x=>`<span>${e(x)}</span>`).join('')}<span>Eşleşme: ${e(m.kaynak)}, ${m.kombinasyon_sayisi} kombinasyon</span></div>
 ${t90?`<table><tr><th>%90+ sinyal</th><th class="s">Geçmişte tuttu</th><th class="s">YZ</th><th class="s">Uzlaşı</th><th class="s">Nesine</th></tr>${t90}</table>`:'<div class="not">Bu maçta %90+ sinyal yok.</div>'}
 ${oy?`<details><summary>Nesine'de oynanabilen en olası sonuçlar</summary><table><tr><th>Sonuç</th><th class="s">Oran</th><th class="s">YZ</th><th class="s">Kombinasyon</th><th class="s">Değer</th></tr>${oy}</table></details>`:''}</div>`}
function ciz(){const q=document.getElementById('ara').value.toLocaleLowerCase('tr'),g=document.getElementById('gun').value,
 s90=document.getElementById('sadece90').checked,avr=document.getElementById('avr').checked,sr=document.getElementById('sira').value;
 let L=V.filter(m=>(!g||m.tarih===g)&&(!s90||m.tahminler.length)&&(!avr||m.avrupa)&&(!q||(m.ev+' '+m.dep+' '+m.lig+' '+m.kod).toLocaleLowerCase('tr').includes(q)));
 if(sr==='guc')L=[...L].sort((a,b)=>((b.tahminler[0]||{}).guven||0)-((a.tahminler[0]||{}).guven||0));
 if(sr==='oyn')L=[...L].sort((a,b)=>((b.oynanabilir[0]||{}).yz||0)-((a.oynanabilir[0]||{}).yz||0));
 document.getElementById('liste').innerHTML=`<div class="not" style="margin:0 0 8px">${L.length} maç</div>`+L.slice(0,300).map(kart).join('')+(L.length>300?'<div class="not">İlk 300 maç gösteriliyor; aramayı daraltın.</div>':'')}
document.getElementById('gt').innerHTML=gtKutu();
['ara','gun','sira','sadece90','avr'].forEach(i=>document.getElementById(i).addEventListener('input',ciz));ciz();
</script></body></html>"""
