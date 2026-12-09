# Vlys (çalışma adı)

Godot 4.5+ (GDScript) ile Android için 2D arena hayatta kalma / roguelite oyunu.
Yatay ekran, tek parmakla oynanış, 20 dalga + Sonsuz Mod.

## Aşamalar
- [x] 1. Proje klasör yapısı ve sahne mimarisi
- [x] 2. Oyuncu hareketi, joystick ve kamera
- [x] 3. Silah sistemi
- [x] 4. Düşmanlar ve dalga yöneticisi
- [x] 5. Malzeme, XP ve level-up ekranı
- [x] 6. Mağaza sistemi (+17 silah ailesi, 30 eşya, 10 karakter, 30 dalga, dalga ödülü)
- [ ] 7. Boss'lar
- [ ] 8. Menüler, kayıt ve meta ilerleme
- [ ] 9. Reklam ve satın alma entegrasyonu
- [ ] 10. Optimizasyon ve Android export

## Klasör yapısı

```
project.godot              Proje ayarları (yatay ekran, 1280x720 taban, Compatibility renderer, autoload'lar)
icon.svg
addons/                    AdMob / Billing eklentileri (Aşama 9)
assets/
  sprites/ fonts/ audio/   Görsel ve sesler (şimdilik boş, yer tutucu şekiller kullanılıyor)
  shaders/hit_flash.gdshader  Sprite'lara geçince beyaz yanıp sönme
  ui/main_theme.tres       Genel UI teması (kalın çizgili butonlar, dış çizgili yazılar)
data/                      TÜM denge verisi (.tres) — koda dokunmadan Inspector'dan düzenlenir
  enemies/spawn_table.tres     Hangi düşman hangi dalgadan itibaren, hangi ağırlıkla çıkar + elit dalgaları
  difficulty/wave_config.tres  Dalga süresi, düşman yoğunluğu, can/hasar artış formülü, 4 zorluk, XP eğrisi
  weapons/ items/ characters/ enemies/
localization/strings.csv   Türkçe + İngilizce çeviriler
src/
  autoload/                Global servisler (singleton)
    events.gd              Sinyal otobüsü
    settings.gd            Ses, titreşim, ekran sarsıntısı, dil
    save_manager.gd        meta.json (kalıcı) + run.json (devam eden run)
    run_state.gd           Devam eden run'ın verisi (dalga, malzeme, XP, silahlar, eşyalar)
    pool_manager.gd        Object pooling
    audio_manager.gd       SFX ses havuzu + müzik
    scene_router.gd        Kararmalı sahne geçişleri
  core/                    Yeniden kullanılabilir yardımcılar
    game_const.gd          Sabitler: sahne yolları, fizik katmanları, renkler, stat anahtarları
    entity_visual.gd       Tüm görsellerin ortak arayüzü (flash, yön, yürüme)
    placeholder_shape.gd   Kalın çizgili yer tutucu şekil (ileride Sprite2D ile değiştirilir)
    safe_area_margin.gd    Çentik / güvenli alan uyumlu kapsayıcı
  data_types/              Resource sınıfları
    stat_block.gd  weapon_data.gd  item_data.gd  character_data.gd
    enemy_data.gd  difficulty_data.gd  wave_config.gd
  game/game.tscn|gd        Oyun sahnesi + run durum makinesi
  game/arena/arena.gd      Kare arena, duvarlar, doğma noktası hesapları
  player/                  Oyuncu + adventurer_visual.gd (sarı saçlı kaşif çizimi)
  game/camera/             Yumuşak takip kamerası + ekran sarsıntısı
  ui/joystick/             Dinamik sanal joystick
  wave/wave_manager.gd     Dalga zamanlayıcısı + geçici test düşmanları
  weapons/                 weapon.gd (nişan + saldırı), weapon_ring.gd, projectile.gd, weapon_db.gd
  combat/                  combat.gd (hedef bulma, alan sorguları, hasar), hit_info.gd
  enemies/                 enemy.gd (Area2D, Enemy.active listesi)
  fx/                      hasar sayıları, patlama efekti (havuzlu)
  ui/                      main_menu, hud, pause_menu, intermission, joystick
```

