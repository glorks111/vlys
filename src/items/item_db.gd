class_name ItemDB
extends RefCounted
## Eşya kataloğu. Dosyalar: res://data/items/<id>.tres

const IDS := ["bandage", "energy_drink", "whetstone", "gunpowder", "running_shoes", "magnet", "clover",
	"herbal_tea", "leather_vest", "binoculars", "protein_bar", "sharp_glasses", "spiked_gloves", "scope",
	"fang_necklace", "feather", "chainmail", "coffee", "lucky_coin", "battle_drum", "berserker_mask",
	"titan_belt", "vampire_cape", "eagle_eye", "wind_boots", "golden_magnet", "dragon_heart",
	"phoenix_feather", "war_banner", "fortune_crown",
	"rabbit_foot", "weapon_belt", "tool_kit", "apocalypse_crown",   # başarım ödülü
	"vaccine", "adrenaline", "shelter_map", "magnet_glove",       # efsanevi: kural bozan
	"bloody_bag", "cursed_skull", "rotten_heart"]                  # lanetli: güçlü ama bedelli
const PATH_FORMAT := "res://data/items/%s.tres"

static var _cache: Dictionary = {}


static func get_item(id: String) -> ItemData:
	if _cache.has(id):
		return _cache[id]
	var path := PATH_FORMAT % id
	if not ResourceLoader.exists(path):
		push_error("Eşya verisi yok: %s" % path)
		return null
	var data := load(path) as ItemData
	_cache[id] = data
	return data


static func all() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for id in IDS:
		var it := get_item(id)
		if it:
			out.append(it)
	return out


## Statların tek satırlık açıklaması: "+5 Maks Can, -3% Hız"
static func describe(item: ItemData, sep: String = "\n") -> String:
	var parts: PackedStringArray = []
	if item.stats:
		for key in GameConst.STAT_KEYS:
			var v := item.stats.get_stat(key)
			if not is_zero_approx(v):
				parts.append("%s %s" % [LevelUpScreen.format_stat(key, v), TranslationServer.translate(GameConst.STAT_NAME_KEYS[key])])
	if item.desc_key != "":
		parts.append(TranslationServer.translate(item.desc_key))
	return sep.join(parts)
