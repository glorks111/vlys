class_name DifficultyData
extends Resource
## Ana menüde seçilen zorluk seviyesi. WaveConfig.difficulties içinde tutulur.

@export var name_key: String = ""
@export var enemy_hp_multiplier: float = 1.0
@export var enemy_damage_multiplier: float = 1.0
@export var spawn_rate_multiplier: float = 1.0
@export_range(0.0, 1.0) var elite_wave_chance: float = 0.0
@export var gem_reward_multiplier: float = 1.0
@export var color: Color = Color.WHITE
