class_name Weekly
extends RefCounted
## Haftalık Meydan Okuma: her hafta (UTC, pazartesi başlar) herkese aynı harita, tehlike, tohum ve 3 kural değiştirici.
## Karakter ve başlangıç silahı serbest (build çeşitliliği). Skorlar ayrı haftalık sıralamaya gider (yerel + dünya).
## Etkiler: tehlike kademesinin kopyası (WaveConfig.override_danger) + çarpanlar + kod içi DangerModifier'lar,
## oyuncu statları (refresh_stats -> apply_stats) ve birkaç kanca (boss canı, can yenileme, boss sandığı).

## Kural değiştiriciler. Her hafta bunlardan 3'ü seçilir.
const MUTATORS: Array[StringName] = [&"horde", &"tanky", &"inflation", &"elites", &"glass", &"fast",
	&"explosive", &"acid", &"vampire", &"night", &"bigboss", &"lucky"]

## Haftalık run başlatılmak üzere (Haftalık ekranı -> karakter seçimi). Karakter seçimi bunu okur.
static var pending: bool = false
static var _active_week: String = ""
static var _active_mutators: Array[StringName] = []


# ---------------- Hafta hesabı ----------------

## Pazartesi başlayan hafta numarası (UTC; 1970-01-01 perşembe)
static func week_index(unix: float = -1.0) -> int:
	if unix < 0.0:
		unix = Time.get_unix_time_from_system()
	return int(floor((floor(unix / 86400.0) + 3.0) / 7.0))


static func week_id(idx: int = -1) -> String:
	if idx < 0:
		idx = week_index()
	return "W%d" % idx


## Haftanın bitimine kalan saniye
static func seconds_left() -> int:
	var now := Time.get_unix_time_from_system()
	var end_day := float(week_index(now) + 1) * 7.0 - 3.0
	return maxi(int(end_day * 86400.0 - now), 0)


## "8.12 – 14.12" gibi tarih aralığı
static func date_range(idx: int = -1) -> String:
	if idx < 0:
		idx = week_index()
	var start := (float(idx) * 7.0 - 3.0) * 86400.0
	var a := Time.get_date_dict_from_unix_time(int(start))
	var b := Time.get_date_dict_from_unix_time(int(start + 6.0 * 86400.0))
	return "%d.%02d – %d.%02d" % [a["day"], a["month"], b["day"], b["month"]]


## Bu haftanın sabit kurgusu: {week, map, danger, seed, mutators}
static func setup(idx: int = -1) -> Dictionary:
	if idx < 0:
		idx = week_index()
	var forced := GameArgs.value("--weekly-index")   # CI/test: belirli hafta
	if forced != "":
		idx = int(forced)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("vlys-weekly-%d" % idx)
	var pool := MUTATORS.duplicate()
	var muts: Array[StringName] = []
	for i in 3:
		var m: StringName = pool[rng.randi() % pool.size()]
		pool.erase(m)
		muts.append(m)
	var map: String = MapDB.IDS[rng.randi() % MapDB.IDS.size()]
	return {"week": week_id(idx), "map": map, "danger": rng.randi_range(2, 3), "seed": rng.randi(), "mutators": muts}


# ---------------- Run ----------------

static func active() -> bool:
	return _active_week != ""


static func active_week() -> String:
	return _active_week


static func has(m: StringName) -> bool:
	return m in _active_mutators


## start_new_run sonrası: haftalık kurguyu uygular (karakter seçimi çağırır)
static func begin_run(d: Dictionary) -> void:
	pending = false
	RunState.map_id = d["map"]
	RunState.weekly_week = d["week"]
	RunState.weekly_mutators = Array(d["mutators"]).map(func(m: StringName) -> String: return String(m))
	RunState.run_seed = int(d["seed"])
	RunState.rng.seed = RunState.run_seed
	activate(d["week"], d["mutators"])
	if has(&"glass"):
		RunState.apply_upgrade(&"damage_pct", 40.0)
	if has(&"vampire"):
		RunState.apply_upgrade(&"life_steal", 8.0)
	if has(&"lucky"):
		RunState.apply_upgrade(&"luck", 30.0)
	print("[Vlys] Haftalık meydan okuma: %s | %s | tehlike %d | kurallar: %s" % [d["week"], d["map"], int(d["danger"]), ", ".join(PackedStringArray(d["mutators"]))])


