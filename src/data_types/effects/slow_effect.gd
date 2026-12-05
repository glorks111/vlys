class_name SlowEffect
extends HitEffect
## Yavaşlatma: süre boyunca hız × (1 - amount).

@export_range(0.0, 0.9) var amount: float = 0.3
@export var duration: float = 1.0


func apply(enemy: Enemy) -> void:
	enemy.add_slow(amount, duration)
