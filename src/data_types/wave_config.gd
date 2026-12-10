class_name WaveConfig
extends Resource
## TEK yapılandırma dosyası: dalga süreleri, düşman sayısı, can/hasar artış formülleri,
## tehlike kademeleri (data/danger/*.tres) ve XP eğrisi. Değerler data/difficulty/wave_config.tres içindedir;
## dengeyi Godot Inspector'dan koda dokunmadan ayarlayabilirsiniz.

@export_group("Dalga süresi")
@export var total_waves: int = 20
## Kademeli süre: dalga <= bracket_last_wave[i] ise bracket_seconds[i] saniye.
## Varsayılan: 1-5 → 30 sn, 6-10 → 40, 11-15 → 50, 16-19 → 60, 20 (final) → 75.
@export var bracket_last_wave: PackedInt32Array = PackedInt32Array([5, 10, 15, 19, 20])
@export var bracket_seconds: PackedFloat32Array = PackedFloat32Array([30.0, 40.0, 50.0, 60.0, 75.0])
## Kademeye göre doğma sıklığı çarpanı: kısalan orta dalgalarda yoğunluk biraz artar,
## uzayan final dalgasında biraz azalır (dalga başına toplam düşman eski dengeye yakın kalır)
@export var bracket_spawn_multiplier: PackedFloat32Array = PackedFloat32Array([1.0, 1.2, 1.1, 1.0, 0.85])
## Kademeye göre malzeme çarpanı: erken dalgalarda rahat kaynak, kısalan orta dalgalarda telafi
@export var bracket_material_multiplier: PackedFloat32Array = PackedFloat32Array([1.1, 1.12, 1.08, 1.0, 1.0])
## Sonsuz Mod (21+): sabit süre
@export var endless_wave_duration: float = 60.0
## Boss dalgaları (ana oyun): her 4 dalgada bir. Boss dalgasında geri sayım durur, dalga boss ölünce biter.
@export var boss_waves: PackedInt32Array = PackedInt32Array([4, 8, 12, 16, 20])
@export var final_boss_wave: int = 20
## Sonsuz Mod: 21+ dalgalarda her N dalgada bir boss (25, 30, 35...)
@export var endless_boss_interval: int = 5

@export_group("Düşman yoğunluğu")
@export var base_spawn_rate: float = 1.2       ## 1. dalgada saniyedeki düşman
@export var spawn_rate_per_wave: float = 0.35
@export var max_spawn_rate: float = 9.0
@export var max_alive_enemies: int = 180       ## performans tavanı
@export var spawn_telegraph_time: float = 1.0  ## kırmızı X uyarı süresi
@export var wave_start_budget: float = 6.0     ## dalga başında hemen gelen düşman (+ dalga no / 2)
## Grup büyüklüğü = türün group_size'ı × (1 + büyüme*(d-1)): ileri dalgalarda zombiler kalabalık gelir
@export var group_growth_per_wave: float = 0.12
@export var max_group_size: int = 14

@export_group("Sürü dalgalanması")
## Belirli aralıklarla tek yönden kalabalık bir grup gelir (tek tek gelme hissini kırar)
@export var surge_interval: float = 11.0
@export var surge_base: int = 6
@export var surge_per_wave: float = 0.7
@export var surge_max: int = 30

