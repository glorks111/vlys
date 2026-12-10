extends Node
## Devam eden run'ın tüm verisi. Sahne değişse de yaşar, JSON'a çevrilip kaydedilebilir.
## Oyun mantığı (Game sahnesi) bu verileri okur/yazar; UI Events üzerinden güncellenir.

const WAVE_CONFIG: WaveConfig = preload("res://data/difficulty/wave_config.tres")

var tutorial: bool = false   ## ilk açılış eğitimi bu run'da çalışıyor
var is_active: bool = false
var character_id: StringName = &""
var danger: int = 1            ## Tehlike kademesi 1-8 (0 artık seçilemez) (data/danger/danger_<n>.tres)
var map_id: String = "city":   ## harita teması (MapDB)
	set(v):
		map_id = v
		_rules_level = -1
var wave: int = 1
var endless: bool = false

var materials: int = 0
var banked_materials: int = 0   ## Dalga sonunda yerde kalan malzeme; sonraki dalgada bonus olarak verilir.
var xp: float = 0.0
var level: int = 0
var pending_level_ups: int = 0
var pending_wave_rewards: int = 0   ## dalga sonu ödülü: her dalga sonunda 1 ücretsiz stat seçimi
var boss_chests: int = 0            ## açılmamış Boss Sandığı (dalga arasında ücretsiz epik/efsanevi seçim)

var current_hp: float = -1.0    ## -1 = dalga başında maks can.
var stat_bonuses: Dictionary = {}   ## stat_key -> float (level-up'lardan gelen kalıcı artışlar)
var weapons: Array = []         ## [{"family": "pistol", "tier": 1}, ...] en fazla GameConst.MAX_WEAPONS
var items: Dictionary = {}      ## item_id -> adet
var shop_offers: Array = []     ## mağazadaki teklifler (kilitliler sonraki dalgaya taşınır)
var shop_wave: int = 0          ## tekliflerin üretildiği dalga (kayıttan dönünce yeniden üretilmesin)
var reroll_count: int = 0
var levelup_reroll_count: int = 0
var revive_used: bool = false
var ad_revive_used: bool = false   ## reklamla canlanma (run başına 1)
var kit_revive_used: bool = false  ## Market: Canlanma Kiti (run başına 1)
var boosts_applied: bool = false   ## Market: run başı takviyeleri uygulandı
var ad_reroll_wave: int = -1       ## mağazada reklamla ücretsiz yenilemenin kullanıldığı dalga
var kills: int = 0
var boss_kills: int = 0         ## sıralama skoru için
var last_rank: Dictionary = {}  ## son run'ın sıralama sonucu (Leaderboard.submit): rank, total, score, best
var run_seed: int = 0
var kills_banked: int = 0        ## kalıcı istatistiğe dalga sonlarında eklenmiş öldürme (run sonunda kalanı eklenir)
var win_recorded: bool = false  ## 20. dalga kazanıldı (sonsuz moda geçilse de galibiyet sayılır)
var event_material_bonus: float = 0.0   ## kan ayı / lanetli dalga (RunEvents yazar)
var combo_bonus: float = 0.0   ## kombo 50+: malzeme +%20 (PlayerActions yazar)
var kills_by_type: Dictionary = {}   ## kod defteri için tür başına öldürme (run sonunda meta'ya eklenir)
var daily_date: String = ""          ## günlük meydan okuma run'ı ise tarih
var weekly_week: String = ""         ## haftalık meydan okuma run'ı ise hafta ("W2918")
var weekly_mutators: Array = []      ## o haftanın kuralları (kayıttan dönüşte yeniden kurulur)
var last_gem_reward: int = 0
var last_pass_xp: int = 0     ## son run'ın Sezon Bileti puanı
var ach: Dictionary = {}        ## başarım sayaçları (yakın öldürme, taret öldürme...)
var resumed: bool = false       ## kayıttan devam edildi (oyun sahnesi doğrudan mağazaya gider)

var rng := RandomNumberGenerator.new()
var _rules_cache: Dictionary = {}
var _rules_level: int = -1


