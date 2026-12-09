class_name CharacterDB
extends RefCounted
## Karakter kataloğu. Dosyalar: res://data/characters/<id>.tres

const IDS := ["butcher", "engineer", "veteran", "courier", "police", "medic", "farmer", "skater", "chemist", "miner", "cultist", "hunter", "boxer"]
const DEFAULT_ID := "veteran"
const PATH_FORMAT := "res://data/characters/%s.tres"

static var _cache: Dictionary = {}


static func get_character(id: String) -> CharacterData:
	if id == "" or not id in IDS:
		id = DEFAULT_ID
	if _cache.has(id):
		return _cache[id]
	var data := load(PATH_FORMAT % id) as CharacterData
	_cache[id] = data
	return data


static func is_unlocked(c: CharacterData) -> bool:
	if Achievements.unlock_all_for_test() or is_bought(c):
		return true
	if Achievements.requirement_for("character", String(c.id)) != null:
		return Achievements.is_character_unlocked(String(c.id))
	return c.is_unlocked(SaveManager.meta)


## Kilit açma koşulunun metni: "5. dalgaya ulaş"
static func unlock_text(c: CharacterData) -> String:
	var a := Achievements.requirement_for("character", String(c.id))
	if a:
		return TranslationServer.translate("UNLOCK_ACHIEVEMENT").format({"name": TranslationServer.translate(a.name_key), "desc": TranslationServer.translate(a.desc_key)})
	match c.unlock_type:
		CharacterData.Unlock.BEST_WAVE:
			return TranslationServer.translate("UNLOCK_BEST_WAVE").format({"n": c.unlock_value})
		CharacterData.Unlock.TOTAL_KILLS:
			return TranslationServer.translate("UNLOCK_KILLS").format({"n": c.unlock_value})
		CharacterData.Unlock.WINS:
			return TranslationServer.translate("UNLOCK_WINS").format({"n": c.unlock_value})
		CharacterData.Unlock.WIN_DANGER:
			return TranslationServer.translate("UNLOCK_WIN_DANGER").format({"n": c.unlock_value})
		CharacterData.Unlock.CHARS_WON:
			return TranslationServer.translate("UNLOCK_CHARS_WON").format({"n": c.unlock_value})
	return ""


## Elmas marketinden satın alınmış mı
static func is_bought(c: CharacterData) -> bool:
	return String(c.id) in (SaveManager.meta.get("unlocked_characters", []) as Array)


## Elmasla kilidi aç (market). Başarılıysa true
static func buy(c: CharacterData) -> bool:
	if is_unlocked(c) or c.gem_cost <= 0 or not SaveManager.spend_gems(c.gem_cost):
		return false
	var list: Array = SaveManager.meta.get("unlocked_characters", [])
	list.append(String(c.id))
	SaveManager.meta["unlocked_characters"] = list
	SaveManager.save_meta()
	print("[Vlys] Karakter elmasla açıldı: %s (%d)" % [c.id, c.gem_cost])
	return true