## Sahne ağacı (game.tscn)

```
Game (Node2D, game.gd)            run akışı: WAVE → INTERMISSION → (LEVEL_UP → SHOP) → WAVE
├─ World
│  ├─ Arena                       zemin + duvarlar
│  ├─ Pickups                     malzemeler (havuzlu)
│  ├─ Actors (y-sort)
│  │  ├─ Enemies (y-sort)         düşmanlar (havuzlu)
│  │  └─ Player
│  ├─ Projectiles                 mermiler (havuzlu)
│  └─ Effects                     parçacıklar, hasar sayıları (havuzlu)
├─ Camera
├─ WaveManager
└─ UI (CanvasLayer)
   ├─ HUD
   ├─ IntermissionPanel           (oyun sonu mesajı)
   ├─ LevelUpScreen / ShopScreen  (dalga arası: stat seçimleri -> mağaza)
   └─ PauseMenu                   process_mode = Always
```

## Fizik katmanları
| # | Ad | Kullanım |
|---|----|----------|
| 1 | world | Arena duvarları |
| 2 | player | Oyuncu gövdesi |
| 3 | enemy | Düşman gövdeleri |
| 4 | player_hitbox | Oyuncu mermileri / yakın dövüş vuruşları |
| 5 | enemy_hitbox | Düşman mermileri / temas hasarı |
| 6 | pickup | Malzemeler |

## Mimari kurallar
1. **Veri koddan ayrı:** Denge değerleri `data/` altındaki `.tres` dosyalarında.
2. **Gevşek bağlılık:** Sistemler `Events` sinyalleriyle haberleşir; HUD oyun mantığını bilmez.
3. **Havuzlama:** Sık oluşan nesneler `Pools.spawn()` / `Pools.despawn()` ile yönetilir, `queue_free()` kullanılmaz.
4. **Görsel değiştirilebilir:** Varlıkların görünümü `Visual` düğümünde; `set_flash()`, `hit_flash()`, `set_facing()` arayüzünü koruyan bir Sprite2D ile değiştirilebilir.
5. **Kayıt:** Run her dalga sonunda `user://run.json`'a yazılır; uygulama kapanırsa ana menüdeki "Devam Et" ile sonraki dalgadan sürer.
6. **Metinler:** Ekrandaki tüm yazılar çeviri anahtarıdır (`MENU_PLAY` gibi), `localization/strings.csv` içinde.

## Düşmanlar
| Tür | İlk dalga | Davranış |
|-----|-----------|----------|
| Yarasa (Koşucu) | 1 | Hızlı, zayıf, 3'lü gruplar halinde düz kovalar |
| Balçık (Bölünen) | 3 | Ölünce 2 Balçıkçık'a ayrılır |
| Örümcek (Atıcı) | 4 | Mesafesini korur, parlayıp mor zehir atar |
| Zırhlı Böcek (Tank) | 6 | Yavaş, çok canlı, geri itmeye dirençli |
| Patlayan Mantar (İntiharcı) | 8 | Yaklaşır, 0.7 sn yanıp söner ve patlar |
| Dev Akrep (Elit) | 7, 14, 18 (+ zorluğa bağlı) | Can barlı mini boss: 12'li halka mermi + uyarılı hücum |

Her düşman doğmadan 1 sn önce yerinde kırmızı X belirir. Değerler `data/enemies/*.tres` içinde.