## Etkin haftalık kuralları kurar (yeni run ya da kayıttan dönüş). week "" ise temizler.
static func activate(week: String, mutators: Array) -> void:
	_active_week = week
	_active_mutators.clear()
	for m in mutators:
		_active_mutators.append(StringName(m))
	var cfg := RunState.get_config()
	cfg.override_danger = null
	if week == "":
		return
	var base: DangerLevelData = cfg.get_danger(RunState.danger)
	var d: DangerLevelData = base.duplicate()
	d.modifiers = base.modifiers.duplicate()
	if has(&"horde"):
		d.spawn_rate_multiplier *= 1.45
		d.enemy_hp_multiplier *= 0.75
	if has(&"tanky"):
		d.enemy_hp_multiplier *= 1.45
		d.material_multiplier *= 1.35
	if has(&"inflation"):
		d.shop_price_multiplier *= 1.5
		d.material_multiplier *= 1.3
	if has(&"elites"):
		d.elite_wave_chance = 1.0
		d.material_multiplier *= 1.15
	if has(&"fast"):
		d.material_multiplier *= 1.2
		d.telegraph_multiplier *= 0.8
	if has(&"lucky"):
		d.shop_price_multiplier *= 0.8
		d.enemy_damage_multiplier *= 1.3
	var mod := WeeklyMod.new()
	mod.fast = has(&"fast")
	mod.explosive = has(&"explosive")
	mod.acid = has(&"acid")
	d.modifiers.append(mod)
	if has(&"night"):
		var n := NightMod.new()
		n.first_wave = 1
		n.last_wave = cfg.total_waves
		n.odd_waves_only = true
		n.endless_nights = true
		d.modifiers.append(n)
	cfg.override_danger = d
	RunState.invalidate_rules()


static func clear() -> void:
	pending = false
	activate("", [])


## Player.refresh_stats kancası
static func hp_mult() -> float:
	return 0.6 if has(&"glass") else 1.0


static func no_regen() -> bool:
	return has(&"vampire")


static func boss_hp_mult() -> float:
	return 1.4 if has(&"bigboss") else 1.0


## Boss ölünce verilen ek sandık
static func extra_boss_chests() -> int:
	return 1 if has(&"bigboss") else 0


static func mutator_name(m: StringName) -> String:
	return TranslationServer.translate("WEEKLY_MUT_" + String(m).to_upper())


static func mutator_desc(m: StringName) -> String:
	return TranslationServer.translate("WEEKLY_MUT_" + String(m).to_upper() + "_DESC")


# ---------------- Yerel haftalık rekor ----------------

static func bests() -> Dictionary:
	if not SaveManager.meta.has("weekly"):
		SaveManager.meta["weekly"] = {}
	return SaveManager.meta["weekly"]


## Run sonu: bu haftanın rekorunu günceller (son 8 hafta tutulur). Dönen: yeni rekor mu
static func record(week: String, entry: Dictionary) -> bool:
	var b := bests()
	var prev: Dictionary = b.get(week, {})
	var better := prev.is_empty() or int(entry.get("score", 0)) > int(prev.get("score", 0))
	if better:
		b[week] = {"score": int(entry["score"]), "wave": int(entry["wave"]), "kills": int(entry["kills"]), "char": String(entry["char"])}
	var keys := b.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return int(x.substr(1)) < int(y.substr(1)))
	while keys.size() > 8:
		b.erase(keys.pop_front())
	SaveManager.save_meta()
	return better
