# Deadwave: Zombie Arena — Hikâye Tanıtım Videosu (3D çizgi film)

Bu bir **üretim dosyası**: hikâye, sahne sahne görüntü tarifi, yapay zekâ video araçlarına (Kling, Google Veo, Runway, Hailuo,
Sora…) yapıştırılacak İngilizce komutlar, seslendirme metni ve müzik/ses notları. Her sahneyi bir araçta üretip klasörlere
koyduğunda kurgu, yazılar, logo, müzik ve seslendirmeyi ben birleştiririm (ffmpeg ile, 16:9 + 9:16).

- **Süre:** ~70 sn (12 sahne). Mağaza için ayrıca 30 sn kısa kesim.
- **Stil:** yüksek bütçeli animasyon filmi kalitesinde stilize gerçekçi 3D çizgi film; abartılı oranlar, sıcak turuncu sokak lambası ↔ soğuk mavi gece kontrastı,
  sinematik ışık, sığ alan derinliği, hafif film greni. Kan yok denecek kadar az (mağaza yaş sınırı için): yeşil zombi sıvısı.
- **Her komutun sonuna ekle (stil sabiti):**
  `stylized 3D animated film, expressive stylized 3D character design, cinematic lighting, warm orange streetlights against cold blue night, volumetric fog, shallow depth of field, 24fps film look, no text, no logos`
- **Tutarlılık:** Önce aşağıdaki karakter kartlarından her biri için tek bir "karakter referans görseli" üret (görselden video modu varsa
  onu kullan). Sonra her sahnede o görseli referans ver. Karakterler oyundakiyle aynı renklerde.

## Hikâye: "Dalga"

03:17'de şehrin elektriği tek seferde kesilir. Karanlıkta bir uğultu yükselir: ölüler kalkmış, dalga dalga geliyorlar.
Birbirini tanımayan sıradan insanlar — bir kasap, bir mühendis, emekli bir asker, bir kurye, bir sahra doktoru ve diğerleri —
ellerindeki işin aletiyle hayatta kalmaya çalışır. Her biri kendi mesleğinin silahını taşır. Yirmi dalgayı atlatırlarsa
şafak gelecek sanırlar… ama şafak gelmez. Dalga bitmez. Tek soru kalır: **Ne kadar dayanabilirsin?**

## Karakter kartları (referans görseller)

| Karakter | Görünüm (İngilizce komut) |
|---|---|
| Kasap | `burly butcher in a white apron with green stains, rolled sleeves, short dark hair, holding a heavy meat cleaver` |
| Mühendis | `young engineer with orange goggles on forehead, orange work jacket with tool belt, holding a cordless power drill` |
| Eski Asker | `grizzled veteran in olive green army helmet and jacket, stubble, holding an assault rifle and a grenade launcher on his back` |
| Kurye | `fast delivery courier with a red cap and blue jacket, delivery backpack, holding a slingshot` |
| Sahra Doktoru | `field medic in a white coat with round glasses, light blue shirt, holding a syringe gun` |
| Polis | `police officer in navy uniform and peaked cap with gold badge, holding a taser` |
| Kimyager | `chemist with white lab coat and gas mask, green acid tank on back, holding a spray nozzle` |
| Madenci | `stocky miner with yellow hard hat and headlamp, dusty grey jacket, pickaxe and a bundle of dynamite` |
| Avcı | `hunter with a fur trapper hat, olive jacket, red shirt, scoped hunting rifle` |
| Boksör | `boxer with red headband, red tank top, taped hands with brass knuckles` |
| Zombiler | `cartoon zombies with green-grey skin, torn clothes, glowing yellow eyes, slightly comedic but menacing` |
| Kıyamet Lordu (final boss) | `giant mutated zombie titan, three stories tall, bone armor plates, glowing green veins` |

## Sahneler