func start_new_run(p_character_id: StringName, p_danger: int) -> void:
	is_active = true
	EndlessCurse.clear()
	Adaptation.clear()
	Weekly.clear()
	weekly_week = ""
	weekly_mutators = []
	tutorial = false
	character_id = p_character_id
	danger = clampi(p_danger, WAVE_CONFIG.min_danger(), WAVE_CONFIG.max_danger())
	_rules_cache = {}
	_rules_level = -1
	wave = 1
	endless = false
	boss_chests = 0
	materials = MetaProgress.starting_materials()   # Sığınak: Cephanelik
	banked_materials = 0
	xp = 0.0
	level = 0
	pending_level_ups = 0
	pending_wave_rewards = 0
	current_hp = -1.0
	stat_bonuses = {}
	weapons = []
	items = {}
	shop_offers = []
	shop_wave = 0
	win_recorded = false
	kills_banked = 0
	resumed = false
	ach = {}
	kills_by_type = {}
	daily_date = ""
	reroll_count = 0
	levelup_reroll_count = 0
	revive_used = false
	ad_revive_used = false
	kit_revive_used = false
	boosts_applied = false
	ad_reroll_wave = -1
	kills = 0
	boss_kills = 0
	last_rank = {}
	run_seed = randi()
	rng.seed = run_seed
	SaveManager.clear_run()


func get_config() -> WaveConfig:
	return WAVE_CONFIG


func get_danger() -> DangerLevelData:
	return WAVE_CONFIG.get_danger(danger)


## Tehlike kuralları önbelleğini boşaltır (haftalık kopya kurulunca)
func invalidate_rules() -> void:
	_rules_level = -1


## Tehlike kademesinin kuralları (asit gölü, görüş yarıçapı, tür ağırlıkları...)
func danger_rules() -> Dictionary:
	if _rules_level != danger:
		_rules_level = danger
		_rules_cache = get_danger().collect_rules()
		var theme := MapDB.get_map(map_id)
		if theme:
			for k in theme.spawn_rules:
				_rules_cache[k] = float(_rules_cache.get(k, 1.0)) * float(theme.spawn_rules[k])
	return _rules_cache


func get_character() -> CharacterData:
	return CharacterDB.get_character(String(character_id))


# ---------------- Eşyalar ----------------

func add_item(id: String) -> void:
	items[id] = int(items.get(id, 0)) + 1
	Events.stats_changed.emit()


## Eşyaların toplam statları
func item_stats() -> StatBlock:
	var b := StatBlock.new()
	for id in items:
		var it := ItemDB.get_item(str(id))
		if it:
			b.add_block(it.stats, float(items[id]))
	return b


## Taşınan eşyalardaki özel etiket sayısı (ör. "turret_damage": Takım Çantası)
func item_tag_count(tag: String) -> int:
	var n := 0
	for id in items:
		var it := ItemDB.get_item(str(id))
		if it and tag in it.tags:
			n += int(items[id])
	return n


# ---------------- Ekonomi / XP ----------------

## Yerden toplanan malzeme. Önceki dalgadan kalan "banka" varsa her toplamada
## aynı miktar kadar bonus verir (banka bitene kadar toplananlar ikiye katlanır).
func collect_material(value: int) -> void:
	# Kurye: +%10, tehlike kademesi: ×1.03^n (kesirli kısım ihtimalle)
	var mult := (1.0 + (get_character().material_gain_pct + MetaProgress.bonus_material_pct()) / 100.0 + combo_bonus + event_material_bonus + 0.5 * item_tag_count("material_50")) * get_danger().material_multiplier \
			* get_config().material_multiplier(wave)   # dalga süresi kademesine göre denge
	if mult > 1.0:
		var extra := value * (mult - 1.0)
		value += int(extra) + (1 if rng.randf() < fmod(extra, 1.0) else 0)
	var bonus := mini(banked_materials, value)
	if bonus > 0:
		banked_materials -= bonus
		Events.bank_changed.emit(banked_materials)
	add_materials(value + bonus)