## Malzeme, XP, statlar
- Düşmanlar malzeme düşürür; toplama menziline girince oyuncuya uçar. Malzeme = para + XP.
- Dalga sonunda yerde kalan malzeme "bankaya" gider: sonraki dalgada her toplanan malzeme, banka bitene kadar 2 sayılır.
- Seviye başına +1 Maks Can; her seviye için dalga sonunda 4 seçenekli yükseltme ekranı (`data/upgrades/upgrade_table.tres`).
- Zırh: 15 zırh = %50 hasar azaltma. Kaçınma en fazla %60. Can Yenileme: N puanda her 5/(1+(N-1)×0.45) sn'de 1 can.

## Silah dengesi
`data/weapons/<aile>_<tier>.tres` (9 aile × 4 tier). Inspector'dan hasar, bekleme süresi, menzil, kritik,
geri itme, mermi sayısı/yayılımı, delme, patlama yarıçapı ve fiyat ayarlanır. `next_tier` bir üst tier'ı gösterir.
Hasar = (taban + Yakın/Menzilli Hasar × stat_scaling) × (1 + Hasar%) × karakter çarpanı; kritikte × crit_multiplier.

## Çalıştırma
Godot 4.5+ ile `project.godot` dosyasını açın, F5'e basın. İlk açılışta Godot `strings.csv` dosyasını içe aktarıp
`.translation` dosyalarını üretir (bunu yapana kadar yazılar anahtar olarak görünür).


## Aşama 6 özeti
- **Dalga sonu akışı:** seviye atlamaları + her dalga 1 ücretsiz "Dalga Ödülü" stat seçimi -> Mağaza -> sonraki dalga.
- **Mağaza** (`src/ui/shop/shop_screen.gd`, kurallar `src/shop/shop_logic.gd`, ayarlar `data/shop/shop_config.tres`):
  4 teklif (en az 2 silah), satın al, kilitle (sonraki dalgaya taşınır), artan ücretli yenileme,
  silah sat (%40), aynı iki silahı birleştir; yer yoksa aynı silah alınınca otomatik birleşir. Fiyatlar dalga başına %8 artar.
  Teklif tier/nadirliği dalga ve Şans ile yükselir.
- **Silahlar:** 17 aile × 4 tier (`data/weapons/`). Yakın: bıçak, kılıç, balyoz, mızrak, balta, tırpan, kırbaç.
  Menzilli: tabanca, pompalı, SMG, keskin nişancı, roketatar, yay, arbalet, lazer (ışın), alev makinesi, sihirli asa (güdümlü).
- **Eşyalar:** 30 pasif eşya (`data/items/`, artı/eksi statlar, 4 nadirlik).
- **Karakterler:** 10 karakter (`data/characters/`): Kaşif, Asker, Barbar, Şanslı, Hızlı, Şövalye, Vampir, Mühendis (taret), Büyücü, Kahraman.
  Kilitler meta istatistiklere bağlı; test sürecinde `GameConst.TEST_UNLOCK_ALL = true`.
- **Zorluk:** 30 dalga (`data/difficulty/wave_config.tres`): can, hasar, düşman bütçesi ve artık **hız** da her dalga artar.
- Test argümanları: `--auto` (seçim + mağaza otomatik), `--auto-stats`, `--character=<id>`, `--test-wave=N`, `--god`.

## Fragman (tools/trailer)
60 sn 3D oyun içi sinematik: `cd tools/trailer && npm i && node render.js`.
Çıktı: `build/trailer/deadwave_trailer_16x9.mp4` (YouTube/mağaza) ve `deadwave_trailer_9x16.mp4` (Shorts/Reels/TikTok).
Sahne/zaman çizelgesi `main.js` içindeki `TL` dizisinde; ses oyunun kendi müzik ve efektlerinden miksleniyor.
Kontrol kareleri: `node render.js --format landscape --stills 3,13.6,49`.

- Seslendirme: `tools/trailer/voices/*.wav` (Piper Türkçe TTS ile `tools/trailer/gen_voices.py` üretir; kasap/asker perdesi düşürülmüş). Sesleri değiştirince `node tools/trailer/render.js --film story [--cut short] [--format portrait] --mix-only`; müzik replik sırasında otomatik kısılır.
