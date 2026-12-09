class_name MetaProgress
extends RefCounted
## Kalıcı ilerleme (SaveManager.meta üzerinde):
##  - ELMAS: run sonunda dalga × tehlike çarpanı (+ zafer / günlük bonus)
##  - ZOMBİ KOD DEFTERİ: tür başına öldürme sayısı. 25'te kart açılır, 250'de ustalık: kalıcı +%1 hasar
##  - SIĞINAK: elmasla kalıcı yapılar (Atölye, Revir, Cephanelik, Bahçe)
##  - GÜNLÜK MEYDAN OKUMA: tarihe bağlı sabit karakter/silah/harita/tehlike + yerel skor tablosu

const CODEX_DISCOVER := 25
const CODEX_MASTER := 250
const CODEX_IDS := ["runner", "crawler", "bloater", "spitter", "armored", "fatty", "brute", "screamer", "riot",
	"digger", "leech", "ghost", "dog", "boss_tanker", "boss_bile", "boss_butcher", "boss_mother", "boss_apex",
	"boss_hive", "boss_shade", "boss_rottank"]

## id: {max, base_cost, step}  -> seviye n'nin fiyatı = base_cost + step * (n-1)
const BUILDINGS := {
	"workshop": {"max": 1, "base": 80, "step": 0},
	"infirmary": {"max": 5, "base": 20, "step": 15},
	"armory": {"max": 5, "base": 15, "step": 10},
	"garden": {"max": 3, "base": 30, "step": 20},
	"training": {"max": 10, "base": 40, "step": 15},
	"scavenger": {"max": 5, "base": 50, "step": 25},
	"lookout": {"max": 5, "base": 35, "step": 20},
}

## MARKET takviyeleri (tek kullanımlık). Sahip olunanlar sonraki run'da kendiliğinden kullanılır.
## Günlük / haftalık meydan okumada kullanılmaz (adil sıralama).
const BOOSTS := {
	"revive_kit": 120,    ## ölünce (reklamla canlanma yoksa / reddedilirse) %50 canla kalk
	"supply_crate": 60,   ## run başında +50 malzeme
	"weapon_kit": 90,     ## başlangıç silahı Tier II başlar
}
const SUPPLY_CRATE_MATERIALS := 50


# ---------------- Elmas ----------------

static func gems() -> int:
	return int(SaveManager.meta.get("gems", 0))


## Run sonu elmas ödülü
static func run_gem_reward(wave: int, victory: bool, danger: DangerLevelData, daily: bool) -> int:
	var g := int(floor(maxi(wave - 1, 0) * danger.gem_reward_multiplier))
	if victory:
		g += 15
	if daily:
		g += 5
	return g


# ---------------- Kod defteri ----------------

static func codex() -> Dictionary:
	if not SaveManager.meta.has("codex"):
		SaveManager.meta["codex"] = {}
	return SaveManager.meta["codex"]


static func codex_kills(id: String) -> int:
	return int(codex().get(id, 0))


static func add_codex_kills(by_type: Dictionary) -> void:
	var c := codex()
	for id in by_type:
		var before := int(c.get(id, 0))
		var after := before + int(by_type[id])
		c[id] = after
		if before < CODEX_DISCOVER and after >= CODEX_DISCOVER:
			print("[Vlys] Kod defteri: %s keşfedildi" % id)
		if before < CODEX_MASTER and after >= CODEX_MASTER:
			print("[Vlys] Kod defteri: %s ustalık" % id)


static func codex_mastered() -> int:
	var n := 0
	for id in CODEX_IDS:
		if codex_kills(id) >= CODEX_MASTER:
			n += 1
	return n


## Kalıcı hasar bonusu (%): ustalaşılan her kart +1
static func codex_damage_pct() -> float:
	return float(codex_mastered())


# ---------------- Sığınak ----------------

static func building_level(id: String) -> int:
	var b: Dictionary = SaveManager.meta.get("shelter", {})
	return int(b.get(id, 0))


static func building_cost(id: String) -> int:
	var def: Dictionary = BUILDINGS[id]
	var lv := building_level(id)
	if lv >= int(def["max"]):
		return -1
	return int(def["base"]) + int(def["step"]) * lv


