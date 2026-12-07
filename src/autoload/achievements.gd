extends Node
## Başarımlar ve kilitler (autoload "Achievements").
## - report(stat, değer): sayaç hedefi geçtiyse başarımı açar, kaydeder, bildirim gösterir.
## - Silah/eşya/karakter kilitleri: bir başarımın ödülü olan şey, o başarım açılana kadar kilitlidir.
## - Test: GameConst.TEST_UNLOCK_ALL veya başarımlar ekranındaki "test: hepsini aç" anahtarı.
## Kayıt: SaveManager.meta["achievements"] = {id: true}, meta["achievement_progress"] = {stat: en iyi değer}

signal unlocked(a: AchievementData)

const TABLE_PATH := "res://data/achievements/achievements.tres"

var table: AchievementTable
var _weapon_req: Dictionary = {}   # family -> achievement id
var _item_req: Dictionary = {}
var _char_req: Dictionary = {}
var _toast: AchievementToast


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	table = load(TABLE_PATH) as AchievementTable
	for a in table.achievements:
		for w in a.reward_weapons:
			_weapon_req[w] = a.id
		for it in a.reward_items:
			_item_req[it] = a.id
		for c in a.reward_characters:
			_char_req[c] = a.id
	_toast = AchievementToast.new()
	add_child(_toast)


## Başarım dışı bildirim (günlük görev, silah evrimi)
func toast(title: String, body: String) -> void:
	_toast.show_text(title, body)


func all() -> Array[AchievementData]:
	return table.achievements


func get_achievement(id: StringName) -> AchievementData:
	for a in table.achievements:
		if a.id == id:
			return a
	return null


func is_unlocked(id: StringName) -> bool:
	return bool((SaveManager.meta.get("achievements", {}) as Dictionary).get(String(id), false))


func unlocked_count() -> int:
	var n := 0
	for a in table.achievements:
		if is_unlocked(a.id):
			n += 1
	return n


func progress(a: AchievementData) -> int:
	return int((SaveManager.meta.get("achievement_progress", {}) as Dictionary).get(String(a.stat), 0))


## Sayaç bildir (en iyi değer saklanır). Hedefi geçen başarımlar açılır.
func report(stat: StringName, value: int) -> void:
	var prog: Dictionary = SaveManager.meta.get("achievement_progress", {})
	var key := String(stat)
	var dirty := false
	if value > int(prog.get(key, 0)):
		prog[key] = value
		SaveManager.meta["achievement_progress"] = prog
		dirty = true
	for a in table.achievements:
		if a.stat == stat and value >= a.target and not is_unlocked(a.id):
			_unlock(a)
			dirty = true
	if dirty:
		SaveManager.save_meta()


func _unlock(a: AchievementData) -> void:
	var done: Dictionary = SaveManager.meta.get("achievements", {})
	done[String(a.id)] = true
	SaveManager.meta["achievements"] = done
	print("[Vlys] Başarım açıldı: %s" % a.id)
	_toast.show_achievement(a)
	unlocked.emit(a)


## Ödüllerin okunur listesi: "Elektrikli Testere, Takım Çantası"
func reward_text(a: AchievementData) -> String:
	var parts: PackedStringArray = []
	for w in a.reward_weapons:
		parts.append(WeaponDB.name_of(w))
	for it in a.reward_items:
		var data := ItemDB.get_item(it)
		if data:
			parts.append(tr(data.name_key))
	for c in a.reward_characters:
		var ch := CharacterDB.get_character(c)
		if ch:
			parts.append(tr(ch.name_key))
	return ", ".join(parts)


# ---------------- Kilitler ----------------

func unlock_all_for_test() -> bool:
	return GameConst.TEST_UNLOCK_ALL or bool(SaveManager.meta.get("test_unlock_all", false))


func set_test_unlock_all(on: bool) -> void:
	SaveManager.meta["test_unlock_all"] = on
	SaveManager.save_meta()


func is_weapon_unlocked(family: String) -> bool:
	return unlock_all_for_test() or not _weapon_req.has(family) or is_unlocked(_weapon_req[family])


func is_item_unlocked(id: String) -> bool:
	return unlock_all_for_test() or not _item_req.has(id) or is_unlocked(_item_req[id])


func is_character_unlocked(id: String) -> bool:
	return unlock_all_for_test() or not _char_req.has(id) or is_unlocked(_char_req[id])


## Bu şeyi açan başarım (yoksa null)
func requirement_for(kind: String, id: String) -> AchievementData:
	var req: Dictionary = {"weapon": _weapon_req, "item": _item_req, "character": _char_req}.get(kind, {})
	return get_achievement(req[id]) if req.has(id) else null
