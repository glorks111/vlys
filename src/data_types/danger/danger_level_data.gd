class_name DangerLevelData
extends Resource
## Tehlike kademesi (0-8; 0 seçilemez). data/danger/danger_<n>.tres
## Çarpanlar + o kademenin mekanikleri (DangerModifier). Kademeler birikimlidir:
## danger_3.tres, 1-2-3'ün modifier'larını birlikte içerir.

@export var level: int = 0
@export var name_key: String = ""
@export var desc_key: String = ""
@export var color: Color = Color.WHITE

@export_group("Çarpanlar")
@export var enemy_hp_multiplier: float = 1.0
@export var enemy_damage_multiplier: float = 1.0
@export var spawn_rate_multiplier: float = 1.0        ## düşman yoğunluğu (bütçe)
@export var material_multiplier: float = 1.0          ## malzeme düşme miktarı
@export var shop_price_multiplier: float = 1.0
@export var telegraph_multiplier: float = 1.0         ## doğma uyarısı süresi
@export_range(0.0, 1.0) var elite_wave_chance: float = 0.0
@export var gem_reward_multiplier: float = 1.0

@export_group("Mekanikler")
@export var modifiers: Array[DangerModifier] = []


func is_night(wave: int) -> bool:
	for m in modifiers:
		if m.is_night(wave):
			return true
	return false


func is_extra_elite_wave(wave: int) -> bool:
	for m in modifiers:
		if m.is_extra_elite_wave(wave):
			return true
	return false


## Kurallar sözlüğü (asit gölü açık mı vb.) run başında bir kez toplanır
func collect_rules() -> Dictionary:
	var rules := {}
	for m in modifiers:
		m.apply_rules(rules)
	return rules
