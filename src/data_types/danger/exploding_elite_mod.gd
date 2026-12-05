class_name ExplodingEliteMod
extends DangerModifier
## Kademe 3: ara dalgalarda ek elitler; elitler ölünce gecikmeli patlar,
## normal zombilerin küçük bir kısmı da ölünce patlar.

@export var extra_elite_waves: PackedInt32Array = PackedInt32Array([6, 12, 16])
@export var elite_radius: float = 120.0
@export var elite_damage: float = 5.0
@export var elite_delay: float = 0.8
@export_range(0.0, 1.0) var normal_chance: float = 0.05
@export var normal_radius: float = 70.0
@export var normal_damage: float = 2.0
@export var normal_delay: float = 0.6


func is_extra_elite_wave(wave: int) -> bool:
	return wave in extra_elite_waves


func enemy_died(enemy: Enemy, pos: Vector2) -> void:
	if enemy.is_elite():
		DeathBomb.spawn(pos, elite_radius, elite_damage, elite_delay)
	elif RunState.rng.randf() < normal_chance:
		DeathBomb.spawn(pos, normal_radius, normal_damage, normal_delay)
