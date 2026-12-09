class_name WeaponDB
extends RefCounted
## Silah verisi kataloğu. Dosyalar: res://data/weapons/<aile>_<tier>.tres

const MELEE_FAMILIES := ["bat", "spiked_bat", "machete", "wrench", "chainsaw", "katana", "knife", "sword", "hammer", "spear", "axe", "scythe", "whip",
	"cleaver", "drill", "pitchfork", "skateboard", "ritual_dagger", "pickaxe", "brass_knuckles"]
const RANGED_FAMILIES := ["pistol", "revolver", "dart", "nailgun", "molotov", "shotgun", "smg", "sniper", "rocket",
	"bow", "crossbow", "flamethrower",
	"assault_rifle", "grenade_launcher", "slingshot", "syringe_gun", "taser", "acid_sprayer", "dynamite", "hunting_rifle"]
const FAMILIES := ["bat", "spiked_bat", "machete", "wrench", "chainsaw", "katana", "knife", "sword", "hammer", "spear", "axe", "scythe", "whip",
	"cleaver", "drill", "pitchfork", "skateboard", "ritual_dagger", "pickaxe", "brass_knuckles",
	"pistol", "revolver", "dart", "nailgun", "molotov", "shotgun", "smg", "sniper", "rocket",
	"bow", "crossbow", "flamethrower",
	"assault_rifle", "grenade_launcher", "slingshot", "syringe_gun", "taser", "acid_sprayer", "dynamite", "hunting_rifle"]

## Mesleğe özgü (imza) silahlar: yalnızca sahibi olan karakter bulur/kullanır ve onlarla +%SIGNATURE_BONUS hasar yapar.
## Karakterin kendi mesleğine yakın sıradan aileleri de (AFFINITY) mağazada daha sık gelir.
const SIGNATURE := {
	"cleaver": "butcher", "drill": "engineer", "assault_rifle": "veteran", "grenade_launcher": "veteran",
	"slingshot": "courier", "syringe_gun": "medic", "taser": "police", "acid_sprayer": "chemist",
	"ritual_dagger": "cultist", "pitchfork": "farmer", "skateboard": "skater",
	"pickaxe": "miner", "dynamite": "miner", "hunting_rifle": "hunter", "brass_knuckles": "boxer",
}
const SIGNATURE_BONUS := 20.0
const AFFINITY := {
	"butcher": ["machete", "knife", "axe"], "engineer": ["wrench", "nailgun", "chainsaw"],
	"veteran": ["pistol", "shotgun", "smg", "sniper", "rocket"], "courier": ["bat", "dart", "knife"],
	"medic": ["dart", "knife", "pistol"], "police": ["pistol", "revolver", "shotgun", "bat"],
	"chemist": ["molotov", "dart", "flamethrower"], "cultist": ["scythe", "whip", "knife"],
	"farmer": ["scythe", "spear", "shotgun"], "skater": ["bat", "spiked_bat", "smg"],
	"miner": ["hammer", "axe", "rocket"], "hunter": ["bow", "crossbow", "sniper", "spear"],
	"boxer": ["bat", "hammer", "wrench"],
}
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
		if character != null and SIGNATURE.has(f) and SIGNATURE[f] != String(character.id):
			continue   # başka mesleğin imza silahı
		if character == null or (is_melee_family(f) and character.can_use_melee) or (not is_melee_family(f) and character.can_use_ranged):
			out.append(f)
	return out


static func name_of(family: String) -> String:
	return TranslationServer.translate("WEAPON_" + family.to_upper())


static func exists(family: String) -> bool:
	return family in FAMILIES


static func is_signature(family: String) -> bool:
	return SIGNATURE.has(family)


## Bu karakterin imza silahı mı (+hasar)
static func is_signature_of(family: String, character: CharacterData) -> bool:
	return character != null and String(SIGNATURE.get(family, "")) == String(character.id)


## Karakterin imza aileleri
static func signatures_of(character: CharacterData) -> Array:
	var out := []
	if character == null:
		return out
	for f in SIGNATURE:
		if SIGNATURE[f] == String(character.id):
			out.append(f)
	return out


## Mağazada öne çıkacak aileler: imza + meslek yakınlığı
static func preferred_for(character: CharacterData) -> Array:
	if character == null:
		return []
	return signatures_of(character) + Array(AFFINITY.get(String(character.id), []))
