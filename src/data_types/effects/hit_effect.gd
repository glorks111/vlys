class_name HitEffect
extends Resource
## Silaha / karaktere takılan vuruş efekti (kanama, yanma, yavaşlatma...).
## Yeni efekt: bu sınıftan türet, apply() içinde düşmanın durum etkisini ayarla.

@export_range(0.0, 1.0) var chance: float = 1.0   ## vuruş başına uygulanma ihtimali


func try_apply(enemy: Enemy) -> void:
	if enemy != null and enemy.is_alive and (chance >= 1.0 or randf() < chance):
		apply(enemy)


func apply(_enemy: Enemy) -> void:
	pass
