# Oyunu Reklamla Tanıtma (başka uygulamalarda Deadwave reklamı)

Amaç: insanlar başka uygulamaları kullanırken araya **Deadwave reklamı** girsin, tıklayan Play Store'a gidip oyunu kursun.
Bunun en kolay yolu **Google Ads → Uygulama kampanyası (App campaign)**: tek kampanya; reklamları AdMob'daki
binlerce uygulamada, YouTube'da, Google Play'de ve Arama'da gösterir.

## Hazır reklam malzemeleri
| Malzeme | Nerede | Ne işe yarar |
|---|---|---|
| **Oynanabilir reklam** (HTML5, ~30 sn mini oyun) | Deneme: https://glorks111.github.io/vlys/playable/ · Google Ads dosyası: https://glorks111.github.io/vlys/deadwave_playable_google.zip · Diğer ağlar (MRAID): https://glorks111.github.io/vlys/deadwave_playable_mraid.html | Reklamda oyun oynanır: sürükle, zombileri vur, güç seç, dev zombi; sonda "ŞİMDİ OYNA" → Play Store |
| **Video reklamlar** (TR + EN) | Claude'un gönderdiği dosyalar: `Deadwave_Ad_TR_15s_9x16/16x9/1x1.mp4`, `..._30s_...`, aynıları `EN` | 15 sn (kısa, en çok gösterilen) ve 30 sn; dikey 9:16, yatay 16:9, kare 1:1 |

Oynanabilir reklam kaynak kodu: `marketing/playable/index.html`; paketleme: `tools/build_playable.py` (CI her push'ta yapar).
Mağaza bağlantısı: `https://play.google.com/store/apps/details?id=com.deadwave.zombiearena`.

## Önce şartlar
1. Oyun Google Play'de **herkese açık (Üretim / Production)** yayında olmalı. Dahili/kapalı testteki uygulama reklamla tanıtılamaz.
2. Bir Google Ads hesabı: https://ads.google.com (Play Console'daki Google hesabınla aç; ödeme bilgisi orada istenir, bana değil).
3. (Önerilir) Google Ads → Araçlar → **Bağlı hesaplar → Google Play**: Play Console'u bağla (kurulumlar otomatik sayılır).

## Kampanyayı kurmak (adım adım)
1. Google Ads → **+ Yeni kampanya** → Hedef: **Uygulama tanıtımı** → Kampanya alt türü: **Uygulama yüklemeleri**.
2. Platform: **Android** → uygulamayı ara: "Deadwave" (veya paket adı `com.deadwave.zombiearena`).
3. Konum: başlangıçta **Türkiye** (ucuz ve hızlı öğrenir). İyi gidince Azerbaycan, Almanya, Brezilya, Endonezya gibi ülkeler eklenir.
   Dil: Türkçe (+ İngilizce).
4. Bütçe: günde **₺150–300** ile başla. Teklif: "Yüklemeler" → hedef yükleme başına maliyet (tCPI) ilk hafta boş bırakılabilir;
   Google önce öğrenir (ilk 5–7 gün sonuçlara dokunma).
5. **Reklam öğeleri** (Asset group):
   - **Başlıklar** (en fazla 30 karakter, 5 adet):
     - Zombi Sürüsünden Kurtul!
     - 13 Karakter, 40 Silah
     - Sonsuz Modda Hayatta Kal
     - Dev Boss'ları Yen
     - Ücretsiz Zombi Arenası
   - **Açıklamalar** (en fazla 90 karakter, 5 adet):
     - Sürükle, nişan alma: silahların kendiliğinden ateş eder. Ne kadar dayanabilirsin?
     - Her dalgada yeni silah ve güç seç, silahları birleştir, evrimleştir!
     - 20 dalgayı bitir, sonra Sonsuz Mod: dünya sıralamasında zirveye tırman.
     - Kasap, Madenci, Avcı, Boksör... Her mesleğin kendi silahı var.
     - Her ay yeni sezon, sezon bileti ve özel kıyafetler. Hemen ücretsiz oyna!
   - **Videolar**: videoları önce YouTube'a **Liste dışı (Unlisted)** olarak yükle, bağlantılarını buraya ekle.
     Üç formatın (dikey, yatay, kare) hepsini ekle: Google her yere uygun olanı seçer.
   - **HTML5 (oynanabilir)**: "HTML5" öğesi ekle → `deadwave_playable_google.zip` dosyasını yükle.
     Bu seçenek hesabında görünmüyorsa (bazı yeni hesaplarda kapalıdır) şimdilik video + görselle başla; sonra yeniden bak.
   - **Görseller**: oyun ekran görüntüleri (1200×628 yatay, 1200×1200 kare). Play Store görsellerini kullanabilirsin.
6. Kaydet → Google incelemesi (genelde 1 gün) → reklamlar başlar.

## Takip
- İlk hafta: **yükleme başına maliyet (CPI)** ve **yükleme sayısı**. Türkiye'de oyunlarda CPI genelde düşüktür.
- Google Ads → Öğeler raporu: "Düşük" puanlı video/başlığı değiştir, "En iyi"leri koru.
- Oyun içi gelir (reklam + satın alma) bir oyuncu başına CPI'dan büyükse bütçeyi artır.

## Diğer reklam ağları (sonra)
Unity Ads, AppLovin, ironSource, Mintegral gibi ağlar oynanabilir reklamı çok kullanır. Hepsi MRAID'li tek HTML dosyası ister:
`deadwave_playable_mraid.html`. Bu ağlarda genelde daha yüksek en düşük bütçe istenir; önce Google Ads ile başla.

## Güvenlik notu
Ödeme / vergi bilgileri yalnızca Google Ads ve Play Console'a girilir, kimseyle paylaşılmaz.
Kendi oyununda kendi reklamlarına tıklama (AdMob hesabın kapanabilir).