@export_group("Güç artışı (dalga başına)")
## Can çarpanı = 1 + doğrusal*(d-1) + karesel*(d-1)^2
@export var hp_growth_linear: float = 0.12
@export var hp_growth_quadratic: float = 0.012
## Hasar çarpanı = 1 + doğrusal*(d-1)
@export var damage_growth_linear: float = 0.07
## Hız çarpanı = 1 + doğrusal*(d-1), en fazla max_speed_multiplier
@export var speed_growth_linear: float = 0.012
@export var max_speed_multiplier: float = 1.4
## Sonsuz Mod: son dalgadan sonra her dalga için ek üstel çarpan
@export var endless_growth: float = 1.10
@export_group("Sonsuz Mod (20 sonrası)")
## Doğma hızı tavanı her dalga yükselir (canlı tavanı max_alive_enemies performans için sabit)
@export var endless_spawn_rate_per_wave: float = 0.4
@export var endless_max_spawn_rate: float = 24.0
## Grup büyüklüğü 20'den sonra da büyür
@export var endless_group_per_wave: float = 0.03
@export var endless_max_group_size: int = 22
@export var endless_surge_per_wave: float = 1.2
@export var endless_surge_max: int = 50
## Hız tavanı max_speed_multiplier'dan endless_max_speed'e kademeli yükselir
@export var endless_speed_per_wave: float = 0.02
@export var endless_max_speed: float = 2.0
## Ağır zombilerin (zırhlı, kalkanlı, şişko, kazıcı) ağırlık artışı / dalga
@export var endless_heavy_weight_per_wave: float = 0.08
@export var endless_heavy_weight_max: float = 2.0
## Elit sayısı: 1 + (dalga-20) / bu
@export var endless_elite_every: int = 6
@export_group("")
@export_group("Boss canı (dinamik, src/enemies/bosses/boss_balance.gd)")
## Boss canı = E(d) × diziliş çarpanı × EnemyData.boss_ttk × tehlike can çarpanı (× sonsuz büyümesi).
##  E(d) = boss'a fiilen vurulan ortalama DPS = taban × d^üs  (denge botunun boss savaşı ölçümü: can / süre;
##         alan hasarı, yanma/kanama, Tier IV güçleri, taretler dahil)
##  diziliş çarpanı = (oyuncunun silah verisinden hesaplanan etkin DPS / o dalgadaki tipik değer)^üs, sınırlı:
##         güçlü diziliş daha dayanıklı boss'la karşılaşır, zayıf diziliş boss'u bedavaya getirmez.
@export var boss_dps_base: float = 0.62
@export var boss_dps_exponent: float = 2.8
## Oyuncu silah DPS tahmininin dalgadaki tipik değeri: taban × d^üs (bot ölçümü)
@export var boss_sheet_base: float = 1.88
@export var boss_sheet_exponent: float = 2.17
@export var boss_player_exponent: float = 0.4
@export var boss_dps_min_ratio: float = 0.75
@export var boss_dps_max_ratio: float = 1.4
## Silah DPS'inin boss'a fiilen ulaşan payı (kaçma, uyarı alanları, menzil, kemik kalkan). Ölçüm: menzilli
## silahlar ~%25-50, yakın dövüş ~%10-20 (boss'un dibinde durmak saldırılar yüzünden zor).
@export var boss_uptime_ranged: float = 0.35
@export var boss_uptime_melee: float = 0.18
## Gerçek hasar tabanı: boss dalgasının normal aşamasında oyuncunun zombilere saniyede verdiği gerçek hasar ölçülür
## (alan hasarı, yanma, ulti dahil). Boss canı en az ölçülen × bu pay × boss_ttk olur: silah verisi tahmini
## güçlü dizilişi küçümsese bile boss birkaç saniyede erimez.
@export var boss_measured_share: float = 0.4
## Tavan: boss canı en fazla ölçülen × pay × ttk × bu (sonsuz büyüme + diziliş çarpanı boss'u dakikalarca sürdürmesin)
@export var boss_measured_ceiling: float = 1.8
## Sonsuz Mod: her yeni sonsuz boss'ta can ek olarak bu oranla katlanır
@export var endless_boss_growth: float = 1.15   ## (eski) artık sonsuz boss canı zombilerle aynı büyür: _endless_factor
## Sonsuzda güçlü dizilişe karşı boss can çarpanı tavanı her boss'ta gevşer (1,4 -> en fazla 2,5)
@export var endless_boss_ratio_step: float = 0.15
@export var endless_boss_ratio_max: float = 2.5
## Sonsuz boss'lar her tam turda (8 boss) bu kadar büyür (tavan endless_boss_size_max)
@export var endless_boss_size_per_cycle: float = 0.12
@export var endless_boss_size_max: float = 1.45
## Boss dalgası iki aşamalıdır: önce normal dalga süresi (normal zombiler), süre bitince alan temizlenir ve
## boss gelir (sayaç durur). Boss aşamasında normal doğma hızı bu oranla çarpılır:
@export var boss_wave_spawn_multiplier: float = 1.0
## İlk boss'larda (4, 8) oyuncu henüz zayıf: boss aşamasında çok az zombi gelir
@export var boss_easy_waves: PackedInt32Array = PackedInt32Array([4, 8])
@export var boss_easy_spawn_multiplier: float = 0.15
@export var boss_easy_alive_cap: int = 6
## Boss aşaması süresiz: normal zombiler birikmesin diye canlı zombi tavanı = taban + dalga_başına × dalga
@export var boss_wave_alive_base: int = 26
@export var boss_wave_alive_per_wave: float = 2.5

@export_group("Tehlike kademeleri (0-5)")
@export var danger_levels: Array[DangerLevelData] = []

