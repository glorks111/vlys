class_name LastDayMod
extends DangerModifier
## Kademe 8: Son Gün. Tüm iyileşme azalır (Player.heal); ölen zombilerin bir kısmı zehirli gölet bırakır.

@export_range(0.0, 1.0) var heal_multiplier: float = 0.65
@export_range(0.0, 1.0) var pool_chance: float = 0.08
@export var pool_duration: float = 3.0
@export var pool_damage: float = 2.0
@export var pool_radius: float = 42.0
@export var pool_min_wave: int = 4   ## ilk dalgalarda gölet yok (oyuncu henüz zayıf)


func apply_rules(rules: Dictionary) -> void:
	rules["heal_mult"] = heal_multiplier


func enemy_died(enemy: Enemy, pos: Vector2) -> void:
	if enemy.is_boss() or RunState.wave < pool_min_wave or RunState.rng.randf() >= pool_chance:
		return
	AcidPool.spawn(pos, {"acid_pool": {"duration": pool_duration, "damage": pool_damage, "radius": pool_radius}})
	DangerLog.once("toxic_pool", "[Vlys] Zehirli gölet bırakıldı")
