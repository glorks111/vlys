# Vlys — Tekrar Oynanabilirlik Tasarımı (v1.1, onaylandı)

Sayılar projenin mevcut ölçeğine göredir: temel can 15, 15 zırh = %50 hasar azaltma, tabanca 10 hasar / 0,8 sn,
statlar `StatBlock` birimlerinde (yüzde statlarda 10 = %10).

> **Onaylanan kararlar:** 20 dalga + soru sorulmadan Sonsuz Mod (hayatta kal + sıralama) · eski 10 karakter kaldırıldı,
> yerine 5 hayatta kalan · tüm düşmanlar zombi türleri · arena koyu asfalt + barikatlı sınır.
>
> **Durum:** ✅ 20 dalga + Sonsuz Mod · ✅ 5 hayatta kalan + yetenekler · ✅ yeni silahlar + kanama/yanma/yavaşlatma ·
> ✅ zombi türleri · ✅ asfalt arena · ✅ Tehlike Kademeleri 1-8 (data/danger/*.tres + DangerModifier) · ✅ Başarımlar + kilitler (data/achievements, Achievements autoload) · ✅ Boss'lar (5 ana + sonsuz mutantlar, bkz. Boss sistemi)

| Eski düşman | Yeni zombi | Davranış |
|---|---|---|
| runner | Koşan Zombi | düz kovalar |
| splitter | Kokuşmuş Zombi | ölünce 2 Sürünen Zombi'ye ayrılır |
| splitling | Sürünen Zombi | hızlı, küçük |
| shooter | Asit Tüküren | mesafe korur, asit tükürür |
| tank | Zırhlı Zombi | çok canlı, geri itmeye dirençli |
| kamikaze | Patlayan Şişko | yaklaşır, şişer, patlar |
| elite | Dev Zombi (elit) | halka asit + uyarılı hücum |

---

## 1. Hayatta Kalanlar (5 sınıf)

| # | İsim | Konsept | ➕ Artılar | ➖ Eksiler | Başlangıç silahı |
|---|---|---|---|---|---|
| 1 | **Kasap** (`butcher`) | Yakın dövüş, kanatarak iyileşen tank | Yakın hasar ×1,35 · Yakın vuruş **Kanama** (3 sn, 3 hasar/sn) · Kanayan düşman ölünce +1 can (0,5 sn bekleme) · Maks can +5 | Ateşli silah **kullanamaz** · Menzil ×0,7 · Hareket −%5 | Pala |
| 2 | **Mühendis** (`engineer`) | Taret + barikatla alan kontrolü | 10 sn'de **taret** (en fazla 3, hasar 6 + 0,8×Menzilli) · 20 sn'de **barikat** (60 can, 8 sn) · Menzilli hasar +1 | Silah hasarı −%15 · En fazla **4 silah** | İngiliz Anahtarı |
| 3 | **Eski Asker** (`veteran`) | Ateşli silah uzmanı | Menzilli hasar ×1,25 · Ateşlide +%10 saldırı hızı, +%10 kritik · Menzil +40 | Yakın dövüş **kullanamaz** · Hareket −%5 · Kaçınma −%5 | Tabanca veya Pompalı |
| 4 | **Kurye** (`courier`) | Çok hızlı, kırılgan toplayıcı | Hareket +%35 · Kaçınma +%15 · Toplama menzili +%50 · Malzeme +%10 | Maks can ×0,6 · Zırh −3 · En fazla **4 silah** | Beyzbol Sopası |
| 5 | **Sahra Doktoru** (`medic`) | İyileşme/kalkan, uzun soluk | Can yenileme +5 · İyileşme ×1,5 · Dalga başında maks canın %20'si **kalkan** · Can çalma +%3 | Hasar −%20 · Kritik şansı yarıya | Dart Tabancası (1 sn %30 yavaşlatma) |

Yeni silah aileleri — Yakın: Pala, Beyzbol Sopası, İngiliz Anahtarı, Elektrikli Testere, Katana.
Ateşli: Revolver, Dart Tabancası, Çivi Tabancası, Molotof. (Mevcut 17 ailenin üstüne, hepsi 4 tier.)

| Silah | Tür | Hasar | Bekleme | Menzil | Ölçekleme | Özellik | Fiyat (T1) |
|---|---|---|---|---|---|---|---|
| Beyzbol Sopası | Yakın | 12 | 1,0 sn | 160 | %110 Yakın | Geri itme 120 | 20 |
| Pala | Yakın | 9 | 0,7 sn | 170 | %90 Yakın | Kanama | 22 |
| İngiliz Anahtarı | Yakın | 8 | 0,9 sn | 150 | %80 Yakın, %50 Menzilli | Taret hasarı +%10 | 18 |
| Elektrikli Testere | Yakın | 3 | 0,15 sn | 130 | %40 Yakın | Sürekli hasar, Kanama | 40 |
| Katana | Yakın | 14 | 0,9 sn | 200 | %120 Yakın | 160° yay, +%15 kritik | 45 |
| Revolver | Ateşli | 18 | 1,0 sn | 480 | %130 Menzilli | %20 kritik, 1 delme | 32 |
| Dart Tabancası | Ateşli | 6 | 0,6 sn | 450 | %70 Menzilli | Yavaşlatma | 18 |
| Çivi Tabancası | Ateşli | 5 | 0,25 sn | 400 | %60 Menzilli | 2 delme | 34 |
| Molotof | Ateşli | 8 | 1,8 sn | 380 | %80 Menzilli | 90 px yanma alanı, 3 sn | 38 |

Tier çarpanları (mevcut sistem): hasar ×1 / 1,6 / 2,4 / 3,6 · bekleme ×1 / 0,92 / 0,85 / 0,78 · fiyat ×1 / 2 / 3,8 / 7.

Efektler: **Kanama** 3 sn × 3 hasar/sn · **Yanma** 4 sn × 2 hasar/sn · **Yavaşlatma** 1 sn %30 · **Delme** N düşman.

---

## 2. Tehlike Kademeleri (1–8; 0 seçilemez)

- 20. dalga bitince bir sonraki kademe açılır (herhangi bir karakterle).
- Karakter bazında en yüksek kademe rozet olarak kartta görünür.
- Kademeler **birikimlidir**: her kademe öncekilerin mekaniklerini de içerir.
- **Güç dengesi rampası** (2026-12, kullanıcı: "8'e çıkar, güç dengesine göre baştan ayarla"): can/hasar/yoğunluk çarpanının
  etkisi 1. dalgada %55, 8. dalgadan itibaren %100 (`WaveConfig.danger_scaled`). Oyuncu henüz silahsızken yüksek kademe
  anında öldürmez; build oturdukça kademenin tam gücü gelir. Bot ölçümü: rampasız Tehlike 8'de bot 1-2. dalgada ölüyordu.

| Kademe | İsim | Can / Hasar | Yoğunluk | Malzeme | Mağaza | Elmas | Yeni mekanik |
|---|---|---|---|---|---|---|---|
| 1 | Koşucular | +%10 / +%5 | ×1,10 | +%3 | – | ×1,25 | Koşucu hızı **+%20**. Her 4. dalgada **sürü** (8–12 koşucu, tek noktadan). |
| 2 | Asit | +%20 / +%10 | ×1,18 | +%6 | – | ×1,5 | **Asit Tüküren** sık; düştüğü yere asit gölü (3 sn, 0,5 sn'de 2 hasar). |
| 3 | Patlayan Elitler | +%32 / +%17 | ×1,26 | +%9 | – | ×1,75 | 6/12/16'da ek elit; elit ölünce 0,8 sn sonra patlar, normallerin %5'i de. Doğma uyarısı ×0,85. |
| 4 | Gece | +%45 / +%25 | ×1,34 | +%12 | +%5 | ×2 | 11–19 arası tek dalgalar **gece** (420 px ışık). Doğma uyarısı ×0,65. |
| 5 | Kıyamet | +%60 / +%33 | ×1,42 | +%15 | +%10 | ×2,3 | 20. dalgada **çift boss**; ölen zombilerin %8'i yarı canla **yeniden kalkar**. |
| 6 | Mutasyon | +%78 / +%42 | ×1,50 | +%18 | +%10 | ×2,65 | Sıradan zombilerin %12'si **mutant** (mor aura): can ×1,7, hız ×1,12, hasar ×1,2; her zaman +1 malzeme bırakır. |
| 7 | Kuşatma | +%98 / +%52 | ×1,58 | +%21 | +%15 | ×3 | Her dalgada (kalan süre %55 ve %30) **iki yönden** aynı anda sürü (6 + dalga×0,45, en çok 16). Boss'lar %15 hızlı. |
| 8 | Son Gün | +%120 / +%65 | ×1,66 | +%24 | +%20 | ×3,5 | **Tüm iyileşme −%35**; 4. dalgadan sonra ölen zombilerin %8'i zehirli gölet bırakır. |

Malzeme çarpanı yükselen can × yoğunluğu kısmen dengeler (ekonomi tıkanmasın); asıl zorluk (can×yoğunluk/malzeme)
1'de ×1,18, 5'te ×1,98, 8'de ×2,95. Sıralama skoru çarpanı 1 + 0,25 × (kademe − 1) → Tehlike 8'de ×2,75.
Dalga içi artış (can/hasar/hız/yoğunluk) `wave_config.tres` ile korunur.

---

## 3. Başarımlar ve Kilitler (10)

| # | Başarım | Nasıl açılır? | Ödül |
|---|---|---|---|
| 1 | Kasaphane | Tek run'da yakın silahlarla 500 öldürme | Silah: **Elektrikli Testere** |
| 2 | Tetikçi | Sadece ateşli silah taşıyarak 10. dalgayı bitir | Silah: **Revolver** |
| 3 | Dokunulmaz | 5. dalgadan sonra bir dalgayı hasar almadan bitir | Eşya: **Tavşan Ayağı** (Kaçınma +8, Şans +10) |
| 4 | Koleksiyoncu | Tek run'da 6 farklı silah ailesi taşı | Eşya: **Silah Kemeri** (Saldırı hızı +%8) |
| 5 | Usta Demirci | Bir silahı Tier IV'e birleştir | Silah: **Katana** |
| 6 | Hayatta Kalan | 10. dalgaya ulaş | Karakter: **Kurye** |
| 7 | Mucize | Canın 3 veya altındayken bir dalgayı bitir | Karakter: **Sahra Doktoru** |
| 8 | Mimar | Mühendis ile tek run'da taretlerle 300 öldürme | Silah: **Çivi Tabancası** + Eşya: **Takım Çantası** (taret hasarı +%25) |
| 9 | Boss Avcısı | Kademe 0'da 20. dalga boss'unu yen | Silah: **Molotof** (+ Kademe 1 açılır) |
| 10 | Kıyamet Gecesi | Kademe 5'i kazan | Efsanevi eşya: **Kıyamet Tacı** (Hasar +%15, Şans +25, Maks can +10) + altın kostüm |

Başlangıçta açık: Kasap, Mühendis, Eski Asker. Kilitli silah/eşyalar açılana kadar mağazada ve başlangıç seçiminde çıkmaz.

---

## 4. Godot 4 Mimarisi

Mevcut proje zaten Resource tabanlı (`WeaponData`, `CharacterData`, `ItemData`, `WaveConfig`); yeniden yazmak yerine genişletilir.

```
res://
├─ src/
│  ├─ autoload/        events, run_state, save_manager, pools, scene_router …
│  │                   + unlock_manager.gd       (açık karakter/silah/eşya/kademe; meta.json)
│  │                   + achievement_tracker.gd  (Events sinyallerini dinler, sayaçları tutar)
│  ├─ data_types/
│  │  ├─ weapons/      weapon_data.gd, melee_weapon_data.gd, ranged_weapon_data.gd
│  │  ├─ effects/      hit_effect.gd, bleed_effect.gd, burn_effect.gd, slow_effect.gd
│  │  ├─ abilities/    character_ability.gd, turret_ability.gd, barricade_ability.gd,
│  │  │                bleed_heal_ability.gd, wave_shield_ability.gd
│  │  ├─ danger/       danger_level_data.gd, danger_modifier.gd, enemy_speed_mod.gd, add_enemy_mod.gd,
│  │  │                extra_elite_mod.gd, night_mod.gd, double_boss_mod.gd, revive_mod.gd
│  │  ├─ meta/         achievement_data.gd, unlock_reward.gd, registry.gd
│  │  └─ character_data.gd, item_data.gd, enemy_data.gd, stat_block.gd, wave_config.gd …
│  ├─ player/ enemies/ weapons/ combat/ wave/ fx/ pickups/
│  ├─ status/          status_effects.gd (düşman üzerindeki kanama/yanma/yavaşlatma listesi)
│  ├─ hazards/         acid_pool.gd/.tscn, barricade.gd/.tscn, night_overlay.gd/.tscn
│  └─ ui/              character_select/, danger_select/, shop/, level_up/, achievements/, hud/ …
├─ data/
│  ├─ characters/      butcher, engineer, veteran, courier, medic (.tres)
│  ├─ weapons/melee/   machete_1..4, bat_1..4, wrench_1..4, chainsaw_1..4, katana_1..4 …
│  ├─ weapons/ranged/  pistol_1..4, shotgun_1..4, revolver_1..4, nailgun_1..4, molotov_1..4 …
│  ├─ items/  enemies/  danger/danger_0..5.tres  achievements/a01..a10.tres
│  └─ registry.tres    tüm listelerin tek kataloğu
└─ localization/strings.csv
```

### Resource modülerliği

**Silah** — ortak taban + yakın/ateşli alt sınıf + takılabilir efektler:
```gdscript
class_name WeaponData extends Resource          # id, family, tier, base_damage, cooldown, attack_range,
@export var effects: Array[HitEffect] = []      # crit, price, next_tier, stat_scaling …
class_name MeleeWeaponData extends WeaponData   # style (STAB/SWING/SMASH/THRUST/SAW), arc_degrees, knockback
class_name RangedWeaponData extends WeaponData  # projectile_scene, count, spread, pierce, speed, aoe_radius
class_name HitEffect extends Resource
func apply(enemy: Enemy, hit: HitInfo) -> void: pass   # BleedEffect, BurnEffect, SlowEffect
```

**Karakter** — stat/kurallar + takılabilir yetenekler:
```gdscript
class_name CharacterData extends Resource
@export var stat_modifiers: StatBlock
@export var max_hp_multiplier := 1.0
@export var melee_damage_multiplier := 1.0
@export var ranged_damage_multiplier := 1.0
@export var can_use_melee := true
@export var can_use_ranged := true
@export var max_weapon_slots := 6
@export var starting_weapon_options: PackedStringArray
@export var abilities: Array[CharacterAbility] = []
class_name CharacterAbility extends Resource
func on_run_start(player) -> void: pass
func tick(player, delta: float) -> void: pass
func on_enemy_killed(player, enemy) -> void: pass
func on_wave_start(player) -> void: pass
```

**Eşya** — `ItemData { rarity, price, stats: StatBlock, max_count, tags, unlock_id }`.
Özel eşyalar (Takım Çantası) `tags` ile ("turret_damage") okunur.

**Tehlike kademesi** — çarpanlar + birikimli modifier listesi:
```gdscript
class_name DangerLevelData extends Resource
@export var level := 0
@export var hp_mult := 1.0
@export var dmg_mult := 1.0
@export var budget_mult := 1.0
@export var material_mult := 1.0
@export var modifiers: Array[DangerModifier] = []
class_name DangerModifier extends Resource
func on_wave_start(wm: WaveManager, wave: int) -> void: pass
func modify_enemy(enemy: Enemy, data: EnemyData) -> void: pass
func on_enemy_died(enemy: Enemy) -> void: pass
```

**Başarım** — veri odaklı koşul + ödül listesi:
```gdscript
class_name AchievementData extends Resource
enum Scope { RUN, LIFETIME }
@export var id: StringName
@export var stat_key: StringName      # melee_kills, turret_kills, max_tier, wave_reached, distinct_families …
@export var threshold := 1
@export var scope := Scope.RUN
@export var character_filter: StringName = &""
@export var rewards: Array[UnlockReward] = []
class_name UnlockReward extends Resource
enum Type { CHARACTER, WEAPON, ITEM, DANGER }
@export var type := Type.WEAPON
@export var id: StringName
```

- `AchievementTracker` sayaçları `Events` sinyallerinden besler, eşik aşılınca `UnlockManager.unlock(reward)` çağırır.
- `ShopLogic` ve karakter seçimi yalnızca `UnlockManager.is_unlocked(id)` olanları gösterir.
- Katalog `registry.tres` tek Resource'tur, çünkü dışa aktarılmış Android/Web sürümünde klasör tarama
  `.remap` dosyaları yüzünden güvenilmez.

### Kodlama sırası
1. Silah alt sınıfları + efekt sistemi + yeni silahlar
2. 5 hayatta kalan + yetenekler (barikat, kalkan, kanama-iyileşme)
3. Tehlike kademeleri + Asit Tüküren, Patlayan Elit + gece katmanı + kademe seçim ekranı
4. Başarım/kilit sistemi + başarım ekranı
5. Boss'lar + Kademe 5 çift boss

## Dalga süreleri (onaylı)
| Dalga | Süre | Doğma sıklığı çarpanı | Malzeme çarpanı |
|---|---|---|---|
| 1-5 | 30 sn | ×1,0 | ×1,10 |
| 6-10 | 40 sn | ×1,2 | ×1,12 |
| 11-15 | 50 sn | ×1,1 | ×1,08 |
| 16-19 | 60 sn | ×1,0 | ×1,0 |
| 20 (final) | 75 sn | ×0,85 | ×1,0 |
| Sonsuz (21+) | 60 sn | ×1,0 | ×1,0 |

Değerler `data/difficulty/wave_config.tres` içinde (bracket_* alanları).

## Zorluk eğrisi (denge kuralları — data/difficulty/wave_config.tres)
İki katman: **sabit eğri** (dalga d ile büyüyen taban) + **Yönetmen** (oyuncunun o anki performansına göre ayar).
Sayılar CI'daki denge botuyla ölçülür (.github/workflows/balance.yml: 4 oyun tarzı × 3 karakter, ölümsüzlük yok).

**Sabit eğri**
- Zombi canı ×(1 + 0.22(d-1) + 0.07(d-1)²) (d7 ×3.8, d10 ×8.6, d20 ×30); hasar ×(1 + 0.1(d-1)); hız +%2,5/dalga (en çok ×1.6).
- Doğma hızı 1.2 + 0.7(d-1) zombi/sn; bir kısmı oyuncunun çevresinde (420-650 px, X uyarılı) doğar: %10 + %2.5/dalga, en çok %55.
- Temas hasarı (Brotato tarzı, kullanıcı isteği: "3'lü grup çarpınca 3 hasar"): her zombi ~1 sn'de bir vurur; her vuruştan sonra
  kısa dokunulmazlık `max(0.15, 0.32 − 0.009(d-1))` sn — aynı anda çarpan grup tek vuruşa inmez, art arda vurur.
  Dokunulmazlıkta engellenen zombi kendi aralığını harcamaz, hemen sonra vurur.
- Kalabalık sınırı (emniyet): saniyede en fazla `1.2 + 0.3(d-1)` temas vuruşu (d1 1.2, d10 3.9, d20 6.9), ani darbe hakkı 3
  (grup çarpınca 3 vuruş hemen geçer; uzun süre sarılı kalınca sınır devreye girer).
- Taban can 15 (+1/seviye, karakter çarpanıyla). Bot: dolaşan akıllı bot eski sistemle aynı yere kadar gider; tamamen
  kıpırdamayan bot 1. dalgada ölür (sarılmak artık cezalı).
- Ekonomi: sıradan zombinin malzeme düşürme ihtimali %100 − %6/dalga, en az %12. XP bundan bağımsız (seviye hızı sabit),
  para geç dalgada kıt: her şeyi alıp yenilemek mümkün değil. Mağaza fiyatı ×(1 + 0.1(d-1)); yerde kalan malzeme bankaya.
- Yenileme karesel artar: seviye (3 + 0.8d)(n+1)², mağaza taban (2 + 0.75d) + adım (2 + 0.5d) × (n + n²/2).
- Denge düzeltmesi (oyuncu geri bildirimi: "d12'de ölümsüzüm, boss 5 sn'de ölüyor, sürekli yenileyip istediğimi alıyorum"):
  malzeme düşme ihtimali −%7,5/dalga (en az %10), mağaza fiyatı +%13/dalga; 4. dalga boss sandığı silahı Tier II
  (Tier III 8. dalgadan sonra); öldürme başına öfke ÷(1 + 0.15(d-1)); Yönetmen baskısı en fazla +%120.
- Savunma sınırları: can çalma %25 ve en fazla 0.3 sn'de 1 can; kaçınma %40; darbe sonrası dokunulmazlık dalgayla 0.32 → 0.15 sn.

**Yönetmen (src/wave/director.gd)** — sabit sayılar tek başına iki uçtaki oyuncuyu dengeleyemez
(zayıf başlangıçla orta dalgada boğulan vs. build'i oturup geç dalgada ölümsüz gezen).
- Ölçer: yumuşatılmış can oranı (6 sn) + zombilerin doğduktan sonra kaç saniyede öldüğü (~25 öldürmelik ortalama).
- Üstünlük = 0.65 × can puanı + 0.35 × hız puanı (can %55 altıysa yalnız "zorlanıyor" sayılır).
- Yoğunluk 0.7 – 1.8: ezen oyuncuya yeni zombi canı ve (az) doğma hızı artar; zorlanana %30'a kadar nefes.
  Yükselirken yavaş (0.03/sn), düşerken hızlı (0.08/sn); her dalga başında 1'e doğru %40 toparlanır.
- İlk dalgalarda yukarı ayar kapalı, 8. dalgaya kadar kademeli açılır (yeni oyuncu cezalanmaz).
- Doğma artışı malzeme düşme ihtimaliyle dengelenir: daha çok zombi daha çok para (kartopu) demek değil.

## Boss sistemi (src/enemies/bosses, data/enemies/boss_*.tres)

**Akış:** boss dalgaları (4, 8, 12, 16, 20; Sonsuz Mod'da 25, 30, 35...) iki aşamalıdır:
1. **Normal aşama:** dalga süresi normal işler, normal zombiler normal hızla gelir.
2. **Boss aşaması:** süre bitince sahadaki normal zombiler temizlenir, "BOSS GELİYOR!" uyarısıyla boss(lar) doğar, geri sayım
   **durur** ve HUD'da süre yerine "BOSS'U YOK ET" yazar; dalga yalnızca boss(lar) ölünce biter.
   - 4 ve 8. dalga (`boss_easy_waves`): boss aşamasında çok az zombi (doğma ×0,15, en fazla 6 canlı, sürü yok) — oyuncu henüz zayıf.
   - Diğer boss dalgaları: normal zombiler normal hızla gelmeye devam eder (tavan 26 + 2,5 × dalga).
Boss ölünce 2 sn kutlama (oyuncu dokunulmaz), düştüğü yerde altın **Boss Sandığı** belirip oyuncuya uçar. Dalga arasında
(marketten önce) sandık ekranı açılır: 3 teklif, biri **ücretsiz** (eşya: epik/efsanevi; silah: Tier III, 12. dalgadan sonra
efsanevi şansıyla Tier IV). Her saldırıdan **1 sn önce** yerde kırmızı uyarı alanı; ekranın üstünde büyük boss can barı.

| Dalga | Boss | Hız | Mekanik |
|---|---|---|---|
| 4 | Zırhlı İtfaiyeci | orta | Kırmızı şerit → duvara kadar hücum, çarpınca 1,5 sn sersem (%35 fazla hasar alır). Yakındaysa balta savurma. %50: ikili hücum + enkaz halkası. |
| 8 | Asit Kusan Mutant | yavaş | 5 asit bombası (düşeceği yerler 1 sn önceden), 5 sn zehir gölü + 3 koşan zombi. Uyarılı asit yelpazesi. %50: geniş alan, ayak izinde asit. |
| 12 | Kasap Şefi | hızlı | 3 yöne bumerang satır (dönüşte de keser). Yakındaysa uyarılı doğrama. %50: kırmızı parlar, hız +%30, art arda iki atış. |
| 16 | Nekro-Parazit | orta | 6 dönen kemik mermileri engeller (6 isabette kırılır, 7 sn'de geri gelir; yakın dövüş/patlama geçer). 6 sn'de bir uyarılı patlayan şişko çağırır. Kemik dikeni halkası. |
| 20 | Kıyamet Lordu | yüksek | Önceki boss'ların karışımı: sıçrayıp şok dalgası, 360° mermi + asit gölleri, hücum, satırlar. Tehlike 4-5: %50'de klonunu çağırır (%40 can). |

**Sonsuz Mod (25, 30, 35...):** sıra Kovan Titanı → İtfaiyeci → Gölge İkizler → Asit Kusan → Çürümüş Tank → Kasap Şefi →
Nekro-Parazit → Kıyamet Lordu, sonra tekrar (ikinci turdan itibaren mutant adlarıyla: Sürü Kovanı, Alev İtfaiyeci, Gece İkizi, Veba
Fıskiyesi, Veba Tankı, Kanlı Şef, Kemik Kraliçe, Kıyamet İkizi). Yalnızca sonsuzda çıkan 3 boss:

| Boss | Hız | Mekanik |
|---|---|---|
| Kovan Titanı | çok yavaş | 7 sn'de bir uyarılı 5-7 koşan zombi döker; canının her %25'inde yarılıp köpek sürüsü saçar; uyarılı kovan patlaması (asit halkası + asit gölleri). %50: daha sık, çift halka. |
| Gölge İkizler | hızlı | Hep ikili (%55 can). Oyuncunun yanında 0,8 sn mor uyarı → ışınlanıp pençe; 5'li ok yelpazesi. Biri ölünce diğeri öfkelenir. |
| Çürümüş Tank | yavaş | Zırh: %45 az hasar alır; top atışından sonra namlu tüterken 1,6 sn **%40 fazla** hasar alır (vurma fırsatı). Uyarılı top atışları (oyuncunun yeri + çevresi), kısa ezme hücumu. |

Mutasyon sayısı katlanır (1, 1, 2, 2, 3...) ve her biri **görünür**: *Hızlı* (+%25 hız, -%25 bekleme; kırmızı hız izi),
*Zehirli* (asit gölü izi; yeşil hale + kabarcıklar), *Kemik Zırhlı* (4 kemik kalkan + 7 sn'de bir 3 bumerang kemik fırlatır),
*Yenilenen* (%0,3/sn can; yeşil artı nabzı), *Kan Öfkeli* (%50'de +%30 hız; alevler, yarı canın altında büyür).
Her 4. sonsuz boss **ikili** gelir (40, 60...: iki farklı boss, %65 can).
- Can artık zombilerle aynı büyür: × endless_growth^(dalga-20) (×1,1/dalga; 25'te ×1,61, 30'da ×2,59...).
- Güçlü dizilişe karşı can çarpanı tavanı sonsuzda her boss'ta +0,15 gevşer (1,4 → en çok 2,5).
- Boss'lar her tam turda (8 boss) %12 büyür (en çok ×1,45).

**Gerçek hasar tabanı:** boss dalgasının normal aşamasında oyuncunun zombilere saniyede verdiği gerçek hasar ölçülür;
boss canı en az ölçülen × 0,4 × boss_ttk (silah verisi tahmini alan hasarını ~5 kat küçümsüyordu). Diziliş çarpanı üssü 0,75, tavan ×3.

**Dinamik can (WaveConfig.boss_hp):** can = E(d) × diziliş çarpanı × hedef savaş süresi (`boss_ttk`: 35/42/48/38/50 sn; Nekro-Parazit ve Kıyamet Lordu'nun kalkan/çağırma/klon mekanikleri savaşı zaten uzattığı için düşük; bot ölçümü: 59/45/64/~100/~125 sn) × tehlike can çarpanı.
- E(d) = boss'a fiilen vurulan ortalama DPS = 0,62 × d^2,8 (d4 30, d8 209, d12 651, d16 1459, d20 2719). Denge botunun boss
  savaşı ölçümünden (can / süre): alan hasarı, yanma/kanama, Tier IV güçleri, taretler dahil.
- Diziliş çarpanı = (oyuncunun silahlarından hesaplanan etkin DPS / o dalgadaki tipik değer 1,88 × d^2,17)^0,4, ×0,75–×1,4.
  Etkin DPS = Σ silah DPS'i (kritik ortalamalı) × isabet payı (menzilli %35, yakın dövüş %18).
- Boss dalgası süresiz olduğu için normal zombi tavanı: 26 + 2,5 × dalga (birikip oyuncuyu boğmasın).
- Ölçüm: denge botu `[Denge] boss` satırları (süre, can, savaşta alınan hasar). Bot uyarı alanlarından kaçar (insan gibi).

## Sonsuz Mod: hayatta kal + sıralama (Megabonk tarzı)
20. dalganın boss'u ölünce galibiyet kaydedilir ve **soru sorulmadan** oyun devam eder: 21. dalga ekranda büyük
"HAYATTA KAL!" yazısıyla başlar (her 10 dalgada bir "Dalga n · Devam et!"). Run yalnızca oyuncu ölünce biter; skoru sıralamaya girer.

**Zombi zorlaşması (wave_config.tres > Sonsuz Mod):** can/hasar zaten ×1,1/dalga katlanır; ayrıca 20'den sonra
- doğma hızı tavanı +0,4/dalga (14 → en çok 24; canlı zombi tavanı performans için 230'da sabit),
- grup büyüklüğü +%3/dalga (tavan 14 → 22), sürü +1,2/dalga (tavan 30 → 50),
- hız tavanı ×1,6'dan +0,02/dalga ×2,0'a kadar,
- zırhlı / kalkanlı / şişko / kazıcı / kokuşmuş ağırlığı +%8/dalga (en çok ×3), elit her tek dalgada ve sayısı 1 + (d-20)/6.
- **Sonsuz lanetler** (src/wave/endless_curse.gd) her 5 dalgada bir eklenir ve birikir: 25 *Asitli kan* (ölen zombi %15 asit gölü),
  30 *Yenilenen ölüler* (zombiler %1,5/sn can yeniler), 35 *Durmayan atılmalar* (atılma bekleme ×0,55), 40 *Yeniden kalkanlar*
  (%10 yarı canla kalkar), 45 *Patlayan cesetler* (%7 ölüm patlaması). Eklenince "SONSUZ LANET: ..." duyurusu.

**Sıralama (src/meta/leaderboard.gd, ekran: Ana menü > SIRALAMA):**
skor = (dalga × 1000 + öldürme + boss × 2500 + 20'den sonraki her dalga × 2000) × (1 + 0,25 × (tehlike − 1)).
Yerel liste en iyi 100 run (ad, karakter, tehlike, dalga, öldürme, boss, skor); karakter filtresi; oyuncu adı değiştirilebilir.
Run sonu panelinde skor + sıra + "YENİ REKOR". **Dünya** sekmesi isteğe bağlı çevrimiçi tablo (Supabase): kurulum docs/SIRALAMA.md;
ayar boşsa kapalıdır, gönderilemeyen skorlar kuyrukta bekler.

**Kararlılık:** sprite atlası (SpriteBaker) dolunca sıfırlanır; sonsuzdaki çok sayıda renk/boy varyantıyla sıfırlama kendini aynı karede
tekrar tetikleyip oyunu kilitleyebiliyordu (boss sonrası siyah ekran). Artık iki sıfırlama arası en az 2 sn; arada taşan zombi geçici
olarak aynı türün hücresini kullanır ve 2 sn sonra yeniden dener. CI duman testi 12 sonsuz akışı gerçek arayüzle (`--ui-auto`) geçer.

## Kalabalık baskısı (kaçarak zombilerin arasından cezasız geçilmesin)
Denge botu ölçümü: sürekli dolaşan akıllı bot eski sürümde 20 dalgayı canı neredeyse hiç %90'ın altına inmeden bitiriyordu.
- **Gövde engeli:** kapalı (`body_block` 0) — oyuncu isteğiyle zombilerin içinden geçilebilir.
- **Tutunma:** oyuncuya değen her zombi onu %4 yavaşlatır (en çok %30): içinden geçilir ama kalabalıkta ağırlaşılır.
- **Atılma:** koşan/sürünen/kokuşmuş zombiler 3. dalgadan itibaren 125 px'e girince kısa bir parlamayla uyarıp 0,3 sn atılır (×2,7 hız, 2,2 sn'de bir).
Değerler `wave_config.tres` > Kalabalık baskısı.


## Tekrar oynanabilirlik (Megabonk tarzı: build bir kere çözülüp bitmesin)
Amaç: oyuncu her girişte farklı bir şey denesin, sıralamalarda kasılsın; internette paylaşılan tek "en iyi build" herkesi 40. dalgaya taşımasın.

**Haftalık Meydan Okuma (src/meta/weekly.gd, ekran src/ui/meta/weekly_screen.gd, ana menüde PLAY altında)**
- Hafta UTC pazartesi başlar (`Weekly.week_index`). Herkese aynı harita, tehlike (2-3), tohum ve 12 kuraldan 3'ü:
  Sürü, Kalın Deri, Enflasyon, Elit Sürü, Cam Top, Hücum, Patlak, Asit Yağmuru, Vampir, Uzun Gece, Dev Boss'lar, Şanslı Gün.
- Karakter ve başlangıç silahı serbest (karakter seçimi tehlike/harita adımlarını atlar).
- Uygulama: tehlike kademesinin kopyası (`WaveConfig.override_danger`) + çarpanlar + kod içi `WeeklyMod`/`NightMod`;
  oyuncu tarafı stat bonusu (Cam Top +%40 hasar / can ×0,6, Vampir +%8 can çalma / yenileme yok, Şanslı Gün +30 şans).
- Skor ayrı: genel sıralamaya girmez; yerel haftalık rekor (`meta["weekly"]`, son 8 hafta) + dünya tablosunda `week` sütunu
  (Sıralama > Bu Hafta, haftalık ekranda ilk 10). Kayıttan dönüşte kurallar yeniden kurulur (RunState.weekly_*).

**Sonsuz uyum (src/wave/adaptation.gd)**
- Oyuncunun zombilere verdiği hasar kaynağa göre sayılır (yakın / uzak / taret / durum = yanma, zehir, kanama); her dalga yarıya söner.
- Sonsuzda (21+) bir kaynak %60'ı geçerse zombiler ona dirençli olur: −%15, sonsuzdaki her dalga +%1,5, en çok −%45;
  karşı türler çoğalır (yakın: patlayan/tüküren/şişko; uzak: koşan/köpek/kalkanlı; taret: kazıcı/köpek/hayalet; durum: zırhlı/iri/sülük).
  HUD duyurusu "ZOMBİLER UYUM SAĞLADI". Karışık build'e direnç yok.
- Azalan getiri (Player.soft_cap): Hasar % ve Saldırı Hızı % 150'nin üstünde %60, 250'nin üstünde %35 etkili.

**Günlük görevler (src/meta/quests.gd + quest_tracker.gd, Günlük ekranının üstü, menü kutusunda x/3)**
- Her gün 3 görev (tarih tohumu; aynı gün yakın+uzak birlikte gelmez; sonsuz görevi yalnız 21+ görmüş oyuncuya):
  öldürme, yakın/uzak öldürme, elit, boss, kombo, karakterle dalga, Tehlike 3+ dalga, haftalıkta dalga, sonsuzda dalga.
- Ödül 6-15 elmas, tamamlanınca bildirim. İlerleme 10 sn'de bir / dalga sonunda yazılır.

**Silah evrimleri (src/weapons/evolution.gd)**
- Her silah ailesinin gizli bir tarifi var: Tier IV + belirli eşya -> dalga sonunda evrimleşir (girdi `"evo": true`).
- Evrim: tier IV verisinin kopyası, hasar ×1,5, bekleme ×0,85, +%8 kritik, menzil ×1,1 + tarife özel etki
  (geri itme+yavaşlatma, kritik, kanama, yanma, zehir, 360° savurma, uzun menzil+delme, çoklu mermi, seri atış, delme, büyük patlama).
- Bulunan tarif kod defterine yazılır (Kod Defteri > Silah Evrimleri x/25); mağazada Tier IV silah seçilince ipucu.

## Meslek silahları, 13 karakter, Elmas Marketi (onaylı)
- **15 imza silahı** (src/weapons/weapon_db.gd `SIGNATURE`): yalnızca sahibi karakterin mağaza/sandık/başlangıç seçeneklerinde çıkar,
  o karakterle **+%20 hasar**. Kasap: Kasap Satırı · Mühendis: Matkap · Eski Asker: Taarruz Tüfeği, Bomba Atar · Kurye: Sapan ·
  Doktor: Şırınga Tabancası · Polis: Şok Tabancası · Kimyager: Asit Püskürtücü · Tarikatçı: Ayin Hançeri · Çiftçi: Yaba ·
  Kaykaycı: Kaykay · Madenci: Kazma, Dinamit · Avcı: Av Tüfeği · Boksör: Muşta. Hepsinin 4 tier'ı ve gizli evrim tarifi var (toplam 40 tarif).
- Mağaza/sandık %35 ihtimalle karakterin imza + meslek yakınlığı (`AFFINITY`) ailelerinden teklif eder: her karakter kendi build'ine yönelir.
- **Yeni karakterler:** Madenci (dayanıklı, patlama/ezme alanı %30 geniş, ulti GÖÇÜK), Avcı (menzil/kritik, öldürdükçe odak,
  ulti AVCI ODAĞI), Boksör (yalnızca yakın dövüş, +can/hız/kaçınma, dalga kalkanı, ulti YUMRUK YAĞMURU).
- **Kilit merdiveni** (Tehlike 1'de her şey açılmasın): Kurye 10. dalga · Polis 15. dalga · Doktor 1 zafer · Çiftçi toplam 10.000 öldürme ·
  Kaykaycı 25. dalga · Kimyager Tehlike 2+ zaferi · Madenci 3 farklı karakterle zafer · Tarikatçı 35. dalga · Avcı Tehlike 3+ zaferi ·
  Boksör 5 farklı karakterle zafer. Her biri elmasla da hemen açılabilir (150–700).
- **Elmas Marketi** (eski Sığınak, src/ui/meta/shelter_screen.gd): GELİŞTİRMELER (Atölye, Revir, Cephanelik, Bahçe + Talim Alanı +%1 hasar/sv,
  Hurdacı +%3 malzeme/sv, Gözetleme Kulesi +3 şans/sv) · KARAKTERLER (elmasla aç) · TAKVİYELER (tek kullanımlık, sonraki run'da kendiliğinden:
  Canlanma Kiti 120 — reklamla canlanmazsan %50 canla kalk; İkmal Sandığı 60 — +50 malzeme; Silah Kiti 90 — başlangıç silahı Tier II).
  Takviyeler günlük/haftalık meydan okumada kullanılmaz.
- Canlanmada (reklam ya da kit) 3 sn dokunulmazlık (yanıp sönme + altın halka).
- Sonsuz boss süresi: boss canı ölçülen gerçek hasara göre taban VE tavan (`boss_measured_ceiling` 1.8) ile sınırlanır; yenilenme mutasyonu %0,3/sn.

## Sezon ve ülke sıralaması
- Sıralama sekmeleri: Benim · Dünya (tüm zamanlar) · Sezon (bu ay) · Ülkem · Bu Hafta. Her dünya sekmesinde kendi sıran
  ("Dünyada #N / toplam (ilk %x)") gösterilir.
- Sezon = takvim ayı (UTC); her ay tablo sıfırlanır. Ay sonu ödülü (ana menüde bir kez): 1. → 500 elmas + altın rozet,
  ilk 3 → 300 + rozet, ilk %10 → 150 + rozet, ilk %25 → 60, katılım → 20. Rozetler Sezon sekmesinde listelenir.
- Ülke: cihaz dili/bölgesinden otomatik (ör. tr_TR → TR), Ülkem sekmesinde elle değiştirilebilir.
- Mağaza teklif kilitleme kaldırıldı (her yenilemede tüm teklifler yenilenir).

## Para kazanma paketi (Sezon Bileti, paketler, kıyafetler)
- Sezon Bileti: aylık 30 kademe, kademe başı 200 puan; run sonu puanı = dalga×10 + boss×40 + öldürme/25 (+100 galibiyet),
  run başına en fazla 600. Ücretsiz hat: 10 elmas/kademe, takviyeler, 15. kademede kıyafet, 30'da 100 elmas.
  Premium hat (Play "season_pass"): 25 elmas/kademe, 1. kademe 100 elmas, takviyeler, 8/18/30. kademede özel kıyafet.
  Kıyafetler 8'lik havuzdan her ay dönüşümlü; sahip olunan kıyafet yerine 200 elmas.
- Başlangıç Paketi (tek seferlik): 600 elmas + "Kıyamet Kuryesi" kıyafeti + 2 Canlanma Kiti. 2 run sonrası 48 saat ana menüde,
  Market > MAĞAZA'da her zaman. Reklamsız paketine +300 elmas eklendi. Elmas paketleri: 200 / 550 / 1.200 / 3.000.
- Kıyafetler (yalnız görsel): her karaktere Yedek Kıyafet (150 elmas) ve Elit Takım (300 elmas, parıltılı) + 9 ortak kıyafet
  (Bilet / Paket). Market > KIYAFETLER'de giyilir; oyunda, menüde ve karakter seçiminde görünür.
- Play Console ürün kurulumu: docs/SATIN_ALMA.md.