| # | Süre | Görüntü (Türkçe) | Yapay zekâ komutu (İngilizce, + stil sabiti) | Ses / Yazı |
|---|---|---|---|---|
| 1 | 5 sn | Gece şehir silüeti, saat kulesi 03:17; ışıklar blok blok sönüyor | `aerial shot of a night city skyline, a clock tower showing 3:17, city lights shutting off block by block toward the camera` | Elektrik "pıt" sesleri, derin uğultu. VO: "Saat üçü on yedi geçiyordu…" |
| 2 | 5 sn | Karanlık sokak, rögar kapağı titrer, yerden yeşil parlak gözler açılır | `dark empty street after a blackout, a manhole cover rattles, dozens of glowing yellow eyes open in the darkness` | Hırıltı. VO: "…ve ölüler uyandı." |
| 3 | 6 sn | Kasap dükkânında kepenk kalkar; Kasap satırını tezgâhtan alır, kameraya döner | `a butcher lifts the metal shutter of his shop at night, grabs a heavy meat cleaver from the counter and turns to camera with determination` | Metal kepenk sesi. |
| 4 | 6 sn | Hızlı montaj: Mühendis matkabı çalıştırır, Madenci kafa lambasını yakar, Doktor şırınga tabancasını doldurur, Polis şok tabancasını kontrol eder | `fast montage: an engineer revs a power drill, a miner switches on his headlamp, a medic loads a syringe gun, a police officer sparks a taser` | Her kesmede alet sesi. VO: "Kahraman değillerdi. Sadece işlerini biliyorlardı." |
| 5 | 6 sn | Kavşakta zombi sürüsü koşarak gelir; kamera alçaktan, kalabalık ufku kaplar | `low angle shot of a huge horde of cartoon zombies running down a wide avenue toward camera, overturned cars, burning barrels` | Müzik vuruşu girer. |
| 6 | 6 sn | 10 hayatta kalan sırt sırta daire olur, silahlarını kaldırır; kamera etraflarında 360° döner | `ten survivors stand back to back in a circle in the middle of an intersection, raising their tools as weapons, camera orbits 360 degrees around them` | Müzik yükselir. |
| 7 | 8 sn | Aksiyon montajı: Eski Asker bomba atar ateşler, Kimyager asit püskürtür, Boksör muştayla zombiyi uçurur, Kaykaycı kaykayla savurur, Avcı dürbünle tek atış | `action montage: a veteran fires a grenade launcher, a chemist sprays green acid, a boxer knocks a zombie flying with brass knuckles, a skater swings a skateboard, a hunter takes a scoped shot` | Patlamalar, ritme oturan kesmeler. |
| 8 | 5 sn | Gökyüzünde "DALGA 20" gibi parlayan bir an; ufukta güneş doğacak sanılır, ama ışık yerine dev bir gölge yükselir | `survivors look at the horizon expecting dawn, but instead a colossal shadow rises behind the buildings` | Müzik keser. VO: "Yirmi dalga dediler. Sonra şafak gelecek dediler…" |
| 9 | 6 sn | Kıyamet Lordu binaların arasından çıkar, kükrer; araçlar havaya uçar | `a giant mutated zombie titan emerges between skyscrapers and roars, cars blown into the air by the shockwave` | Dev kükreme. |
| 10 | 7 sn | Hep birlikte saldırı; Madenci dinamiti fırlatır, ağır çekim patlama boss'u devirir | `the survivors charge together, the miner throws a bundle of dynamite in slow motion, massive explosion topples the titan` | Ağır çekim, kalp atışı sesi. |
| 11 | 5 sn | Toz dağılır, nefes alırlar… arkalarındaki sokaktan yeni bir dalga gelir; birbirlerine bakıp sırıtırlar | `dust settles, exhausted survivors catch their breath, then another endless horde appears behind them; they look at each other and smirk, ready again` | VO: "Dalga bitmez." |
| 12 | 5 sn | Siyah ekran → DEADWAVE logosu (oyundaki kan ayı logosu) | (üretme: ben oyunun logosuyla yaparım) | Yazı: "NE KADAR DAYANABİLİRSİN?" · "Yakında Google Play'de" |

## Seslendirme metni (Türkçe, ~45 kelime)

> Saat üçü on yedi geçiyordu… ve ölüler uyandı.
> Kahraman değillerdi. Sadece işlerini biliyorlardı.
> Yirmi dalga dediler. Sonra şafak gelecek dediler…
> Dalga bitmez.
> **Deadwave.** Ne kadar dayanabilirsin?

İngilizce sürüm: *"It was 3:17 when the dead woke up. They weren't heroes — they just knew their jobs. Survive twenty waves,
they said, and dawn will come… The wave never ends. Deadwave. How long can you last?"*

Seslendirme için: kendi sesin, Fiverr/Bionluk seslendirme sanatçısı ya da bir yapay zekâ ses aracı (ElevenLabs vb.).
Müzik: oyunun kendi müziğini (assets/audio/music) kullanırım ya da lisanssız sinematik bir parça seçersin.

## Bana göndereceklerin

1. `sahne_01.mp4` … `sahne_11.mp4` (her biri en az 1080p; araç 16:9 verdiyse dikey kesimi ben yaparım)
2. Seslendirme dosyası (`seslendirme.mp3`), varsa
3. Hangi müziği istediğin

Gerisini (sıralama, geçişler, renk eşitleme, yazılar, logo, ses miksajı, 16:9 + 9:16 + 30 sn kısa sürüm) ben yaparım.

> Not: Araçların çoğu sahne başına 5–10 sn üretir ve ücretli kredi ister; aynı karakteri her sahnede tutarlı tutmak için
> "referans görsel / karakter" özelliğini kullan. Telif nedeniyle komutlara gerçek film/marka adı yazma.
