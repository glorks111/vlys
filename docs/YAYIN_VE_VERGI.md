# Yayın, ödeme ve vergi hatırlatma listesi

Claude: kullanıcı Play Console hesabını açtığını söylediğinde ve oyun para kazanmaya
başladığında bu listeyi kullanıcıya madde madde HATIRLAT. (Genel bilgi; oranlar/sınırlar
her yıl değişir, kesin durumu mali müşavir söyler.)

Hiçbir kimlik, banka, kart, vergi numarası veya şifre Claude'a / repoya yazılmaz;
yalnızca Google / banka / muhasebeci ile paylaşılır.

## 1. Play Console hesabı açılınca
- [ ] Kişisel hesap, 25$ bir kerelik ücret, kimlik doğrulama.
- [ ] Kapalı test: en az 12 test kişisi, 14 gün (yeni kişisel hesap kuralı).
- [ ] Claude: AAB + yayın imzası, gizlilik politikası, mağaza görselleri/metinleri,
      lisanslar ekranı, takma ad küfür filtresi, form cevapları (içerik derecelendirme,
      Veri Güvenliği, hedef kitle, "reklam içerir").
- [ ] Yayın imza anahtarının (upload key) yedeğini 2 ayrı yerde sakla; kaybolursa
      Play Console'dan anahtar sıfırlama istemek gerekir.
- [ ] Ürünleri oluştur (docs/SATIN_ALMA.md).

## 2. Ödeme ayarları (yayından önce/hemen sonra)
- [ ] AdMob > Ödemeler > Vergi bilgileri: **W-8BEN** formunu doldur
      (Türkiye'de yaşayan birey). Doldurulmazsa ABD kaynaklı kazançtan %24-30 kesilir.
- [ ] Play Console ödeme profilinde de vergi bilgisi (W-8BEN) istenirse doldur.
- [ ] Para kazanıp kazanmadığı belli olana kadar banka hesabı ekleme / AdMob'da
      "ödemeyi beklet". (Satın alma satmak için Play banka bilgisi isterse -> önce 4. madde.)

## 3. Kendi reklamına tıklama
- [ ] Kendi oyununda gerçek reklamlara ASLA tıklama (AdMob hesabı kapatılır).

## 4. Para ciddileşince — PARAYI ÇEKMEDEN ÖNCE
- [ ] Mali müşavire git: **GVK 20/B "mobil uygulama geliştiricisi" istisnası** kaydı.
- [ ] Bankada 20/B için **özel hesap** aç; banka gelen paradan %15 stopaj keser.
- [ ] Bu özel hesabı AdMob + Play ödeme profiline ekle, sonra ödemeyi serbest bırak.
- [ ] Yıllık 20/B sınırı (birkaç milyon TL, her yıl güncellenir) aşılırsa beyanname +
      limited şirket / Teknokent / hizmet ihracatı indirimi konuşulur.
- [ ] Kazanç büyüdüyse kaydı AYNI YIL içinde yaptır (geriye dönük ceza + faiz riski).

## 5. Reklam harcaması yaparsan
- [ ] Google Ads / Meta / TikTok faturalarını sakla (şirkete geçince gider yazılır).
- [ ] Kart bilgisi yalnızca o platformların sitelerine girilir.

## 6. Açık eksikler (hesap açılınca hepsini hatırlat)
- [ ] Supabase'de ülke sütunu SQL'ini çalıştır (docs/SIRALAMA.md) — "Ülkem" sıralaması için.
- [ ] AdMob'da uygulama adını "Rotwave: Zombie Arena" yap.
- [ ] Play Console'da uygulamayı paket adı `com.rotwave.zombiearena` ile oluştur (sonradan değişmez).
- [ ] Yayın öncesi 3 eksik: lisanslar ekranı, gizlilik politikası sayfası, takma ad küfür filtresi.
- [ ] Firebase Analytics (oyuncu kalma oranı / gelir ölçümü; reklam kampanyasından önce).
- [ ] İsteğe bağlı: Meta SDK (Instagram/Facebook reklamı verilecekse), TikTok ölçümü.
- [ ] Reklam testi: ilk hafta Google Ads, günde ~₺350-500 (videolar: Rotwave_Ad_*).
