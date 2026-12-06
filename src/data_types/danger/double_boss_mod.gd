class_name DoubleBossMod
extends DangerModifier
## Kademe 5: final boss dalgasında iki farklı boss birlikte gelir (Sıfır Hasta + Ezici), ikisi de %75 canla.

@export var hp_ratio: float = 0.75


func apply_rules(rules: Dictionary) -> void:
	rules["double_boss"] = hp_ratio
