# Oran Eşleştirme Analizi (iddaa)

Eski "iddaa excelleri" yönteminin otomatik ve yapay zekâ destekli hâli:
analiz edilen maçın oranlarına **eşit/çok yakın oranlı, sonuçlanmış geçmiş maçlar** bulunur ve bu
maçlarda hangi sonuçların (MS, İY, İY/MS, 1,5/2,5/3,5/4,5 A/Ü, KG, handikap, toplam gol, tek/çift,
MS+A/Ü...) ne sıklıkla geldiği sayılır. Tüm oran kombinasyonları tek tek denenir.

**Sayfa (her gün 3 kez güncellenir):** https://glorks111.github.io/vlys/iddaa/

## Veri kaynakları
| Kaynak | Ne | Kapsam |
|---|---|---|
| Nesine bülteni (`cdnbulten.nesine.com`) | Güncel maçlar ve ~120 market oranı | Bültendeki tüm futbol maçları |
| football-data.co.uk fikstürleri | Güncel Avrupa oranları: Bet365, Pinnacle, Bet&Win, Betfair, WH, 1xBet, ortalama/maksimum | Avrupa'nın 22 ligi + 16 ülke |
| football-data.co.uk arşivi | Geçmiş maçlar: skor, İY skoru, 1X2 + 2,5 A/Ü + Asya handikap (kapanış/açılış, birçok bahis şirketi) | 2005'ten bugüne ~229 bin maç, 27 ülke (Türkiye Süper Lig dahil) |
| Kendi Nesine arşivimiz | Her çalıştırmada Nesine bülteni `gh-pages/iddaa/arsiv/` altına kaydedilir | Zamanla birikir |

## Yöntem
1. **Adil oran:** Bahis şirketlerinin kâr payı farklı (Nesine ~%16-20, Pinnacle ~%2-3). Oranlar
   kâr payı çıkarılmış olasılığa çevrilir; böylece Nesine oranı ile Avrupa geçmiş oranları aynı ölçekte eşleşir.
   Maç Avrupa fikstüründe varsa eşleştirmede daha keskin olan Avrupa ortalaması kullanılır.
2. **Kombinasyonlar:** MS1, MSX, MS2, 2,5 Üst oranlarının 15 farklı seçimi (tek tek, ikili, üçlü, dördü birden)
   × 3 tolerans (±%2, ±%4, ±%7). Her kombinasyonda en dar yeterli tolerans (en az 30 maç) kullanılır.
3. **Sinyal:** Bir sonuç, bir kombinasyonda %90+ geldiyse sinyal olur. Küçük örneklemi cezalandırmak için
   Wilson %90 güven alt sınırı, kaç kombinasyonun aynı fikirde olduğu (uzlaşı) gösterilir.
4. **YZ:** Ağırlıklı k-en-yakın-komşu modeli — oran uzayında en benzer 400 geçmiş maçtan olasılık.
5. **Değer:** olasılık × Nesine oranı. 1'in altı uzun vadede kaybettirir.
6. **Geri test:** Son sezonun maçları, motor yalnızca öncesini görerek tahmin edilir; söylenen ile gerçekleşen karşılaştırılır.

## Kullanım
```bash
pip install -r requirements.txt
python -m oran tahmin                      # cikti/index.html + cikti/tahminler-GGAAYYYY.xlsx
python -m oran manuel --ms 2.10 3.30 3.60 --au 1.95 1.80        # elle oran gir (excel gibi)
python -m oran manuel --ms 1.50 4.20 6.00 --ulke TR --hepsi     # sadece Türkiye geçmişi, tüm sonuçlar
python -m oran manuel --ms 2.10 3.30 3.60 --esik 0.75           # eşiği düşür
python -m oran geritest --ornek 1500
```
Excel sayfaları: %90+ Tahminler · Oynanabilir · Maçlar ve Oranlar · Kombinasyon Detayı · YZ Tüm Olasılıklar · Geri Test.

## Dürüst not
Geri testte %90+ denen tahminler gerçekten ~%93 tuttu, ama bunlar çoğunlukla "0.5 Üst", "4.5 Alt",
"+2 handikap" gibi zaten çok olası ve Nesine'de oranı olmayan/çok düşük sonuçlardır. MS ve 2,5 A/Ü
seçimlerinde isabet ~%56, Avrupa ortalama oranıyla oynandığında sonuç ~-%10 (Nesine'nin kâr payı daha yüksek).
Oranlar zaten bahis şirketinin olasılık tahminidir; oran eşleştirme kazanç garanti etmez.
