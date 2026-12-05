extends Node
## Yerel kayıt sistemi.
## - meta.json : kalıcı ilerleme (Elmas, açılan karakter/silahlar, başarımlar, satın alımlar...)
## - run.json  : devam eden run. Her dalga sonunda yazılır; uygulama kapanırsa oradan devam edilir.
## Yazma işlemi önce .tmp dosyasına yapılır, sonra yeniden adlandırılır (yarım kalan kayıt bozulmasın).

const META_PATH := "user://meta.json"
const RUN_PATH := "user://run.json"
const SAVE_VERSION := 1

var meta: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	meta = _default_meta()
	var loaded := _read_json(META_PATH)
	if not loaded.is_empty():
		_deep_merge(meta, loaded)
	_migrate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_meta()


# ---------------- META ----------------

func _default_meta() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"gems": 0,
		"unlocked_characters": ["butcher", "engineer", "veteran"],
		"unlocked_weapons": ["knife", "sword", "pistol", "smg"],
		"max_danger_unlocked": 0,
		"character_best_danger": {},
		"permanent_upgrades": {},
		"achievements": {},
		"daily_quests": {"date": "", "quests": []},
		"stats": {"runs": 0, "wins": 0, "kills": 0, "best_wave": 0},
		"purchases": {"remove_ads": false, "owned_skins": []},
		"ads": {"runs_since_interstitial": 0, "free_rerolls_date": "", "free_rerolls_used": 0},
	}


func save_meta() -> void:
	_write_json(META_PATH, meta)


func add_gems(amount: int) -> void:
	meta["gems"] = int(meta["gems"]) + amount
	save_meta()


func spend_gems(amount: int) -> bool:
	if int(meta["gems"]) < amount:
		return false
	meta["gems"] = int(meta["gems"]) - amount
	save_meta()
	return true


func _migrate() -> void:
	# İleride kayıt formatı değişirse eski sürümleri burada dönüştürün.
	meta["version"] = SAVE_VERSION


# ---------------- RUN ----------------

func has_run_save() -> bool:
	return FileAccess.file_exists(RUN_PATH)


func save_run(data: Dictionary) -> void:
	_write_json(RUN_PATH, data)


func load_run() -> Dictionary:
	return _read_json(RUN_PATH)


func clear_run() -> void:
	if FileAccess.file_exists(RUN_PATH):
		DirAccess.remove_absolute(RUN_PATH)


# ---------------- Yardımcılar ----------------

func _write_json(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Kayıt yazılamadı: %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		# Yeniden adlandırma sırasında kapanmışsa .tmp kalmış olabilir.
		if FileAccess.file_exists(path + ".tmp"):
			path += ".tmp"
		else:
			return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## Varsayılan sözlüğün üzerine yüklenen veriyi yazar; yeni eklenen alanlar kaybolmaz.
func _deep_merge(target: Dictionary, source: Dictionary) -> void:
	for key in source:
		if target.has(key) and target[key] is Dictionary and source[key] is Dictionary:
			_deep_merge(target[key], source[key])
		else:
			target[key] = source[key]