static func upgrade_building(id: String) -> bool:
	var cost := building_cost(id)
	if cost < 0 or not SaveManager.spend_gems(cost):
		return false
	if not SaveManager.meta.has("shelter"):
		SaveManager.meta["shelter"] = {}
	SaveManager.meta["shelter"][id] = building_level(id) + 1
	SaveManager.save_meta()
	print("[Vlys] Sığınak: %s seviye %d" % [id, building_level(id)])
	return true


static func extra_weapon_slots() -> int:
	return building_level("workshop")


static func bonus_max_hp() -> float:
	return 2.0 * building_level("infirmary")


static func starting_materials() -> int:
	return 10 * building_level("armory")


static func bonus_regen() -> float:
	return float(building_level("garden"))


## Talim Alanı: seviye başına +%1 hasar
static func bonus_damage_pct() -> float:
	return float(building_level("training"))


## Hurdacı: seviye başına +%3 malzeme
static func bonus_material_pct() -> float:
	return 3.0 * building_level("scavenger")


## Gözetleme Kulesi: seviye başına +3 şans
static func bonus_luck() -> float:
	return 3.0 * building_level("lookout")


# ---------------- Market takviyeleri ----------------

static func boost_count(id: String) -> int:
	return int((SaveManager.meta.get("boosts", {}) as Dictionary).get(id, 0))


static func buy_boost(id: String) -> bool:
	if not BOOSTS.has(id) or not SaveManager.spend_gems(int(BOOSTS[id])):
		return false
	var b: Dictionary = SaveManager.meta.get("boosts", {})
	b[id] = int(b.get(id, 0)) + 1
	SaveManager.meta["boosts"] = b
	SaveManager.save_meta()
	print("[Vlys] Market: %s alındı (%d)" % [id, boost_count(id)])
	return true


## Takviyeyi harca (varsa). Meydan okuma run'larında harcanmaz.
static func use_boost(id: String) -> bool:
	if boost_count(id) <= 0 or RunState.daily_date != "" or RunState.weekly_week != "":
		return false
	var b: Dictionary = SaveManager.meta.get("boosts", {})
	b[id] = int(b[id]) - 1
	SaveManager.meta["boosts"] = b
	SaveManager.save_meta()
	print("[Vlys] Takviye kullanıldı: %s (kalan %d)" % [id, boost_count(id)])
	return true


# ---------------- Günlük meydan okuma ----------------

static func today() -> String:
	return Time.get_date_string_from_system()


## Bugünün sabit kurgusu: {character, weapon, map, danger, seed}
static func daily_setup(date: String = "") -> Dictionary:
	if date == "":
		date = today()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("vlys-daily-" + date)
	var cid: String = CharacterDB.IDS[rng.randi() % CharacterDB.IDS.size()]
	var c := CharacterDB.get_character(cid)
	var weapon: String = c.starting_weapon_options[rng.randi() % c.starting_weapon_options.size()]
	var map: String = MapDB.IDS[rng.randi() % MapDB.IDS.size()]
	return {"date": date, "character": cid, "weapon": weapon, "map": map, "danger": rng.randi_range(1, 3), "seed": rng.randi()}


## Günlük run'ı başlatır (RunState'i kurar; sahne geçişini çağıran yapar)
static func start_daily_run() -> void:
	var d := daily_setup()
	RunState.start_new_run(StringName(d["character"]), int(d["danger"]))
	RunState.map_id = d["map"]
	RunState.daily_date = d["date"]
	RunState.run_seed = int(d["seed"])
	RunState.rng.seed = RunState.run_seed
	RunState.add_weapon(d["weapon"], 1)
	print("[Vlys] Günlük meydan okuma: %s | %s | %s | tehlike %d" % [d["character"], d["weapon"], d["map"], d["danger"]])


static func daily_scores() -> Dictionary:
	if not SaveManager.meta.has("daily"):
		SaveManager.meta["daily"] = {}
	return SaveManager.meta["daily"]


## Skor: dalga × 1000 + öldürme
static func record_daily(date: String, wave: int, kills: int) -> bool:
	var scores := daily_scores()
	var score := wave * 1000 + kills
	var prev: Dictionary = scores.get(date, {})
	var first := prev.is_empty()
	if first or score > int(prev.get("score", 0)):
		scores[date] = {"score": score, "wave": wave, "kills": kills}
	# eski kayıtları buda (son 14 gün)
	var keys := scores.keys()
	keys.sort()
	while keys.size() > 14:
		scores.erase(keys.pop_front())
	print("[Vlys] Günlük skor: %d (dalga %d)" % [score, wave])
	return first
