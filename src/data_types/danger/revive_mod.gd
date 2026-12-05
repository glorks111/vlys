class_name ReviveMod
extends DangerModifier
## Kademe 5: ölen zombilerin bir kısmı kısa süre sonra yarı canla yeniden kalkar (bir kez).

@export_range(0.0, 1.0) var chance: float = 0.08
@export var delay: float = 1.5
@export var hp_ratio: float = 0.5


func enemy_died(enemy: Enemy, pos: Vector2) -> void:
	if enemy.is_elite() or enemy.revived or RunState.rng.randf() >= chance:
		return
	var data := enemy.data
	ReviveMark.spawn(pos, delay, func() -> void:
		if Game.current == null or Game.current.state != Game.State.WAVE:
			return
		var e := Game.current.wave_manager.spawn_enemy_now(data, pos)
		if e:
			e.revived = true
			e.hp = e.max_hp * hp_ratio
			DangerLog.once("revive", "[Vlys] Zombi yeniden kalktı"))
