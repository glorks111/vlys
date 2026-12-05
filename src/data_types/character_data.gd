class_name CharacterData
extends Resource
## Oynanabilir karakter. data/characters/<id>.tres

enum Ability { NONE, TURRET_BUILDER }
enum Accessory { NONE, HEADBAND, BEARD, GLASSES, GOGGLES, HELMET }
enum Unlock { NONE, BEST_WAVE, TOTAL_KILLS, WINS }

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
@export var color: Color = Color("ffcf4a")
@export var portrait: Texture2D

@export_group("Kurallar")
@export var stat_modifiers: StatBlock      ## başlangıç statlarına eklenir (Şans +30 vb.)
@export var max_hp_multiplier: float = 1.0 ## Şanslı: 0.75
@export var range_multiplier: float = 1.0  ## Barbar: 0.5
@export var melee_damage_multiplier: float = 1.0  ## Barbar: 1.3
@export var ranged_damage_multiplier: float = 1.0 ## Asker: 1.25
@export var can_use_melee: bool = true
@export var can_use_ranged: bool = true
@export var ability: Ability = Ability.NONE
@export var ability_interval: float = 10.0

@export_group("Başlangıç")
## Run başında seçilebilecek silah aileleri (tier I)
@export var starting_weapon_options: PackedStringArray = PackedStringArray(["pistol"])

@export_group("Görünüm")
@export var hair_color: Color = Color("ffd84a")
@export var jacket_color: Color = Color("7a4a26")
@export var shirt_color: Color = Color("e3cf98")
@export var pants_color: Color = Color("a08c5e")
@export var skin_color: Color = Color("ffd9b0")
@export var accessory: Accessory = Accessory.NONE
@export var accessory_color: Color = Color("e04848")

@export_group("Kilit")
@export var unlocked_by_default: bool = false
@export var unlock_type: Unlock = Unlock.NONE
@export var unlock_value: int = 0
@export var gem_cost: int = 0
@export var is_premium: bool = false       ## karakter paketinde (IAP)


## Meta istatistiklere göre açık mı?
func is_unlocked(meta: Dictionary) -> bool:
	if unlocked_by_default:
		return true
	if String(id) in meta.get("unlocked_characters", []):
		return true
	var stats: Dictionary = meta.get("stats", {})
	match unlock_type:
		Unlock.BEST_WAVE: return int(stats.get("best_wave", 0)) >= unlock_value
		Unlock.TOTAL_KILLS: return int(stats.get("kills", 0)) >= unlock_value
		Unlock.WINS: return int(stats.get("wins", 0)) >= unlock_value
	return false
