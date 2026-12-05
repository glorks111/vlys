class_name WeaponDB
extends RefCounted
## Silah verisi kataloğu. Dosyalar: res://data/weapons/<aile>_<tier>.tres

const FAMILIES := ["knife", "sword", "hammer", "spear", "pistol", "shotgun", "smg", "sniper", "rocket"]
const PATH_FORMAT := "res://data/weapons/%s_%d.tres"

static var _cache: Dictionary = {}


static func get_weapon(family: String, tier: int) -> WeaponData:
	var key := "%s_%d" % [family, tier]
	if _cache.has(key):
		return _cache[key]
	var path := PATH_FORMAT % [family, tier]
	if not ResourceLoader.exists(path):
		push_error("Silah verisi yok: %s" % path)
		return null
	var data := load(path) as WeaponData
	_cache[key] = data
	return data
