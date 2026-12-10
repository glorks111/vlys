class_name MutationMod
extends DangerModifier
## Kademe 6: sıradan zombilerin bir kısmı MUTANT doğar: daha çok can, hız ve hasar; mor aura ile belli olur.
## Mutant ölünce fazladan malzeme düşer (risk = ödül).

@export_range(0.0, 1.0) var chance: float = 0.12
@export var hp_multiplier: float = 1.7
@export var speed_multiplier: float = 1.12
@export var damage_multiplier: float = 1.2


func enemy_spawned(enemy: Enemy) -> void:
	if enemy.is_boss() or enemy.is_elite() or RunState.rng.randf() >= chance:
		return
	enemy.make_mutant(hp_multiplier, speed_multiplier, damage_multiplier)
	DangerLog.once("mutant", "[Vlys] Mutant zombi doğdu")
