class_name CharacterData
extends Resource
## Oynanabilir karakter. data/characters/<id>.tres

enum Ability { NONE, TURRET_BUILDER }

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
@export var starting_weapons: Array[WeaponData] = []

@export_group("Kilit")
@export var unlocked_by_default: bool = false
@export var gem_cost: int = 0
@export var is_premium: bool = false       ## karakter paketinde (IAP)