@export_group("Malzeme ve XP")
@export_range(0.0, 1.0) var leftover_material_carry: float = 1.0  ## yerde kalanın sonraki dalgaya aktarılan oranı
## Sıradan zombinin malzeme düşürme ihtimali dalgayla azalır (boss/dev zombi hep düşürür):
## ihtimal = clamp(baş - dalga_başına × (dalga-1), en_az, 1). Zombi sayısı arttıkça ekonomi şişmesin.
## XP bundan etkilenmez: 1 malzeme = 1 / ihtimal XP (seviye hızı her dalgada aynı kalır).
@export_range(0.0, 1.0) var material_drop_start: float = 1.0
@export var material_drop_per_wave: float = 0.0
@export_range(0.0, 1.0) var material_drop_min: float = 1.0
@export_group("Hasar")
## Her zombi temas halinde en fazla bu aralıkla vurur
@export var contact_hit_cooldown: float = 1.0
## Oyuncunun saniyede alabileceği en fazla temas vuruşu (kalabalık sınırı) dalgayla büyür:
## taban + dalga_başına × (dalga-1). Erken dalgada sarılmak affedilir, geç dalgada ortada durmak öldürür.
@export var contact_hits_base: float = 2.0
@export var contact_hits_per_wave: float = 0.25
## Kalabalık sınırının biriktirebildiği en fazla vuruş (ani grup darbesi: 3'lü grup çarpınca 3 vuruş geçer)
@export var contact_burst: float = 3.0
## Darbe sonrası dokunulmazlık (Brotato tarzı): her vuruştan sonra bu süre yeni vuruş geçmez; dalgayla kısalır.
## Aynı anda çarpan grup tek vuruşa inmez, art arda vurur (0.32 sn → ~1 sn'de 3 vuruş).
@export var contact_iframe_base: float = 0.32
@export var contact_iframe_per_wave: float = 0.009
@export var contact_iframe_min: float = 0.15
@export_group("Kalabalık baskısı (zombilerin arasından cezasız geçilmesin)")
## Koşan/sürünen/kokuşmuş zombiler yakına gelince kısa atılma yapar
@export var lunge_from_wave: int = 3
@export var lunge_range: float = 125.0
@export var lunge_speed_mult: float = 2.7
@export var lunge_time: float = 0.3
@export var lunge_cooldown: float = 2.2
## Zombi gövdeleri oyuncunun yolunu keser (0 = içinden geçilir, 1 = tam duvar). Kaçış (dash) geçer.
## Oyuncu isteğiyle kapalı: zombilerin içinden geçilebilir.
@export_range(0.0, 1.0) var body_block: float = 0.0
## Oyuncuya değen her zombi onu tutup yavaşlatır (zombi başına oran, en fazla max)
@export var grab_slow_per_zombie: float = 0.04
@export var grab_slow_max: float = 0.3
@export_group("Doğma yeri")
## Grubun oyuncu çevresindeki halkada doğma ihtimali: baş + dalga_başına × (dalga-1), en fazla tavan.
## Geri kalanı arena kenarından gelir. Halka X işaretiyle önceden gösterilir.
@export var near_spawn_start: float = 0.0
@export var near_spawn_per_wave: float = 0.0
@export var near_spawn_max_chance: float = 0.0
@export var near_spawn_min: float = 420.0
@export var near_spawn_max: float = 650.0
## Can çalma en fazla bu aralıkla 1 can verir (saniyede ~1/aralık can sınırı)
@export var life_steal_interval: float = 0.15
@export_group("Yönetmen (uyarlanabilir zorluk, src/wave/director.gd)")
@export var director_enabled: bool = true
@export var director_max_boost: float = 0.8      ## oyuncu ezerken baskı en fazla +%80
@export var director_max_relief: float = 0.3     ## oyuncu zorlanırken en fazla -%30
@export var director_full_wave: int = 8          ## yukarı ayar bu dalgaya kadar kademeli açılır
@export var director_rise_per_sec: float = 0.03
@export var director_fall_per_sec: float = 0.08
@export var director_wave_reset: float = 0.4     ## dalga başında 1'e doğru toparlanma oranı
@export var director_hp_smoothing: float = 6.0   ## can oranı yumuşatma (sn)
@export_range(0.0, 0.95) var director_hp_ok: float = 0.55   ## bu can oranının altı "zorlanıyor"
@export var director_ttk_target: float = 5.0     ## zombilerin doğduktan sonra ortalama ölüm süresi hedefi (sn)
@export var director_ttk_span: float = 1.5
@export var director_hp_share: float = 1.0       ## yoğunluğun düşman canına yansıma payı
@export var director_spawn_share: float = 0.35   ## yoğunluğun doğma hızına yansıma payı
@export_group("Malzeme ve XP")
## Seviye atlamak için gereken XP = taban + doğrusal*seviye + karesel*seviye^2
@export var xp_base: float = 20.0
@export var xp_linear: float = 10.0
@export var xp_quadratic: float = 1.5