## Dalga sonunda yerde kalan malzemeyi bankaya aktarır.
func bank_leftovers(amount: int) -> void:
	var carried := int(round(amount * WAVE_CONFIG.leftover_material_carry))
	if carried > 0:
		banked_materials += carried
		Events.bank_changed.emit(banked_materials)


## Toplanan malzeme hem para hem XP sayılır.
func add_materials(amount: int) -> void:
	materials += amount
	xp += amount / WAVE_CONFIG.material_drop_chance(wave)
	var required := xp_required()
	while xp >= required:
		xp -= required
		level += 1
		pending_level_ups += 1
		Events.level_up.emit(level)
		required = xp_required()
	Events.materials_changed.emit(materials)
	Events.xp_changed.emit(xp, required, level)


func spend_materials(amount: int) -> bool:
	if materials < amount:
		return false
	materials -= amount
	Events.materials_changed.emit(materials)
	return true


## Level-up seçimini uygular
func apply_upgrade(stat: StringName, amount: float) -> void:
	var key := String(stat)
	stat_bonuses[key] = float(stat_bonuses.get(key, 0.0)) + amount
	Events.stats_changed.emit()


func xp_required() -> float:
	return WAVE_CONFIG.xp_required(level)


# ---------------- Silahlar ----------------

func max_weapon_slots() -> int:
	return mini(get_character().max_weapon_slots + MetaProgress.extra_weapon_slots(), GameConst.MAX_WEAPONS)


func has_weapon_slot() -> bool:
	return weapons.size() < max_weapon_slots()


func add_weapon(family: String, tier: int = 1) -> bool:
	if not has_weapon_slot():
		return false
	weapons.append({"family": family, "tier": tier})
	Events.weapons_changed.emit()
	return true


func remove_weapon(index: int) -> void:
	if index >= 0 and index < weapons.size():
		weapons.remove_at(index)
		Events.weapons_changed.emit()


## Aynı aile ve tier'daki başka bir silahın indeksi (yoksa -1)
func find_merge_partner(index: int) -> int:
	var w: Dictionary = weapons[index]
	if int(w["tier"]) >= GameConst.MAX_TIER:
		return -1
	for i in weapons.size():
		if i != index and weapons[i]["family"] == w["family"] and int(weapons[i]["tier"]) == int(w["tier"]):
			return i
	return -1


