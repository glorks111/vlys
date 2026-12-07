class_name BossBalance
extends RefCounted
## Boss dengesi: oyuncunun silah verisinden tek hedefe karşı DPS tahmini ve boss listesi.
## Can formülü WaveConfig.boss_hp'de (beklenen DPS eğrisi + oyuncunun gerçek DPS'i, tehlike, sonsuz büyüme).

## Ana oyun boss'ları (dalga -> veri dosyası)
const MAIN_BOSSES := {
	4: "res://data/enemies/boss_tanker.tres",
	8: "res://data/enemies/boss_bile.tres",
	12: "res://data/enemies/boss_butcher.tres",
	16: "res://data/enemies/boss_mother.tres",
	20: "res://data/enemies/boss_apex.tres",
}
## Sonsuz Mod boss sırası (mutasyonlu varyantlar + yalnızca sonsuzda çıkan 3 boss); her 4. sonsuz boss ikili gelir.
## Gölge İkizler her zaman çift gelir. Her tam turda boss'lar büyür (WaveConfig.endless_boss_size).
const ENDLESS_ORDER := [&"hive", &"tanker", &"shade", &"bile", &"rottank", &"butcher", &"mother", &"apex"]
const ENDLESS_ONLY := [&"hive", &"shade", &"rottank"]
const KIND_PATHS := {
	&"hive": "res://data/enemies/boss_hive.tres",
	&"shade": "res://data/enemies/boss_shade.tres",
	&"rottank": "res://data/enemies/boss_rottank.tres",
	&"tanker": "res://data/enemies/boss_tanker.tres",
	&"bile": "res://data/enemies/boss_bile.tres",
	&"butcher": "res://data/enemies/boss_butcher.tres",
	&"mother": "res://data/enemies/boss_mother.tres",
	&"apex": "res://data/enemies/boss_apex.tres",
}
## Mutasyonlar (sonsuz mod): hızlı, zehirli iz, kemik zırh, yenilenme, kan öfkesi
const MUTATIONS := [&"haste", &"toxic", &"bone", &"regen", &"frenzy"]


static func data_for_kind(kind: StringName) -> EnemyData:
	return load(KIND_PATHS.get(kind, KIND_PATHS[&"tanker"])) as EnemyData


## Dalganın boss planı: [{data, hp_ratio, mutations, name_key}]
static func plan(wave: int, config: WaveConfig, rules: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var k := config.endless_boss_index(wave)
	if k < 0:
		var key := 20
		for w in MAIN_BOSSES:   # ana dalgalar: en yakın boss (yapılandırma değişirse de çalışsın)
			if wave <= int(w):
				key = int(w)
				break
		var data := load(MAIN_BOSSES[key]) as EnemyData
		var ratio := 1.0
		var double := config.is_final_boss_wave(wave) and rules.has("double_boss")
		if double:
			ratio = float(rules["double_boss"])
		out.append({"data": data, "hp": ratio, "mut": [], "name": ""})
		if double:   # Tehlike 5: final dalgasında Kasap Şefi de gelir
			out.append({"data": load(MAIN_BOSSES[12]), "hp": ratio * 0.8, "mut": [], "name": ""})
		return out
	# Sonsuz: mutasyon sayısı katlanarak artar (1, 1, 2, 2, 3, 3, 4...)
	var n_mut := mini(1 + k / 2, MUTATIONS.size())
	var main: StringName = ENDLESS_ORDER[k % ENDLESS_ORDER.size()]
	var duo := k % 4 == 3 or main == &"shade"
	var kinds: Array = [main]
	if main == &"shade":
		kinds = [main, main]   # Gölge İkizler
	elif duo:
		var other: StringName = ENDLESS_ORDER[(k + 2) % ENDLESS_ORDER.size()]
		if other == &"shade":
			other = ENDLESS_ORDER[(k + 3) % ENDLESS_ORDER.size()]
		kinds = [main, other]
	for kind in kinds:
		var muts: Array = MUTATIONS.duplicate()
		for i in range(muts.size() - 1, 0, -1):   # karıştır (run tohumuna bağlı)
			var j := rng.randi_range(0, i)
			var t: Variant = muts[i]
			muts[i] = muts[j]
			muts[j] = t
		muts.resize(n_mut)
		# yalnızca sonsuzda çıkan boss'lar ilk turda kendi adıyla gelir, sonra mutant adıyla
		var nm := "" if kind in ENDLESS_ONLY and k < ENDLESS_ORDER.size() else "BOSS_MUT_" + String(kind).to_upper()
		out.append({"data": data_for_kind(kind), "hp": (0.55 if kind == &"shade" else 0.65) if duo else 1.0,
			"mut": muts, "name": nm})
	return out


## Oyuncunun boss'a karşı etkin DPS'i: silah verisinden tek hedef DPS'i (kritik ortalamalı) ×
## isabet payı (menzilli / yakın dövüş, WaveConfig.boss_uptime_*). Oyuncu yoksa -1.
static func player_dps(player: Player) -> float:
	if player == null or player.weapon_ring == null:
		return -1.0
	var cfg := RunState.get_config()
	var total := 0.0
	for w: Weapon in player.weapon_ring.weapons:
		if not is_instance_valid(w) or w.data == null:
			continue
		var d := w.data
		var hits := 1.0
		match d.style:
			WeaponData.Style.SPREAD:
				hits = maxf(1.0, d.projectile_count * 0.6)   # pompalı: saçmaların bir kısmı isabet eder
			WeaponData.Style.SHOT, WeaponData.Style.AUTO, WeaponData.Style.PIERCE:
				hits = maxf(1.0, d.projectile_count)
			WeaponData.Style.FLAME:
				hits = 2.0
		var crit := clampf(w.crit_chance(), 0.0, 1.0)
		var uptime := cfg.boss_uptime_melee if d.is_melee() else cfg.boss_uptime_ranged
		total += w.base_damage() * (1.0 + crit * (d.crit_multiplier - 1.0)) * hits / maxf(w.effective_cooldown(), 0.04) * uptime
	return total
