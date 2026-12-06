class_name PoisonEffect
extends HitEffect
## Zehir (Kimyager): saniyede dps hasar; zehirli zombi ölünce zehir yakındaki 2 zombiye sıçrar.

@export var dps: float = 3.0
@export var duration: float = 4.0


func apply(enemy: Enemy) -> void:
	enemy.add_poison(dps, duration)
