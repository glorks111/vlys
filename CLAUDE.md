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
- Karakter: sarı saçlı, şapkasız, çantasız kaşif. Ekran boyutuna göre büyüklük (dik ekranda devleşmemeli).
- Düşmanlar basit şekil değil yaratık olmalı (yarasa, örümcek, balçık, böcek, mantar, akrep...).
- Joystick ekranın her yerinde, dokunulan yerde belirir.
- Silah sayısı fazla olmalı (şu an 17 aile × 4 tier), dalga sayısı fazla (30), karakter sayısı fazla (10).
- Her dalga sonunda seçenek: özellik (stat) seçimi + silah/eşya seçimi (mağaza). Run başında silah seçimi.
- Her dalgada oyun bir tık daha zorlaşmalı (can, hasar, hız, yoğunluk artışı — wave_config.tres).
- Görsel değişikliklerden sonra CI ekran görüntülerini (screens/*.png, gh-pages) kontrol et.