## Dalganın süre kademesi (0..n-1); sonsuz modda -1
func bracket(wave: int) -> int:
	if wave > total_waves:
		return -1
	for i in bracket_last_wave.size():
		if wave <= bracket_last_wave[i]:
			return i
	return bracket_last_wave.size() - 1


func wave_duration(wave: int) -> float:
	var b := bracket(wave)
	if b < 0 or b >= bracket_seconds.size():
		return endless_wave_duration
	return bracket_seconds[b]


func _bracket_value(arr: PackedFloat32Array, wave: int) -> float:
	var b := bracket(wave)
	return arr[b] if b >= 0 and b < arr.size() else 1.0


func spawn_bracket_multiplier(wave: int) -> float:
	return _bracket_value(bracket_spawn_multiplier, wave)


func material_multiplier(wave: int) -> float:
	return _bracket_value(bracket_material_multiplier, wave)


func is_boss_wave(wave: int) -> bool:
	if wave > total_waves:
		return endless_boss_interval > 0 and wave % endless_boss_interval == 0
	return wave in boss_waves


## 4. ve 8. dalga gibi ilk boss'lar: boss aşamasında çok az zombi
## Boss aşamasında tek tük zombi: ilk boss'lar (4, 8) + Sonsuz Mod boss'ları (kullanıcı isteği)
func is_easy_boss_wave(wave: int) -> bool:
	return wave in boss_easy_waves or (wave > total_waves and is_boss_wave(wave))


func is_final_boss_wave(wave: int) -> bool:
	return wave == final_boss_wave


## Sonsuz Mod boss sırası: 25 → 0, 30 → 1, ... (sonsuz boss değilse -1)
func endless_boss_index(wave: int) -> int:
	if wave <= total_waves or not is_boss_wave(wave):
		return -1
	return (wave - total_waves - 1) / maxi(endless_boss_interval, 1)


## Boss'a fiilen vurulan ortalama DPS (sonsuz modda 20. dalgada sabitlenir; büyüme endless_boss_growth'tan)
func expected_boss_dps(wave: int) -> float:
	return boss_dps_base * pow(float(clampi(wave, 1, total_waves)), boss_dps_exponent)


## Silah verisinden hesaplanan etkin DPS'in dalgadaki tipik değeri
func typical_player_dps(wave: int) -> float:
	return boss_sheet_base * pow(float(clampi(wave, 1, total_waves)), boss_sheet_exponent)


## Diziliş çarpanı (oyuncunun silahları tipik değerin ne kadar üstünde/altında)
func boss_player_factor(wave: int, player_dps: float) -> float:
	if player_dps <= 0.0:
		return 1.0
	var hi := boss_dps_max_ratio
	var k := endless_boss_index(wave)
	if k >= 0:
		hi = minf(boss_dps_max_ratio + endless_boss_ratio_step * float(k + 1), endless_boss_ratio_max)
	return clampf(pow(player_dps / typical_player_dps(wave), boss_player_exponent), boss_dps_min_ratio, hi)


## Boss canı: ttk = hedef savaş süresi (sn), player_dps = BossBalance.player_dps (bilinmiyorsa < 0)
func boss_hp(ttk: float, wave: int, danger: int, player_dps: float = -1.0) -> float:
	var hp := expected_boss_dps(wave) * boss_player_factor(wave, player_dps) * ttk * get_danger(danger).enemy_hp_multiplier
	hp *= Weekly.boss_hp_mult()
	if endless_boss_index(wave) >= 0:
		hp *= _endless_factor(wave)   # zombilerle aynı: dalga başına ×endless_growth
	return hp


## Sonsuz boss boyutu (her tam boss turunda büyür)
func endless_boss_size(wave: int, cycle_len: int) -> float:
	var k := endless_boss_index(wave)
	if k < 0:
		return 1.0
	return minf(1.0 + endless_boss_size_per_cycle * float(k / maxi(cycle_len, 1) + 1), endless_boss_size_max)


func group_size(base: int, wave: int) -> int:
	var growth := 1.0 + group_growth_per_wave * float(mini(wave, total_waves) - 1)
	var cap := max_group_size
	var e := _endless_waves(wave)
	if e > 0:
		growth *= 1.0 + endless_group_per_wave * float(e)
		cap = endless_max_group_size
	return clampi(roundi(float(maxi(base, 1)) * growth), 1, cap)