## İki aynı silahı birleştirip bir üst tier yapar.
func merge_weapons(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= weapons.size() or b >= weapons.size():
		return false
	var wa: Dictionary = weapons[a]
	var wb: Dictionary = weapons[b]
	if wa["family"] != wb["family"] or int(wa["tier"]) != int(wb["tier"]) or int(wa["tier"]) >= GameConst.MAX_TIER:
		return false
	wa["tier"] = int(wa["tier"]) + 1
	weapons.remove_at(b)
	Events.weapons_changed.emit()
	return true


# ---------------- Dalga ----------------

func is_final_wave() -> bool:
	return not endless and wave >= WAVE_CONFIG.total_waves


func complete_wave() -> void:
	wave += 1
	pending_wave_rewards += 1
	reroll_count = 0
	levelup_reroll_count = 0
	current_hp = -1.0


# ---------------- Kayıt ----------------

func save_to_disk() -> void:
	if is_active:
		SaveManager.save_run(to_dict())


func load_from_disk() -> bool:
	var data := SaveManager.load_run()
	if data.is_empty():
		return false
	from_dict(data)
	return true


func end_run(victory: bool = false) -> void:
	if is_active:
		if wave >= 1 and kills > 0:   # sıralamaya gir (Leaderboard: dalga, öldürme, boss, tehlike)
			last_rank = Leaderboard.submit(String(character_id), danger, wave, kills, boss_kills, daily_date != "", weekly_week)
		_record_meta(victory)
	is_active = false
	SaveManager.clear_run()


## 20. dalga zaferi: galibiyeti hemen kaydeder (oyuncu sonsuz moda devam edebilir)
func record_win() -> void:
	if win_recorded:
		return
	win_recorded = true
	_unlock_next_danger()
	var stats: Dictionary = SaveManager.meta.get("stats", {})
	stats["wins"] = int(stats.get("wins", 0)) + 1
	SaveManager.meta["stats"] = stats
	SaveManager.save_meta()


## 20. dalgayı bitirmek bir sonraki tehlike kademesini açar; karakterin en iyi kademesi saklanır
func _unlock_next_danger() -> void:
	var meta := SaveManager.meta
	var next := mini(danger + 1, WAVE_CONFIG.max_danger())
	if next > int(meta.get("max_danger_unlocked", 0)):
		meta["max_danger_unlocked"] = next
		print("[Vlys] Tehlike %d açıldı" % next)
	var best: Dictionary = meta.get("character_best_danger", {})
	best[String(character_id)] = maxi(int(best.get(String(character_id), -1)), danger)
	meta["character_best_danger"] = best


func is_danger_unlocked(level: int) -> bool:
	return Achievements.unlock_all_for_test() or level <= maxi(int(SaveManager.meta.get("max_danger_unlocked", 0)), WAVE_CONFIG.min_danger())


## Sonsuz moda geç
func start_endless() -> void:
	endless = true


## Dalga sonu: en iyi dalga ve öldürmeler hemen kalıcı istatistiğe yazılır (run bitmeden; uygulama kapansa da
## sayılır). Bu dalgada kilidi açılan karakterlerin id'lerini döndürür.
func bank_progress() -> Array:
	var before := _unlocked_chars()
	var stats: Dictionary = SaveManager.meta.get("stats", {})
	stats["best_wave"] = maxi(int(stats.get("best_wave", 0)), wave)
	stats["kills"] = int(stats.get("kills", 0)) + maxi(kills - kills_banked, 0)
	kills_banked = kills
	SaveManager.meta["stats"] = stats
	SaveManager.save_meta()
	var out: Array = []
	for id in _unlocked_chars():
		if not (id in before):
			out.append(id)
			print("[Vlys] Karakter açıldı: %s" % id)
	return out


func _unlocked_chars() -> Array:
	var out: Array = []
	for id: String in CharacterDB.IDS:
		if CharacterDB.is_unlocked(CharacterDB.get_character(id)):
			out.append(id)
	return out


## Kalıcı istatistikler (karakter kilitleri bunlara bakar)
func _record_meta(victory: bool) -> void:
	MetaProgress.add_codex_kills(kills_by_type)
	kills_by_type = {}
	var daily_first := false
	if daily_date != "":
		daily_first = MetaProgress.record_daily(daily_date, wave, kills)
	last_gem_reward = MetaProgress.run_gem_reward(wave, victory or win_recorded, get_danger(), daily_first)
	if last_gem_reward > 0:
		SaveManager.meta["gems"] = int(SaveManager.meta.get("gems", 0)) + last_gem_reward
		print("[Vlys] Elmas kazanıldı: %d" % last_gem_reward)
	last_pass_xp = SeasonPass.run_xp(wave, kills, boss_kills, victory or win_recorded)
	SeasonPass.add_xp(last_pass_xp)
	print("[Vlys] Sezon Bileti puanı: +%d (kademe %d / %d)" % [last_pass_xp, SeasonPass.tier(), SeasonPass.TIERS])
	var stats: Dictionary = SaveManager.meta.get("stats", {})
	stats["runs"] = int(stats.get("runs", 0)) + 1
	stats["kills"] = int(stats.get("kills", 0)) + maxi(kills - kills_banked, 0)
	kills_banked = kills
	stats["best_wave"] = maxi(int(stats.get("best_wave", 0)), wave)
	if victory and not win_recorded:
		stats["wins"] = int(stats.get("wins", 0)) + 1
	SaveManager.meta["stats"] = stats
	SaveManager.save_meta()


func to_dict() -> Dictionary:
	return {
		"character_id": String(character_id),
		"danger": danger,
		"map_id": map_id,
		"wave": wave,
		"endless": endless,
		"materials": materials,
		"banked_materials": banked_materials,
		"xp": xp,
		"level": level,
		"pending_level_ups": pending_level_ups,
		"pending_wave_rewards": pending_wave_rewards,
		"boss_chests": boss_chests,
		"stat_bonuses": stat_bonuses,
		"weapons": weapons,
		"items": items,
		"shop_offers": shop_offers,
		"shop_wave": shop_wave,
		"win_recorded": win_recorded,
		"kills_banked": kills_banked,
		"ach": ach,
		"kills_by_type": kills_by_type,
		"daily_date": daily_date,
		"weekly_week": weekly_week,
		"weekly_mutators": weekly_mutators,
		"revive_used": revive_used,
		"ad_revive_used": ad_revive_used,
		"kit_revive_used": kit_revive_used,
		"boosts_applied": boosts_applied,
		"ad_reroll_wave": ad_reroll_wave,
		"kills": kills,
		"boss_kills": boss_kills,
		"run_seed": run_seed,
		"rng_state": str(rng.state),
	}


func from_dict(d: Dictionary) -> void:
	is_active = true
	character_id = StringName(str(d.get("character_id", "")))
	danger = int(d.get("danger", d.get("difficulty", 0)))
	map_id = str(d.get("map_id", "city"))
	kills_by_type = d.get("kills_by_type", {})
	daily_date = str(d.get("daily_date", ""))
	weekly_week = str(d.get("weekly_week", ""))
	weekly_mutators = d.get("weekly_mutators", [])
	Weekly.activate(weekly_week, weekly_mutators)
	_rules_level = -1
	wave = int(d.get("wave", 1))
	endless = bool(d.get("endless", false))
	materials = int(d.get("materials", 0))
	banked_materials = int(d.get("banked_materials", 0))
	xp = float(d.get("xp", 0.0))
	level = int(d.get("level", 0))
	pending_level_ups = int(d.get("pending_level_ups", 0))
	pending_wave_rewards = int(d.get("pending_wave_rewards", 0))
	boss_chests = int(d.get("boss_chests", 0))
	current_hp = -1.0
	stat_bonuses = d.get("stat_bonuses", {})
	weapons = []
	for w in d.get("weapons", []):   # JSON sayıları float döner, int'e çeviriyoruz
		if not WeaponDB.exists(str(w.get("family", ""))):
			continue   # oyundan kaldırılmış silah (eski kayıt)
		var entry := {"family": str(w.get("family", "")), "tier": int(w.get("tier", 1))}
		if bool(w.get("evo", false)):
			entry["evo"] = true
		weapons.append(entry)
	items = {}
	var raw_items: Dictionary = d.get("items", {})
	for k in raw_items:
		items[k] = int(raw_items[k])
	shop_offers = []
	for o in d.get("shop_offers", []):
		var offer: Dictionary = o
		if offer.get("type", "") == "weapon" and not WeaponDB.exists(str(offer.get("family", ""))):
			continue
		offer["price"] = int(offer.get("price", 1))
		if offer.has("tier"):
			offer["tier"] = int(offer["tier"])
		shop_offers.append(offer)
	shop_wave = int(d.get("shop_wave", 0))
	win_recorded = bool(d.get("win_recorded", false))
	kills_banked = int(d.get("kills_banked", 0))
	ach = {}
	var raw_ach: Dictionary = d.get("ach", {})
	for k in raw_ach:
		ach[k] = int(raw_ach[k])
	resumed = true
	reroll_count = 0
	revive_used = bool(d.get("revive_used", false))
	ad_revive_used = bool(d.get("ad_revive_used", false))
	kit_revive_used = bool(d.get("kit_revive_used", false))
	boosts_applied = bool(d.get("boosts_applied", true))
	ad_reroll_wave = int(d.get("ad_reroll_wave", -1))
	kills = int(d.get("kills", 0))
	boss_kills = int(d.get("boss_kills", 0))
	run_seed = int(d.get("run_seed", 0))
	rng.seed = run_seed
	var state_str := str(d.get("rng_state", ""))
	if state_str.is_valid_int():
		rng.state = state_str.to_int()
