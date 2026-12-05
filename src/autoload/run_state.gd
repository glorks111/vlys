extends Node
## Devam eden run'ın tüm verisi. Sahne değişse de yaşar, JSON'a çevrilip kaydedilebilir.
## Oyun mantığı (Game sahnesi) bu verileri okur/yazar; UI Events üzerinden güncellenir.

const WAVE_CONFIG: WaveConfig = preload("res://data/difficulty/wave_config.tres")

var is_active: bool = false
var character_id: StringName = &""
var difficulty: int = 0
var wave: int = 1
var endless: bool = false

var materials: int = 0
var banked_materials: int = 0   ## Dalga sonunda yerde kalan malzeme; sonraki dalgada bonus olarak verilir.
var xp: float = 0.0
var level: int = 0
var pending_level_ups: int = 0

var current_hp: float = -1.0    ## -1 = dalga başında maks can.
var stat_bonuses: Dictionary = {}   ## stat_key -> float (level-up'lardan gelen kalıcı artışlar)
var weapons: Array = []         ## [{"family": "pistol", "tier": 1}, ...] en fazla GameConst.MAX_WEAPONS
var items: Dictionary = {}      ## item_id -> adet
var locked_shop: Array = []     ## kilitli mağaza ürünlerinin id'leri
var reroll_count: int = 0
var levelup_reroll_count: int = 0
var revive_used: bool = false
var kills: int = 0
var run_seed: int = 0

var rng := RandomNumberGenerator.new()


func start_new_run(p_character_id: StringName, p_difficulty: int) -> void:
	is_active = true
	character_id = p_character_id
	difficulty = p_difficulty
	wave = 1
	endless = false
	materials = 0
	banked_materials = 0
	xp = 0.0
	level = 0
	pending_level_ups = 0
	current_hp = -1.0
	stat_bonuses = {}
	weapons = []
	items = {}
	locked_shop = []
	reroll_count = 0
	levelup_reroll_count = 0
	revive_used = false
	kills = 0
	run_seed = randi()
	rng.seed = run_seed
	SaveManager.clear_run()


func get_config() -> WaveConfig:
	return WAVE_CONFIG


# ---------------- Ekonomi / XP ----------------

## Yerden toplanan malzeme. Önceki dalgadan kalan "banka" varsa her toplamada
## aynı miktar kadar bonus verir (banka bitene kadar toplananlar ikiye katlanır).
func collect_material(value: int) -> void:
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
	xp += amount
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

func has_weapon_slot() -> bool:
	return weapons.size() < GameConst.MAX_WEAPONS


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


func end_run() -> void:
	is_active = false
	SaveManager.clear_run()


func to_dict() -> Dictionary:
	return {
		"character_id": String(character_id),
		"difficulty": difficulty,
		"wave": wave,
		"endless": endless,
		"materials": materials,
		"banked_materials": banked_materials,
		"xp": xp,
		"level": level,
		"pending_level_ups": pending_level_ups,
		"stat_bonuses": stat_bonuses,
		"weapons": weapons,
		"items": items,
		"locked_shop": locked_shop,
		"revive_used": revive_used,
		"kills": kills,
		"run_seed": run_seed,
		"rng_state": str(rng.state),
	}


func from_dict(d: Dictionary) -> void:
	is_active = true
	character_id = StringName(str(d.get("character_id", "")))
	difficulty = int(d.get("difficulty", 0))
	wave = int(d.get("wave", 1))
	endless = bool(d.get("endless", false))
	materials = int(d.get("materials", 0))
	banked_materials = int(d.get("banked_materials", 0))
	xp = float(d.get("xp", 0.0))
	level = int(d.get("level", 0))
	pending_level_ups = int(d.get("pending_level_ups", 0))
	current_hp = -1.0
	stat_bonuses = d.get("stat_bonuses", {})
	weapons = []
	for w in d.get("weapons", []):   # JSON sayıları float döner, int'e çeviriyoruz
		weapons.append({"family": str(w.get("family", "")), "tier": int(w.get("tier", 1))})
	items = {}
	var raw_items: Dictionary = d.get("items", {})
	for k in raw_items:
		items[k] = int(raw_items[k])
	locked_shop = d.get("locked_shop", [])
	reroll_count = 0
	revive_used = bool(d.get("revive_used", false))
	kills = int(d.get("kills", 0))
	run_seed = int(d.get("run_seed", 0))
	rng.seed = run_seed
	var state_str := str(d.get("rng_state", ""))
	if state_str.is_valid_int():
		rng.state = state_str.to_int()
