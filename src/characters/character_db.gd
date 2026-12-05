class_name CharacterDB
extends RefCounted
## Karakter kataloğu. Dosyalar: res://data/characters/<id>.tres

const IDS := ["explorer", "soldier", "barbarian", "lucky", "speedster", "knight", "vampire", "engineer", "mage", "hero"]
const DEFAULT_ID := "explorer"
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
	return GameConst.TEST_UNLOCK_ALL or c.is_unlocked(SaveManager.meta)


## Kilit açma koşulunun metni: "5. dalgaya ulaş"
static func unlock_text(c: CharacterData) -> String:
	match c.unlock_type:
		CharacterData.Unlock.BEST_WAVE:
			return TranslationServer.translate("UNLOCK_BEST_WAVE").format({"n": c.unlock_value})
		CharacterData.Unlock.TOTAL_KILLS:
			return TranslationServer.translate("UNLOCK_KILLS").format({"n": c.unlock_value})
		CharacterData.Unlock.WINS:
			return TranslationServer.translate("UNLOCK_WINS").format({"n": c.unlock_value})
	return ""
