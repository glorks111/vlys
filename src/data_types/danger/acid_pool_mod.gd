class_name AcidPoolMod
extends DangerModifier
## Kademe 2: Asit Tüküren'in mermisi düştüğü yerde asit gölü bırakır; tükürenler daha sık çıkar.

@export var duration: float = 3.0
@export var damage_per_tick: float = 2.0   ## 0,5 sn'de bir
@export var radius: float = 46.0
@export var spitter_id: StringName = &"spitter"
@export var spitter_weight_multiplier: float = 1.5


func apply_rules(rules: Dictionary) -> void:
	rules["acid_pool"] = {"duration": duration, "damage": damage_per_tick, "radius": radius}
	rules["weight_" + String(spitter_id)] = spitter_weight_multiplier
