# Uygulama İçi Satın Almalar (Google Play)

Kod: `src/meta/products.gd` (katalog + ödül), `src/ads/play_billing.gd` (Play bağlantısı), `src/meta/season_pass.gd`,
`src/meta/cosmetics.gd`. Arayüz: Market > MAĞAZA / KIYAFETLER sekmeleri, ana menü BİLET ve BAŞLANGIÇ PAKETİ butonları,
`src/ui/meta/season_pass_screen.gd`.

## Play Console'da açılacak ürünler
Play Console → uygulama → **Monetize with Play → Products → In-app products → Create product**.
Kimlikler (Product ID) **birebir aynı** yazılmalı; hepsi "In-app product" (abonelik DEĞİL):

| Product ID | Ad (örnek) | Önerilen fiyat (TR) | Tür (kodda) |
|---|---|---|---|
| `remove_ads` | Reklamları Kaldır (+300 elmas) | **₺149,99** (ABD $4,99) | tüketilmez (bir kez) |
| `starter_pack` | Başlangıç Paketi | ₺49,99 | tüketilmez (bir kez) |
| `season_pass` | Sezon Bileti (Premium) | ₺80–100 | tüketilir (her ay yeniden alınır) |
| `gems_200` | 200 Elmas | ₺25 | tüketilir |
| `gems_550` | 550 Elmas | ₺60 | tüketilir |
| `gems_1200` | 1.200 Elmas | ₺120 | tüketilir |
| `gems_3000` | 3.000 Elmas | ₺250 | tüketilir |

Play'de "tüketilir/tüketilmez" ayarı yoktur; bunu kod yönetir (`Products.is_consumable`). Her ürün oluşturulduktan sonra
**Activate** edilmeli. Fiyatlar ülkeye göre ayrı ayarlanabilir; oyun fiyatı Play'den okur.

## Reklamsız fiyatı neden yüksek (2026-12 kararı)
Reklamsız yalnızca zorunlu reklamları kaldırmaz: ödüllü bonuslar (canlanma, run sonu elmas x2, bedava yenileme, boss sandığı
yeni teklif, günlük 3x5 elmas hediye) reklamsız verilir ve +300 elmas gelir. Aktif bir oyuncunun aylar boyunca izleyeceği
reklam geliri bu tek seferlik ödemeyle kapanır; bu yüzden ₺149,99 (sektörde reklamsız + bonus paketleri $3–5 bandı).
Başlangıç Paketi ucuz giriş teklifi olarak kalır (₺49,99), ilk satın almayı kolaylaştırır.

## Notlar
- Satın almalar yalnızca Play'den (dahili/kapalı test kanalı dahil) kurulan sürümde çalışır; Web'de ve elle kurulan APK'da
  butonlar "—" görünür. Test için Play Console → Setup → **License testing** listesine kendi Gmail'ini ekle (ücret alınmaz).
- Google payı: ilk 1 milyon $ için %15 (Play Console → "15% service fee" programına kaydol).
- Aynı satın alma jetonu iki kez ödüllendirilmez (`meta["iap_tokens"]`). Tüketilir ürünler ödül verildikten sonra
  `consumePurchase` ile tüketilir; yarım kalanlar bir sonraki açılışta tamamlanır.
- Sezon Bileti premium'u o ayın sezonu içindir (Season); ay değişince puanlar ve alınmamış ödüller sıfırlanır.
- Kıyafetler yalnızca görseldir; güç veren hiçbir şey doğrudan parayla satılmaz (elmasla alınan geliştirmeler hariç).
- Test argümanları: `--iap-test` (satın alma hemen gerçekleşir, fiyat "TEST"), `--iap-auto=<id>`, `--pass-xp=N`,
  `--pass-premium`, `--pass-test`, `--skin=<id|alt|elite>`, `--all-skins`, `--starter-offer`.
