# Claude için proje kuralları

## Deneme linki — HER ZAMAN
- Kullanıcı her aşamadan / her değişiklikten sonra oyunu deneyebileceği linki ister. Bunu asla unutma.
- Her push'tan sonra `.github/workflows/web-build.yml` çalışır, oyunu Web'e export edip `gh-pages` dalına yayınlar.
- Push sonrası Actions çalışmasının başarılı bittiğini kontrol et (`gh api repos/buraktozar5/Vlys/actions/runs?per_page=1`),
  başarısızsa logdaki hatayı düzelt, sonra yanıtının sonunda linki ver:
  **https://buraktozar5.github.io/Vlys/**
- Web export tek iş parçacıklı (thread_support=false) yapılır; GitHub Pages COOP/COEP başlığı vermediği için gerekli.

## Proje
- Godot 4.5+, GDScript, Android hedefli 2D arena roguelite. Mimari için README.md'ye bak.
- Kullanıcı Türkçe konuşuyor; yanıtlar Türkçe.
- Aşama aşama ilerlenir; her aşamanın sonunda kullanıcının onayı beklenir.
- Geliştirme dalı: `ccr-397786e5-75z512`.

## Kullanıcının kalıcı istekleri (UNUTMA)
- Tema: ZOMBİ KIYAMETİ. Tasarım dokümanı: docs/TASARIM.md (onaylı kararlar orada).
- Karakterler: 5 hayatta kalan (Kasap, Mühendis, Eski Asker, Kurye, Sahra Doktoru). Eski 10 karakter kaldırıldı.
  Ekran boyutuna göre büyüklük (dik ekranda devleşmemeli).
- Düşmanlar zombi türleri (koşan, sürünen, kokuşmuş, asit tüküren, zırhlı, patlayan şişko, dev zombi).
- Arena: koyu asfalt (#1e2024-#26292e), çatlak/şerit/moloz/leke, paslı barikat + beton blok + dikenli tel sınır.
- Joystick ekranın her yerinde, dokunulan yerde belirir.
- Run 20 dalga + 20. dalga sonunda isteğe bağlı Sonsuz Mod. Her dalgada oyun bir tık zorlaşır (wave_config.tres).
- Silah sayısı fazla olmalı (yakın + ateşli), 4 tier, birleştirme.
- Her dalga sonunda: özellik (stat) seçimi + mağaza (silah/eşya). Run başında başlangıç silahı seçimi.
- Tehlike Kademeleri 0-5 bitti (data/danger, src/data_types/danger, src/hazards). Başarımlar/kilitler bitti (Achievements autoload; test için Başarımlar ekranında 'tüm kilitleri aç'). Sıradaki: Boss'lar (docs/TASARIM.md).
- Görsel değişikliklerden sonra CI ekran görüntülerini (screens/*.png, gh-pages) kontrol et.