func surge_size(wave: int, danger: int) -> int:
	var n := float(surge_base) + surge_per_wave * float(wave - 1)
	var cap := surge_max
	var e := _endless_waves(wave)
	if e > 0:
		n += endless_surge_per_wave * float(e)
		cap = endless_surge_max
	return mini(roundi(n * danger_scaled(get_danger(danger).spawn_rate_multiplier, wave)), cap)


func speed_multiplier(wave: int) -> float:
	var cap := max_speed_multiplier
	var e := _endless_waves(wave)
	if e > 0:
		cap = minf(max_speed_multiplier + endless_speed_per_wave * float(e), endless_max_speed)
	return minf(1.0 + speed_growth_linear * float(wave - 1), cap)


## Elit dalgasında gelen elit sayısı (sonsuzda artar)
func elite_count(wave: int) -> int:
	return 1 + _endless_waves(wave) / maxi(endless_elite_every, 1)


## 20'den sonra geçen dalga sayısı (normal run'da 0)
func _endless_waves(wave: int) -> int:
	return maxi(wave - total_waves, 0)


## Haftalık meydan okuma: o run'ın tehlike kademesinin değiştirilmiş kopyası (Weekly.activate kurar)
var override_danger: DangerLevelData = null


func get_danger(index: int) -> DangerLevelData:
	if danger_levels.is_empty():
		return DangerLevelData.new()
	if override_danger and index == override_danger.level:
		return override_danger
	return danger_levels[clampi(index, 0, danger_levels.size() - 1)]


## Seçilebilir en düşük kademe: 0 (ek mekaniksiz) kaldırıldı, oyun Tehlike 1'den başlar
const MIN_DANGER := 1


func min_danger() -> int:
	return mini(MIN_DANGER, max_danger())


func material_drop_chance(wave: int) -> float:
	return clampf(material_drop_start - material_drop_per_wave * float(wave - 1), material_drop_min, 1.0)


func near_spawn_chance(wave: int) -> float:
	return clampf(near_spawn_start + near_spawn_per_wave * float(wave - 1), 0.0, near_spawn_max_chance)


func contact_hits_per_second(wave: int) -> float:
	return contact_hits_base + contact_hits_per_wave * float(maxi(wave, 1) - 1)


func contact_iframe(wave: int) -> float:
	return maxf(contact_iframe_min, contact_iframe_base - contact_iframe_per_wave * float(maxi(wave, 1) - 1))


func max_danger() -> int:
	return maxi(danger_levels.size() - 1, 0)


## Tehlike çarpanı güç dengesine göre devreye girer: ilk dalgalarda oyuncu henüz zayıfken etkinin
## %55'i, 8. dalgadan itibaren tamamı (yüksek kademe 1. dalgada anında öldürmesin; bkz. docs/TASARIM.md).
const DANGER_RAMP_START := 0.55
const DANGER_RAMP_FULL_WAVE := 8


func danger_ramp(wave: int) -> float:
	return clampf(DANGER_RAMP_START + (1.0 - DANGER_RAMP_START) * float(wave - 1) / float(DANGER_RAMP_FULL_WAVE - 1), DANGER_RAMP_START, 1.0)


## Kademenin ham çarpanını dalgaya göre yumuşatır (1 + (m-1) × rampa)
func danger_scaled(mult: float, wave: int) -> float:
	return 1.0 + (mult - 1.0) * danger_ramp(wave)


func hp_multiplier(wave: int, danger: int) -> float:
	var w := float(wave - 1)
	var m := 1.0 + hp_growth_linear * w + hp_growth_quadratic * w * w
	return m * danger_scaled(get_danger(danger).enemy_hp_multiplier, wave) * _endless_factor(wave)


func damage_multiplier(wave: int, danger: int) -> float:
	var m := 1.0 + damage_growth_linear * float(wave - 1)
	return m * danger_scaled(get_danger(danger).enemy_damage_multiplier, wave) * _endless_factor(wave)


func spawn_rate(wave: int, danger: int) -> float:
	var cap := max_spawn_rate
	var e := _endless_waves(wave)
	if e > 0:
		cap = minf(max_spawn_rate + endless_spawn_rate_per_wave * float(e), endless_max_spawn_rate)
	var r := minf(base_spawn_rate + spawn_rate_per_wave * (wave - 1), cap)
	return r * spawn_bracket_multiplier(wave) * danger_scaled(get_danger(danger).spawn_rate_multiplier, wave)


func xp_required(level: int) -> float:
	return xp_base + xp_linear * level + xp_quadratic * level * level


func _endless_factor(wave: int) -> float:
	if wave <= total_waves:
		return 1.0
	return pow(endless_growth, wave - total_waves)
