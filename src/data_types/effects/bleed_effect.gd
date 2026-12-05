class_name BleedEffect
extends HitEffect
## Kanama: süre boyunca saniyede dps hasar. Yeniden uygulanınca süre tazelenir, güçlü olan kalır.

@export var dps: float = 3.0
@export var duration: float = 3.0


func apply(enemy: Enemy) -> void:
	enemy.add_bleed(dps, duration)
