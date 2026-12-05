class_name BurnEffect
extends HitEffect
## Yanma: süre boyunca saniyede dps hasar (kanamadan ayrı yığılır).

@export var dps: float = 2.0
@export var duration: float = 4.0


func apply(enemy: Enemy) -> void:
	enemy.add_burn(dps, duration)
