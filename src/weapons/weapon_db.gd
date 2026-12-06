class_name WeaponDB
extends RefCounted
## Silah verisi kataloğu. Dosyalar: res://data/weapons/<aile>_<tier>.tres

const MELEE_FAMILIES := ["bat", "spiked_bat", "machete", "wrench", "chainsaw", "katana", "knife", "sword", "hammer", "spear", "axe", "scythe", "whip"]
const RANGED_FAMILIES := ["pistol", "revolver", "dart", "nailgun", "molotov", "shotgun", "smg", "sniper", "rocket",
	"bow", "crossbow", "flamethrower"]
const FAMILIES := ["bat", "spiked_bat", "machete", "wrench", "chainsaw", "katana", "knife", "sword", "hammer", "spear", "axe", "scythe", "whip",
	"pistol", "revolver", "dart", "nailgun", "molotov", "shotgun", "smg", "sniper", "rocket",
	"bow", "crossbow", "flamethrower"]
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


static func is_melee_family(family: String) -> bool:
	return family in MELEE_FAMILIES


## Karakterin kullanabileceği aileler
## Karakterin kullanabildiği ve kilidi açık (başarım ödülü değil ya da açılmış) aileler
static func families_for(character: CharacterData, include_locked: bool = false) -> Array:
	var out := []
	for f in FAMILIES:
		if not include_locked and not Achievements.is_weapon_unlocked(f):
			continue
		if character == null or (is_melee_family(f) and character.can_use_melee) or (not is_melee_family(f) and character.can_use_ranged):
			out.append(f)
	return out


static func name_of(family: String) -> String:
	return TranslationServer.translate("WEAPON_" + family.to_upper())


static func exists(family: String) -> bool:
	return family in FAMILIES
